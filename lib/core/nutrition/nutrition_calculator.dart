import '../../data/models/ingredient.dart';
import '../../data/models/recipe.dart';
import '../../data/models/recipe_ingredient.dart';

class NutritionSummary {
  const NutritionSummary({
    this.calories = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.fiber = 0,
    this.matchedIngredients = 0,
    this.totalIngredients = 0,
  });

  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final int matchedIngredients;
  final int totalIngredients;

  bool get hasData => matchedIngredients > 0 && calories > 0;
  int get missingCount => (totalIngredients - matchedIngredients).clamp(0, 999);

  NutritionSummary scale(double factor) {
    return NutritionSummary(
      calories: calories * factor,
      protein: protein * factor,
      carbs: carbs * factor,
      fat: fat * factor,
      fiber: fiber * factor,
      matchedIngredients: matchedIngredients,
      totalIngredients: totalIngredients,
    );
  }

  NutritionSummary operator +(NutritionSummary other) {
    return NutritionSummary(
      calories: calories + other.calories,
      protein: protein + other.protein,
      carbs: carbs + other.carbs,
      fat: fat + other.fat,
      fiber: fiber + other.fiber,
      matchedIngredients: matchedIngredients + other.matchedIngredients,
      totalIngredients: totalIngredients + other.totalIngredients,
    );
  }
}

abstract final class NutritionCalculator {
  static double estimateGrams({
    required double quantity,
    required String unit,
    Ingredient? ingredient,
  }) {
    final normalizedUnit = unit.trim().toLowerCase();
    final defaultUnit = ingredient?.defaultUnit.trim().toLowerCase() ?? 'g';
    final gramsPerUnit = ingredient?.gramsPerUnit ?? 100.0;

    switch (normalizedUnit) {
      case 'g':
      case 'gr':
      case 'gram':
      case 'grams':
      case 'gramm':
        return quantity;
      case 'kg':
        return quantity * 1000.0;
      case 'oz':
        return quantity * 28.3495;
      case 'lb':
      case 'lbs':
        return quantity * 453.592;
      case 'ml':
        return quantity;
      case 'l':
        return quantity * 1000.0;
      case 'tbsp':
      case 'el':
        return defaultUnit == 'tbsp' ? quantity * gramsPerUnit : quantity * 15.0;
      case 'tsp':
      case 'tl':
        return defaultUnit == 'tsp' ? quantity * gramsPerUnit : quantity * 5.0;
      case 'cup':
      case 'tasse':
        if (defaultUnit == 'cup') return quantity * gramsPerUnit;
        if (defaultUnit == 'ml') return quantity * 240.0;
        return quantity * 180.0;
      case 'pinch':
      case 'prise':
        return quantity * 0.5;
      case 'clove':
      case 'zehe':
        return defaultUnit == 'clove' ? quantity * gramsPerUnit : quantity * 5.0;
      case 'slice':
      case 'scheibe':
        return defaultUnit == 'slice' ? quantity * gramsPerUnit : quantity * 35.0;
      case 'bunch':
      case 'bund':
        return quantity * 40.0;
      case 'can':
      case 'dose':
        return quantity * 400.0;
      case 'pcs':
      case 'pc':
      case 'piece':
      case 'stk':
      case 'stk.':
      case '':
        return quantity * gramsPerUnit;
      default:
        return quantity * gramsPerUnit;
    }
  }

  static Map<String, Ingredient> buildNameLookup(List<Ingredient> catalog) {
    final map = <String, Ingredient>{};
    for (final item in catalog) {
      map[item.normalizedName] = item;
      if (item.nameDe != null && item.nameDe!.trim().isNotEmpty) {
        map[item.normalizedNameDe] = item;
      }
    }
    return map;
  }

  static Ingredient? resolveIngredient(
    RecipeIngredient item,
    Map<String, Ingredient> catalogById,
    Map<String, Ingredient> catalogByName,
  ) {
    if (item.ingredient != null && item.ingredient!.hasNutrition) {
      return item.ingredient;
    }
    if (item.ingredientId != null) {
      final byId = catalogById[item.ingredientId!];
      if (byId != null && byId.hasNutrition) return byId;
    }
    final byName = catalogByName[item.name.trim().toLowerCase()];
    if (byName != null && byName.hasNutrition) return byName;
    return null;
  }

  static NutritionSummary? forItem(
    RecipeIngredient item, {
    required Map<String, Ingredient> catalogById,
    required Map<String, Ingredient> catalogByName,
    double scale = 1.0,
  }) {
    final ingredient = resolveIngredient(item, catalogById, catalogByName);
    if (ingredient == null || !ingredient.hasNutrition) return null;

    final qty = (item.quantity ?? 1.0) * scale;
    if (qty <= 0) return null;

    final grams = estimateGrams(
      quantity: qty,
      unit: item.unit,
      ingredient: ingredient,
    );
    final factor = grams / 100.0;

    return NutritionSummary(
      calories: (ingredient.caloriesPer100g ?? 0) * factor,
      protein: (ingredient.proteinPer100g ?? 0) * factor,
      carbs: (ingredient.carbsPer100g ?? 0) * factor,
      fat: (ingredient.fatPer100g ?? 0) * factor,
      fiber: (ingredient.fiberPer100g ?? 0) * factor,
      matchedIngredients: 1,
      totalIngredients: 1,
    );
  }

  static NutritionSummary forIngredients(
    List<RecipeIngredient> items, {
    required List<Ingredient> catalog,
    double scale = 1.0,
  }) {
    final byId = {for (final i in catalog) i.id: i};
    final byName = buildNameLookup(catalog);

    double calories = 0;
    double protein = 0;
    double carbs = 0;
    double fat = 0;
    double fiber = 0;
    var matched = 0;

    for (final item in items) {
      final entry = forItem(
        item,
        catalogById: byId,
        catalogByName: byName,
        scale: scale,
      );
      if (entry != null) {
        calories += entry.calories;
        protein += entry.protein;
        carbs += entry.carbs;
        fat += entry.fat;
        fiber += entry.fiber;
        matched++;
      }
    }

    return NutritionSummary(
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: fiber,
      matchedIngredients: matched,
      totalIngredients: items.length,
    );
  }

  static NutritionSummary perServing(
    Recipe recipe, {
    required List<Ingredient> catalog,
  }) {
    final total = forIngredients(recipe.ingredients, catalog: catalog);
    final servings = recipe.servings > 0 ? recipe.servings : 1;
    return total.scale(1.0 / servings);
  }
}
