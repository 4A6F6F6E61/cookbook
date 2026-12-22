import 'package:flutter/foundation.dart';

import '../../core/nutrition/ingredient_parser.dart';
import '../../core/nutrition/nutrition_calculator.dart';
import '../models/ingredient.dart';
import '../models/meal_plan_entry.dart';
import '../models/recipe.dart';
import '../models/recipe_ingredient.dart';
import '../models/recipe_step.dart';
import '../models/shopping_item.dart';
import '../models/user_preferences.dart';
import '../repositories/cookbook_repository.dart';
import '../repositories/starter_recipes.dart';

class CookbookStore extends ChangeNotifier {
  CookbookStore(this._repository);

  final CookbookRepository _repository;

  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _error;

  List<Recipe> _recipes = const [];
  List<Ingredient> _ingredients = const [];
  List<MealPlanEntry> _mealPlans = const [];
  List<ShoppingItem> _shoppingItems = const [];
  UserPreferences _preferences = const UserPreferences();
  Map<String, dynamic>? _profile;

  DateTime _selectedWeekStart = _startOfWeek(DateTime.now());

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get error => _error;

  List<Recipe> get recipes => _recipes;
  List<Ingredient> get ingredients => _ingredients;
  List<MealPlanEntry> get mealPlans => _mealPlans;
  List<ShoppingItem> get shoppingItems => _shoppingItems;
  UserPreferences get preferences => _preferences;
  Map<String, dynamic>? get profile => _profile;
  DateTime get selectedWeekStart => _selectedWeekStart;

  int get uncheckedShoppingCount =>
      _shoppingItems.where((item) => !item.isChecked).length;

  int get favoriteRecipesCount =>
      _recipes.where((recipe) => recipe.isFavorite).length;

  Recipe? recipeById(String id) {
    for (final r in _recipes) {
      if (r.id == id) return r;
    }
    return null;
  }

  static DateTime _startOfWeek(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  Future<void> loadAll({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }

    try {
      final weekEnd = _selectedWeekStart.add(const Duration(days: 6));
      final results = await Future.wait<dynamic>([
        _repository.fetchRecipes(),
        _repository.fetchIngredients(),
        _repository.fetchMealPlans(
          startDate: _selectedWeekStart,
          endDate: weekEnd,
        ),
        _repository.fetchShoppingItems(),
        _repository.fetchPreferences(),
        _repository.fetchSharedProfile(),
      ]);

      _recipes = results[0] as List<Recipe>;
      _ingredients = results[1] as List<Ingredient>;
      _mealPlans = results[2] as List<MealPlanEntry>;
      _shoppingItems = results[3] as List<ShoppingItem>;
      _preferences = results[4] as UserPreferences;
      _profile = results[5] as Map<String, dynamic>?;
      _hasLoaded = true;
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _recipes = const [];
    _ingredients = const [];
    _mealPlans = const [];
    _shoppingItems = const [];
    _preferences = const UserPreferences();
    _profile = null;
    _hasLoaded = false;
    _error = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Recipes
  // ---------------------------------------------------------------------------

  Future<Recipe> saveRecipe({
    required Recipe recipe,
    required List<RecipeIngredient> ingredients,
    required List<RecipeStep> steps,
  }) async {
    final saved = await _repository.saveRecipe(
      recipe: recipe,
      ingredients: ingredients,
      steps: steps,
    );
    final idx = _recipes.indexWhere((r) => r.id == saved.id);
    if (idx == -1) {
      _recipes = [saved, ..._recipes];
    } else {
      final copy = [..._recipes];
      copy[idx] = saved;
      _recipes = copy;
    }
    notifyListeners();
    return saved;
  }

  Future<void> toggleFavorite(Recipe recipe) async {
    final next = !recipe.isFavorite;
    final idx = _recipes.indexWhere((r) => r.id == recipe.id);
    if (idx != -1) {
      final copy = [..._recipes];
      copy[idx] = recipe.copyWith(isFavorite: next);
      _recipes = copy;
      notifyListeners();
    }
    try {
      await _repository.updateRecipeFields(recipe.id, {'is_favorite': next});
    } catch (e) {
      if (idx != -1) {
        final copy = [..._recipes];
        copy[idx] = recipe;
        _recipes = copy;
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<void> setRecipeRating(Recipe recipe, int rating) async {
    final idx = _recipes.indexWhere((r) => r.id == recipe.id);
    if (idx != -1) {
      final copy = [..._recipes];
      copy[idx] = recipe.copyWith(rating: rating);
      _recipes = copy;
      notifyListeners();
    }
    await _repository.updateRecipeFields(recipe.id, {'rating': rating});
  }

  Future<void> markCooked(Recipe recipe) async {
    final nextCount = recipe.timesCooked + 1;
    final now = DateTime.now();
    final idx = _recipes.indexWhere((r) => r.id == recipe.id);
    if (idx != -1) {
      final copy = [..._recipes];
      copy[idx] = recipe.copyWith(timesCooked: nextCount, lastCookedAt: now);
      _recipes = copy;
      notifyListeners();
    }
    await _repository.updateRecipeFields(recipe.id, {
      'times_cooked': nextCount,
      'last_cooked_at': now.toIso8601String(),
    });
  }

  Future<void> deleteRecipe(Recipe recipe) async {
    await _repository.deleteRecipe(recipe);
    _recipes = _recipes.where((r) => r.id != recipe.id).toList();
    _mealPlans = _mealPlans.where((m) => m.recipeId != recipe.id).toList();
    notifyListeners();
  }

  Future<UploadedImageResult> uploadRecipeImage({
    required Uint8List bytes,
    required String fileName,
  }) {
    return _repository.uploadRecipeImage(bytes: bytes, fileName: fileName);
  }

  Future<void> deleteRecipeImage(String storagePath) {
    return _repository.deleteRecipeImage(storagePath);
  }

  Future<void> importStarterRecipes({required bool isGerman}) async {
    final drafts = StarterRecipes.build(_ingredients, isGerman: isGerman);
    for (final draft in drafts) {
      await saveRecipe(
        recipe: draft.recipe,
        ingredients: draft.ingredients,
        steps: draft.steps,
      );
    }
  }

  NutritionSummary nutritionPerServing(Recipe recipe) {
    return NutritionCalculator.perServing(recipe, catalog: _ingredients);
  }

  // ---------------------------------------------------------------------------
  // Ingredients & Smart Nutrition Estimation
  // ---------------------------------------------------------------------------

  Future<Ingredient> saveIngredient(Ingredient ingredient) async {
    final saved = await _repository.saveIngredient(ingredient);
    final idx = _ingredients.indexWhere((i) => i.id == saved.id);
    final copy = [..._ingredients];
    if (idx == -1) {
      copy.add(saved);
    } else {
      copy[idx] = saved;
    }
    copy.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _ingredients = copy;
    notifyListeners();
    return saved;
  }

  Future<void> deleteIngredient(Ingredient ingredient) async {
    await _repository.deleteIngredient(ingredient.id);
    _ingredients = _ingredients.where((i) => i.id != ingredient.id).toList();
    notifyListeners();
  }

  Future<NutritionEstimateResult> estimateAndSaveIngredient(
    String name, {
    bool saveToCatalog = true,
    String language = 'de',
  }) async {
    final result = await _repository.estimateIngredientNutrition(
      name,
      saveToCatalog: saveToCatalog,
      language: language,
    );
    if (saveToCatalog && result.ingredient.id.isNotEmpty) {
      final exists = _ingredients.any((i) => i.id == result.ingredient.id);
      if (!exists) {
        _ingredients = [..._ingredients, result.ingredient]
          ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        notifyListeners();
      }
    }
    return result;
  }

  /// Estimates missing ingredients for a saved [Recipe] and links them to the catalog.
  Future<int> estimateMissingForRecipe(
    Recipe recipe, {
    String language = 'de',
  }) async {
    final byId = {for (final i in _ingredients) i.id: i};
    final byName = NutritionCalculator.buildNameLookup(_ingredients);

    var updatedCount = 0;
    final updatedIngredients = [...recipe.ingredients];

    for (var i = 0; i < updatedIngredients.length; i++) {
      final item = updatedIngredients[i];
      final existing = NutritionCalculator.resolveIngredient(
        item,
        byId,
        byName,
      );
      if (existing != null && existing.hasNutrition) {
        if (item.ingredientId == null && item.id.isNotEmpty) {
          await _repository.linkRecipeIngredient(item.id, existing.id);
          updatedIngredients[i] = item.copyWith(
            ingredientId: existing.id,
            ingredient: existing,
          );
          updatedCount++;
        }
        continue;
      }

      try {
        final est = await estimateAndSaveIngredient(
          item.name,
          language: language,
        );
        if (item.id.isNotEmpty && est.ingredient.id.isNotEmpty) {
          await _repository.linkRecipeIngredient(item.id, est.ingredient.id);
        }
        updatedIngredients[i] = item.copyWith(
          ingredientId: est.ingredient.id,
          ingredient: est.ingredient,
        );
        byId[est.ingredient.id] = est.ingredient;
        byName[est.ingredient.normalizedName] = est.ingredient;
        if (est.ingredient.nameDe != null) {
          byName[est.ingredient.normalizedNameDe] = est.ingredient;
        }
        updatedCount++;
      } catch (_) {
        // Keep moving through remaining ingredients.
      }
    }

    if (updatedCount > 0) {
      final idx = _recipes.indexWhere((r) => r.id == recipe.id);
      if (idx != -1) {
        final copy = [..._recipes];
        copy[idx] = recipe.copyWith(ingredients: updatedIngredients);
        _recipes = copy;
        notifyListeners();
      }
    }
    return updatedCount;
  }

  // ---------------------------------------------------------------------------
  // Meal Plans
  // ---------------------------------------------------------------------------

  Future<void> changeWeek(int deltaWeeks) async {
    _selectedWeekStart = _selectedWeekStart.add(Duration(days: deltaWeeks * 7));
    notifyListeners();
    final weekEnd = _selectedWeekStart.add(const Duration(days: 6));
    _mealPlans = await _repository.fetchMealPlans(
      startDate: _selectedWeekStart,
      endDate: weekEnd,
    );
    notifyListeners();
  }

  Future<void> goToCurrentWeek() async {
    _selectedWeekStart = _startOfWeek(DateTime.now());
    notifyListeners();
    final weekEnd = _selectedWeekStart.add(const Duration(days: 6));
    _mealPlans = await _repository.fetchMealPlans(
      startDate: _selectedWeekStart,
      endDate: weekEnd,
    );
    notifyListeners();
  }

  Future<MealPlanEntry> addMealPlan({
    required String recipeId,
    required DateTime date,
    required String mealType,
    required int servings,
  }) async {
    final created = await _repository.addMealPlanEntry(
      recipeId: recipeId,
      date: date,
      mealType: mealType,
      servings: servings,
    );
    final weekEnd = _selectedWeekStart.add(const Duration(days: 6));
    final normalized = DateTime(date.year, date.month, date.day);
    if (!normalized.isBefore(_selectedWeekStart) &&
        !normalized.isAfter(weekEnd)) {
      _mealPlans = [..._mealPlans, created];
      notifyListeners();
    }
    return created;
  }

  Future<void> removeMealPlan(String id) async {
    await _repository.deleteMealPlanEntry(id);
    _mealPlans = _mealPlans.where((e) => e.id != id).toList();
    notifyListeners();
  }

  NutritionSummary dayNutrition(DateTime day) {
    final key =
        '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    var total = const NutritionSummary();
    for (final entry in _mealPlans) {
      if (entry.dateKey != key) continue;
      final recipe = recipeById(entry.recipeId);
      if (recipe == null) continue;
      final perServing = nutritionPerServing(recipe);
      total = total + perServing.scale(entry.servings.toDouble());
    }
    return total;
  }

  // ---------------------------------------------------------------------------
  // Shopping List
  // ---------------------------------------------------------------------------

  Future<void> addManualShoppingItem(
    String rawInput, {
    required bool isGerman,
  }) async {
    final parsed = IngredientParser.parse(rawInput);
    if (parsed.name.isEmpty) return;
    final matched = IngredientParser.findBestMatch(parsed.name, _ingredients);
    await _addOrMergeShoppingItem(
      name: matched?.localizedName(isGerman: isGerman) ?? parsed.name,
      quantity: parsed.quantity,
      unit: parsed.unit,
      category: matched?.category ?? 'Other',
      ingredientId: matched?.id,
    );
  }

  Future<int> addRecipeToShoppingList(
    Recipe recipe, {
    int? targetServings,
    required bool isGerman,
  }) async {
    final scale = (targetServings ?? recipe.servings) /
        (recipe.servings > 0 ? recipe.servings : 1);
    final byId = {for (final i in _ingredients) i.id: i};
    var count = 0;

    for (final ri in recipe.ingredients) {
      final matched = ri.ingredient ??
          (ri.ingredientId != null ? byId[ri.ingredientId!] : null) ??
          IngredientParser.findBestMatch(ri.name, _ingredients);
      await _addOrMergeShoppingItem(
        name: ri.localizedName(isGerman: isGerman, resolved: matched),
        quantity: ri.quantity != null ? ri.quantity! * scale : null,
        unit: ri.unit,
        category: matched?.category ?? 'Other',
        ingredientId: matched?.id,
        recipeId: recipe.id,
      );
      count++;
    }
    return count;
  }

  Future<int> generateShoppingListFromCurrentWeek({
    required bool isGerman,
  }) async {
    var added = 0;
    for (final entry in _mealPlans) {
      final recipe = recipeById(entry.recipeId);
      if (recipe == null) continue;
      added += await addRecipeToShoppingList(
        recipe,
        targetServings: entry.servings,
        isGerman: isGerman,
      );
    }
    return added;
  }

  Future<void> _addOrMergeShoppingItem({
    required String name,
    double? quantity,
    String unit = '',
    String category = 'Other',
    String? ingredientId,
    String? recipeId,
  }) async {
    final normName = name.trim().toLowerCase();
    final normUnit = unit.trim().toLowerCase();

    final existingIdx = _shoppingItems.indexWhere(
      (item) =>
          !item.isChecked &&
          item.name.trim().toLowerCase() == normName &&
          item.unit.trim().toLowerCase() == normUnit,
    );

    if (existingIdx != -1) {
      final existing = _shoppingItems[existingIdx];
      final combinedQty = (existing.quantity ?? 0) + (quantity ?? 0);
      final updatedQty =
          (existing.quantity != null || quantity != null) ? combinedQty : null;
      await _repository.updateShoppingItem(existing.id, {
        'quantity': updatedQty,
      });
      final copy = [..._shoppingItems];
      copy[existingIdx] = existing.copyWith(quantity: updatedQty);
      _shoppingItems = copy;
      notifyListeners();
      return;
    }

    final created = await _repository.addShoppingItem(
      name: name,
      quantity: quantity,
      unit: unit,
      category: category,
      ingredientId: ingredientId,
      recipeId: recipeId,
    );
    _shoppingItems = [..._shoppingItems, created];
    notifyListeners();
  }

  Future<void> toggleShoppingItem(ShoppingItem item) async {
    final next = !item.isChecked;
    final idx = _shoppingItems.indexWhere((i) => i.id == item.id);
    if (idx != -1) {
      final copy = [..._shoppingItems];
      copy[idx] = item.copyWith(isChecked: next);
      _shoppingItems = copy;
      notifyListeners();
    }
    await _repository.updateShoppingItem(item.id, {'is_checked': next});
  }

  Future<void> removeShoppingItem(ShoppingItem item) async {
    _shoppingItems = _shoppingItems.where((i) => i.id != item.id).toList();
    notifyListeners();
    await _repository.deleteShoppingItem(item.id);
  }

  Future<void> clearCheckedShoppingItems() async {
    _shoppingItems = _shoppingItems.where((i) => !i.isChecked).toList();
    notifyListeners();
    await _repository.clearCheckedShoppingItems();
  }

  // ---------------------------------------------------------------------------
  // Preferences
  // ---------------------------------------------------------------------------

  Future<void> updatePreferences(UserPreferences next) async {
    _preferences = await _repository.savePreferences(next);
    notifyListeners();
  }
}
