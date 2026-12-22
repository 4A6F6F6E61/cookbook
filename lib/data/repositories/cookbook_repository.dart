import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../app/config/supabase_config.dart';
import '../models/ingredient.dart';
import '../models/meal_plan_entry.dart';
import '../models/recipe.dart';
import '../models/recipe_ingredient.dart';
import '../models/recipe_step.dart';
import '../models/shopping_item.dart';
import '../models/user_preferences.dart';

class UploadedImageResult {
  const UploadedImageResult({
    required this.publicUrl,
    required this.storagePath,
  });

  final String publicUrl;
  final String storagePath;
}

class NutritionEstimateResult {
  const NutritionEstimateResult({
    required this.ingredient,
    required this.cached,
  });

  final Ingredient ingredient;
  final bool cached;
}

class CookbookRepository {
  CookbookRepository(this._client);

  final SupabaseClient _client;
  static const _uuid = Uuid();

  SupabaseQuerySchema get _db => _client.schema(SupabaseConfig.schema);

  String get _userId {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('User must be signed in to access cookbook data.');
    }
    return user.id;
  }

  // ---------------------------------------------------------------------------
  // Recipes
  // ---------------------------------------------------------------------------

  Future<List<Recipe>> fetchRecipes() async {
    final rows = await _db
        .from('recipes')
        .select(
          '*, recipe_ingredients(*, ingredient:ingredients(*)), recipe_steps(*)',
        )
        .order('updated_at', ascending: false);

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(Recipe.fromJson)
        .toList();
  }

  Future<Recipe> saveRecipe({
    required Recipe recipe,
    required List<RecipeIngredient> ingredients,
    required List<RecipeStep> steps,
  }) async {
    final ownerId = _userId;
    final payload = recipe.toUpsertJson(ownerId);

    String recipeId;
    if (recipe.id.isEmpty) {
      final inserted = await _db
          .from('recipes')
          .insert(payload)
          .select('id')
          .single();
      recipeId = inserted['id'] as String;
    } else {
      recipeId = recipe.id;
      await _db.from('recipes').update(payload).eq('id', recipeId);
      await _db.from('recipe_ingredients').delete().eq('recipe_id', recipeId);
      await _db.from('recipe_steps').delete().eq('recipe_id', recipeId);
    }

    if (ingredients.isNotEmpty) {
      final rows = [
        for (var i = 0; i < ingredients.length; i++)
          ingredients[i].toInsertJson(
            recipeId: recipeId,
            userId: ownerId,
            position: i,
          ),
      ];
      await _db.from('recipe_ingredients').insert(rows);
    }

    if (steps.isNotEmpty) {
      final rows = [
        for (var i = 0; i < steps.length; i++)
          steps[i].toInsertJson(
            recipeId: recipeId,
            userId: ownerId,
            position: i,
          ),
      ];
      await _db.from('recipe_steps').insert(rows);
    }

    final fetched = await _db
        .from('recipes')
        .select(
          '*, recipe_ingredients(*, ingredient:ingredients(*)), recipe_steps(*)',
        )
        .eq('id', recipeId)
        .single();

    return Recipe.fromJson(fetched);
  }

  Future<void> updateRecipeFields(
    String recipeId,
    Map<String, dynamic> fields,
  ) async {
    await _db.from('recipes').update(fields).eq('id', recipeId);
  }

  Future<void> deleteRecipe(Recipe recipe) async {
    await _db.from('recipes').delete().eq('id', recipe.id);
    if (recipe.imagePath != null && recipe.imagePath!.isNotEmpty) {
      try {
        await deleteRecipeImage(recipe.imagePath!);
      } catch (_) {
        // Ignore storage cleanup errors after row deletion.
      }
    }
  }

  Future<void> linkRecipeIngredient(
    String recipeIngredientId,
    String ingredientId,
  ) async {
    await _db
        .from('recipe_ingredients')
        .update({'ingredient_id': ingredientId})
        .eq('id', recipeIngredientId);
  }

  // ---------------------------------------------------------------------------
  // Recipe Image Storage
  // ---------------------------------------------------------------------------

  Future<UploadedImageResult> uploadRecipeImage({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final ownerId = _userId;
    final ext = _extractExtension(fileName);
    final mime = _mimeFromExtension(ext);
    final path = '$ownerId/${_uuid.v4()}.$ext';

    await _client.storage
        .from(SupabaseConfig.recipeImagesBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mime, upsert: true),
        );

    final publicUrl = _client.storage
        .from(SupabaseConfig.recipeImagesBucket)
        .getPublicUrl(path);

    return UploadedImageResult(publicUrl: publicUrl, storagePath: path);
  }

  Future<void> deleteRecipeImage(String storagePath) async {
    await _client.storage
        .from(SupabaseConfig.recipeImagesBucket)
        .remove([storagePath]);
  }

  static String _extractExtension(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot == -1 || dot == fileName.length - 1) return 'jpg';
    final raw = fileName.substring(dot + 1).toLowerCase();
    return switch (raw) {
      'png' => 'png',
      'webp' => 'webp',
      'gif' => 'gif',
      _ => 'jpg',
    };
  }

  static String _mimeFromExtension(String ext) => switch (ext) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'gif' => 'image/gif',
        _ => 'image/jpeg',
      };

  // ---------------------------------------------------------------------------
  // Ingredients & Smart Nutrition Estimation
  // ---------------------------------------------------------------------------

  Future<List<Ingredient>> fetchIngredients() async {
    final rows = await _db.from('ingredients').select('*').order('name');
    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(Ingredient.fromJson)
        .toList();
  }

  Future<Ingredient> saveIngredient(Ingredient ingredient) async {
    final ownerId = _userId;
    final payload = ingredient.toInsertJson(ownerId);

    if (ingredient.id.isEmpty) {
      final inserted = await _db
          .from('ingredients')
          .insert(payload)
          .select('*')
          .single();
      return Ingredient.fromJson(inserted);
    } else {
      final updated = await _db
          .from('ingredients')
          .update(payload)
          .eq('id', ingredient.id)
          .select('*')
          .single();
      return Ingredient.fromJson(updated);
    }
  }

  Future<void> deleteIngredient(String id) async {
    await _db.from('ingredients').delete().eq('id', id);
  }

  /// Calls the Supabase Edge Function `estimate-nutrition` (Gemini AI -> OpenFoodFacts fallback)
  /// and caches the result in `cookbook.ingredients`.
  Future<NutritionEstimateResult> estimateIngredientNutrition(
    String name, {
    bool saveToCatalog = true,
    String language = 'de',
  }) async {
    final response = await _client.functions.invoke(
      SupabaseConfig.estimateNutritionFunction,
      body: {
        'name': name.trim(),
        'saveToCatalog': saveToCatalog,
        'language': language,
      },
    );

    if (response.status < 200 || response.status >= 300) {
      final data = response.data;
      final message = data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Could not estimate nutrition for "$name".';
      throw Exception(message);
    }

    final data = response.data as Map<String, dynamic>;
    final raw = data['ingredient'] as Map<String, dynamic>;
    final ingredient = Ingredient.fromJson({
      'id': raw['id'] ?? '',
      ...raw,
    });
    return NutritionEstimateResult(
      ingredient: ingredient,
      cached: (data['cached'] as bool?) ?? false,
    );
  }

  // ---------------------------------------------------------------------------
  // Meal Plans
  // ---------------------------------------------------------------------------

  Future<List<MealPlanEntry>> fetchMealPlans({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final start = _formatDate(startDate);
    final end = _formatDate(endDate);
    final rows = await _db
        .from('meal_plans')
        .select('*')
        .gte('planned_date', start)
        .lte('planned_date', end)
        .order('planned_date')
        .order('created_at');

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(MealPlanEntry.fromJson)
        .toList();
  }

  Future<MealPlanEntry> addMealPlanEntry({
    required String recipeId,
    required DateTime date,
    required String mealType,
    required int servings,
    String notes = '',
  }) async {
    final entry = MealPlanEntry(
      id: '',
      userId: _userId,
      recipeId: recipeId,
      plannedDate: DateTime(date.year, date.month, date.day),
      mealType: mealType,
      servings: servings,
      notes: notes,
    );
    final inserted = await _db
        .from('meal_plans')
        .insert(entry.toInsertJson(_userId))
        .select('*')
        .single();
    return MealPlanEntry.fromJson(inserted);
  }

  Future<void> deleteMealPlanEntry(String id) async {
    await _db.from('meal_plans').delete().eq('id', id);
  }

  // ---------------------------------------------------------------------------
  // Shopping List
  // ---------------------------------------------------------------------------

  Future<List<ShoppingItem>> fetchShoppingItems() async {
    final rows = await _db
        .from('shopping_items')
        .select('*')
        .order('is_checked')
        .order('category')
        .order('name');

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(ShoppingItem.fromJson)
        .toList();
  }

  Future<ShoppingItem> addShoppingItem({
    required String name,
    double? quantity,
    String unit = '',
    String category = 'Other',
    String? ingredientId,
    String? recipeId,
  }) async {
    final ownerId = _userId;
    final inserted = await _db
        .from('shopping_items')
        .insert({
          'user_id': ownerId,
          'ingredient_id': ingredientId,
          'recipe_id': recipeId,
          'name': name.trim(),
          'quantity': quantity,
          'unit': unit.trim(),
          'category': category,
          'is_checked': false,
        })
        .select('*')
        .single();
    return ShoppingItem.fromJson(inserted);
  }

  Future<void> updateShoppingItem(
    String id,
    Map<String, dynamic> fields,
  ) async {
    await _db.from('shopping_items').update(fields).eq('id', id);
  }

  Future<void> deleteShoppingItem(String id) async {
    await _db.from('shopping_items').delete().eq('id', id);
  }

  Future<void> clearCheckedShoppingItems() async {
    await _db
        .from('shopping_items')
        .delete()
        .eq('user_id', _userId)
        .eq('is_checked', true);
  }

  // ---------------------------------------------------------------------------
  // User Preferences & Profile
  // ---------------------------------------------------------------------------

  Future<UserPreferences> fetchPreferences() async {
    final row = await _db
        .from('user_preferences')
        .select('*')
        .eq('user_id', _userId)
        .maybeSingle();

    if (row == null) return const UserPreferences();
    return UserPreferences.fromJson(row);
  }

  Future<UserPreferences> savePreferences(UserPreferences prefs) async {
    final row = await _db
        .from('user_preferences')
        .upsert(prefs.toUpsertJson(_userId))
        .select('*')
        .single();
    return UserPreferences.fromJson(row);
  }

  Future<Map<String, dynamic>?> fetchSharedProfile() async {
    try {
      return await _client
          .from('profiles')
          .select('username, display_name, avatar_url')
          .eq('id', _userId)
          .maybeSingle();
    } catch (_) {
      return null;
    }
  }

  static String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
