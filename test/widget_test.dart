import 'package:cookbook/app/l10n/locale_controller.dart';
import 'package:cookbook/core/nutrition/ingredient_parser.dart';
import 'package:cookbook/core/nutrition/nutrition_calculator.dart';
import 'package:cookbook/core/widgets/nutrition_summary_card.dart';
import 'package:cookbook/data/models/ingredient.dart';
import 'package:cookbook/data/models/recipe.dart';
import 'package:cookbook/data/models/recipe_ingredient.dart';
import 'package:cookbook/features/auth/auth_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:una/una.dart';

void main() {
  const catalog = [
    Ingredient(
      id: 'ing-chicken',
      name: 'Chicken Breast',
      nameDe: 'Hähnchenbrust',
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
      nameDe: 'Ei',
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
      nameDe: 'Olivenöl',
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

  group('IngredientParser (DE & EN)', () {
    test('parses English weight, name, and comma notes', () {
      final parsed = IngredientParser.parse('200g chicken breast, diced');
      expect(parsed.quantity, 200);
      expect(parsed.unit, 'g');
      expect(parsed.name, 'Chicken breast');
      expect(parsed.notes, 'diced');

      final matched = IngredientParser.findBestMatch(parsed.name, catalog);
      expect(matched?.id, 'ing-chicken');
    });

    test('parses German units and matches German catalog names', () {
      final parsedOil = IngredientParser.parse('2 EL Olivenöl');
      expect(parsedOil.quantity, 2);
      expect(parsedOil.unit, 'tbsp');
      expect(parsedOil.name, 'Olivenöl');
      expect(
        IngredientParser.findBestMatch(parsedOil.name, catalog)?.id,
        'ing-oil',
      );

      final parsedChicken =
          IngredientParser.parse('250g Hähnchenbrust, gewürfelt');
      expect(parsedChicken.quantity, 250);
      expect(parsedChicken.unit, 'g');
      expect(parsedChicken.notes, 'gewürfelt');
      expect(
        IngredientParser.findBestMatch(parsedChicken.name, catalog)?.id,
        'ing-chicken',
      );
    });

    test('matches both English and German plurals to singular catalog items', () {
      final parsedEn = IngredientParser.parse('3 eggs');
      expect(parsedEn.quantity, 3);
      expect(parsedEn.unit, 'pcs');
      expect(
        IngredientParser.findBestMatch(parsedEn.name, catalog)?.id,
        'ing-egg',
      );

      final parsedDe = IngredientParser.parse('3 Eier');
      expect(parsedDe.quantity, 3);
      expect(parsedDe.unit, 'pcs');
      expect(
        IngredientParser.findBestMatch(parsedDe.name, catalog)?.id,
        'ing-egg',
      );
    });
  });

  group('NutritionCalculator', () {
    test('computes per-serving macros accurately across units and languages', () {
      final recipe = Recipe(
        id: 'r1',
        userId: 'u1',
        title: 'Hähnchen & Eier',
        servings: 2,
        ingredients: const [
          RecipeIngredient(
            id: 'ri1',
            name: 'Hähnchenbrust',
            quantity: 200,
            unit: 'g',
          ),
          RecipeIngredient(
            id: 'ri2',
            ingredientId: 'ing-egg',
            name: 'Ei',
            quantity: 2,
            unit: 'pcs',
          ),
          RecipeIngredient(
            id: 'ri3',
            name: 'Olivenöl',
            quantity: 1,
            unit: 'tbsp',
          ),
        ],
      );

      final perServing = NutritionCalculator.perServing(
        recipe,
        catalog: catalog,
      );

      expect(perServing.matchedIngredients, 3);
      expect(perServing.totalIngredients, 3);
      expect(perServing.calories, closeTo(296.17, 0.5));
      expect(perServing.protein, closeTo(37.3, 0.2));
    });
  });

  group('Una widgets (DE & EN)', () {
    testWidgets('AuthScreen renders in German by default', (tester) async {
      await tester.pumpWidget(
        UnaApp(
          locale: const Locale('de'),
          supportedLocales: LocaleController.supportedLocales,
          theme: UnaThemeData(colorScheme: const EmberColorScheme.light()),
          home: const AuthScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Atelier Kochbuch'), findsOneWidget);
      expect(find.text('E-Mail'), findsOneWidget);
      expect(find.text('Passwort'), findsOneWidget);
    });

    testWidgets('AuthScreen switches to English cleanly', (tester) async {
      await tester.pumpWidget(
        UnaApp(
          locale: const Locale('en'),
          supportedLocales: LocaleController.supportedLocales,
          theme: UnaThemeData(colorScheme: const EmberColorScheme.light()),
          home: const AuthScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Atelier Cookbook'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
    });

    testWidgets('NutritionSummaryCard renders German labels cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        UnaApp(
          locale: const Locale('de'),
          supportedLocales: LocaleController.supportedLocales,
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

      expect(find.text('Nährwerte pro Portion'), findsOneWidget);
      expect(find.text('520'), findsOneWidget);
      expect(find.text('42g'), findsOneWidget);
      expect(find.text('5 von 5 Zutaten zugeordnet'), findsOneWidget);
    });
  });
}
