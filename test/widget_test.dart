import 'package:cookbook/core/nutrition/ingredient_parser.dart';
import 'package:cookbook/core/nutrition/nutrition_calculator.dart';
import 'package:cookbook/core/widgets/nutrition_summary_card.dart';
import 'package:cookbook/data/models/ingredient.dart';
import 'package:cookbook/data/models/recipe.dart';
import 'package:cookbook/data/models/recipe_ingredient.dart';
import 'package:cookbook/features/auth/auth_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:una/una.dart';

void main() {
  const catalog = [
    Ingredient(
      id: 'ing-chicken',
      name: 'Chicken Breast',
      category: 'Meat & Seafood',
      defaultUnit: 'g',
      gramsPerUnit: 175,
      caloriesPer100g: 165,
      proteinPer100g: 31,
      carbsPer100g: 0,
      fatPer100g: 3.6,
      fiberPer100g: 0,
      nutritionSource: 'usda_seed',
    ),
    Ingredient(
      id: 'ing-egg',
      name: 'Egg',
      category: 'Dairy & Eggs',
      defaultUnit: 'pcs',
      gramsPerUnit: 50,
      caloriesPer100g: 143,
      proteinPer100g: 12.6,
      carbsPer100g: 0.7,
      fatPer100g: 9.5,
      fiberPer100g: 0,
      nutritionSource: 'usda_seed',
    ),
    Ingredient(
      id: 'ing-oil',
      name: 'Olive Oil',
      category: 'Oils & Condiments',
      defaultUnit: 'tbsp',
      gramsPerUnit: 13.5,
      caloriesPer100g: 884,
      proteinPer100g: 0,
      carbsPer100g: 0,
      fatPer100g: 100,
      fiberPer100g: 0,
      nutritionSource: 'usda_seed',
    ),
  ];

  group('IngredientParser', () {
    test('parses weight, name, and comma notes', () {
      final parsed = IngredientParser.parse('200g chicken breast, diced');
      expect(parsed.quantity, 200);
      expect(parsed.unit, 'g');
      expect(parsed.name, 'Chicken breast');
      expect(parsed.notes, 'diced');

      final matched = IngredientParser.findBestMatch(parsed.name, catalog);
      expect(matched?.id, 'ing-chicken');
    });

    test('parses fractions and unit aliases', () {
      final parsed = IngredientParser.parse('1 1/2 tbsp olive oil');
      expect(parsed.quantity, closeTo(1.5, 0.001));
      expect(parsed.unit, 'tbsp');
      expect(parsed.name, 'Olive oil');
    });

    test('matches plurals to singular catalog items', () {
      final parsed = IngredientParser.parse('3 eggs');
      expect(parsed.quantity, 3);
      expect(parsed.unit, 'pcs');
      final matched = IngredientParser.findBestMatch(parsed.name, catalog);
      expect(matched?.id, 'ing-egg');
    });
  });

  group('NutritionCalculator', () {
    test('computes per-serving macros accurately across units', () {
      final recipe = Recipe(
        id: 'r1',
        userId: 'u1',
        title: 'Quick Chicken & Eggs',
        servings: 2,
        ingredients: const [
          RecipeIngredient(
            id: 'ri1',
            ingredientId: 'ing-chicken',
            name: 'Chicken Breast',
            quantity: 200,
            unit: 'g',
          ),
          RecipeIngredient(
            id: 'ri2',
            ingredientId: 'ing-egg',
            name: 'Egg',
            quantity: 2,
            unit: 'pcs',
          ),
          RecipeIngredient(
            id: 'ri3',
            ingredientId: 'ing-oil',
            name: 'Olive Oil',
            quantity: 1,
            unit: 'tbsp',
          ),
        ],
      );

      final perServing = NutritionCalculator.perServing(
        recipe,
        catalog: catalog,
      );

      // Total kcal: (2 * 165) + (1 * 143) + (0.135 * 884) = 330 + 143 + 119.34 = 592.34
      // Per serving (2): 296.17 kcal
      expect(perServing.matchedIngredients, 3);
      expect(perServing.totalIngredients, 3);
      expect(perServing.calories, closeTo(296.17, 0.5));
      expect(perServing.protein, closeTo(37.3, 0.2));
    });
  });

  group('Una widgets', () {
    testWidgets('AuthScreen renders cleanly inside UnaApp', (tester) async {
      await tester.pumpWidget(
        UnaApp(
          theme: UnaThemeData(colorScheme: const EmberColorScheme.light()),
          home: const AuthScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Atelier Cookbook'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
    });

    testWidgets('NutritionSummaryCard renders macro donut when data exists', (
      tester,
    ) async {
      await tester.pumpWidget(
        UnaApp(
          theme: UnaThemeData(colorScheme: const EmberColorScheme.light()),
          home: const UnaScaffold(
            body: UnaPageContainer(
              scrollable: true,
              child: NutritionSummaryCard(
                nutrition: NutritionSummary(
                  calories: 520,
                  protein: 42,
                  carbs: 38,
                  fat: 21,
                  fiber: 7,
                  matchedIngredients: 5,
                  totalIngredients: 5,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('520'), findsOneWidget);
      expect(find.text('42g'), findsOneWidget);
      expect(find.text('5 of 5 ingredients matched'), findsOneWidget);
    });
  });
}
