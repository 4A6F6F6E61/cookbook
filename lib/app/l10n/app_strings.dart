import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

class AppStrings {
  const AppStrings(this.languageCode);

  final String languageCode;
  bool get isDe => languageCode == 'de';

  static AppStrings of(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    return AppStrings(locale?.languageCode == 'en' ? 'en' : 'de');
  }

  String tr(String de, String en) => isDe ? de : en;

  // App identity & navigation
  String get appTitle => tr('Atelier Kochbuch', 'Atelier Cookbook');
  String get navRecipes => tr('Rezepte', 'Recipes');
  String get navMealPlan => tr('Wochenplan', 'Meal Plan');
  String get navShopping => tr('Einkauf', 'Shopping');
  String get navIngredients => tr('Zutaten', 'Ingredients');
  String get navSettings => tr('Einstellungen', 'Settings');
  String get newRecipe => tr('Neues Rezept', 'New Recipe');

  // Common actions
  String get cancel => tr('Abbrechen', 'Cancel');
  String get save => tr('Speichern', 'Save');
  String get publish => tr('Speichern', 'Publish');
  String get saveChanges => tr('Änderungen speichern', 'Save Changes');
  String get saveRecipe => tr('Rezept speichern', 'Save Recipe');
  String get update => tr('Aktualisieren', 'Update');
  String get delete => tr('Löschen', 'Delete');
  String get edit => tr('Bearbeiten', 'Edit');
  String get add => tr('Hinzufügen', 'Add');
  String get done => tr('Fertig', 'Done');
  String get back => tr('Zurück', 'Go back');
  String get tryAgain => tr('Erneut versuchen', 'Try again');
  String get resetFilters => tr('Filter zurücksetzen', 'Reset filters');
  String get remove => tr('Entfernen', 'Remove');
  String get all => tr('Alle', 'All');
  String get today => tr('Heute', 'Today');
  String get servings => tr('Portionen', 'Servings');
  String get servShort => tr('Port.', 'serv');
  String get minShort => tr('Min.', 'min');
  String get noPhotoYet => tr('Noch kein Foto', 'No photo yet');

  // Auth
  String get authSubtitle => tr(
        'Deine Rezepte, Live-Nährwerte, Wochenpläne und smarte Einkaufslisten — synchronisiert mit Supabase.',
        'Your recipes, live nutrition, weekly meal plans, and smart grocery lists — synced with Supabase.',
      );
  String get welcomeBack => tr('Willkommen zurück', 'Welcome back');
  String get createAccount => tr('Konto erstellen', 'Create account');
  String get signIn => tr('Anmelden', 'Sign in');
  String get signInDesc => tr(
        'Melde dich mit deinem Super-Konto an, um dein Kochbuch zu öffnen.',
        'Sign in with your Super account to access your cookbook.',
      );
  String get signUpDesc => tr(
        'Starte dein persönliches Kochbuch mit Nährwerten und Wochenplaner.',
        'Start building your personal cookbook and meal planner.',
      );
  String get authFailed => tr('Anmeldung fehlgeschlagen', 'Authentication failed');
  String get email => tr('E-Mail', 'Email');
  String get emailPlaceholder => tr('koch@beispiel.de', 'chef@example.com');
  String get emailInvalid => tr(
        'Bitte gib eine gültige E-Mail-Adresse ein',
        'Enter a valid email address',
      );
  String get password => tr('Passwort', 'Password');
  String get passwordTooShort => tr(
        'Das Passwort muss mindestens 6 Zeichen lang sein',
        'Password must be at least 6 characters',
      );
  String get accountCreated => tr('Konto erstellt', 'Account created');
  String get accountCreatedDesc => tr(
        'Prüfe dein Postfach zur Bestätigung und melde dich anschließend an.',
        'Check your email to confirm your account, then sign in.',
      );
  String get privacyBadge => tr(
        'Standardmäßig privat · Row-Level-Security aktiv',
        'Private by default · Row-level security enabled',
      );

  // Domain mappings (store canonical EN keys in DB, display localized)
  String recipeCategory(String key) {
    if (!isDe) return key;
    return switch (key) {
      'All' => 'Alle',
      'Breakfast' => 'Frühstück',
      'Lunch' => 'Mittagessen',
      'Dinner' => 'Abendessen',
      'Salad' => 'Salat',
      'Soup' => 'Suppe',
      'Side' => 'Beilage',
      'Snack' => 'Snack',
      'Dessert' => 'Dessert',
      'Baking' => 'Backen',
      'Drink' => 'Getränk',
      _ => key,
    };
  }

  String ingredientCategory(String key) {
    if (!isDe) return key;
    return switch (key) {
      'All' => 'Alle',
      'Produce' => 'Obst & Gemüse',
      'Meat & Seafood' => 'Fleisch & Fisch',
      'Dairy & Eggs' => 'Milch & Eier',
      'Pantry & Grains' => 'Vorrat & Getreide',
      'Oils & Condiments' => 'Öle & Soßen',
      'Spices & Herbs' => 'Gewürze & Kräuter',
      'Bakery' => 'Bäckerei',
      'Nuts & Seeds' => 'Nüsse & Samen',
      'Frozen' => 'Tiefkühl',
      'Beverages' => 'Getränke',
      'Other' => 'Sonstiges',
      _ => key,
    };
  }

  String unitLabel(String unit) {
    final u = unit.trim().toLowerCase();
    if (!isDe) return unit.trim();
    return switch (u) {
      'tbsp' => 'EL',
      'tsp' => 'TL',
      'pcs' => 'Stk.',
      'clove' => 'Zehe',
      'slice' => 'Scheibe',
      'cup' => 'Tasse',
      'pinch' => 'Prise',
      'bunch' => 'Bund',
      'can' => 'Dose',
      _ => unit.trim(),
    };
  }

  String difficultyLabel(String value) => switch (value) {
        'easy' => tr('Einfach', 'Easy'),
        'hard' => tr('Anspruchsvoll', 'Challenging'),
        _ => tr('Mittel', 'Medium'),
      };

  String mealTypeLabel(String value) => switch (value) {
        'breakfast' => tr('Frühstück', 'Breakfast'),
        'lunch' => tr('Mittagessen', 'Lunch'),
        'snack' => tr('Snack', 'Snack'),
        _ => tr('Abendessen', 'Dinner'),
      };

  String nutritionSourceLabel(String source) => switch (source) {
        'usda_seed' => 'USDA',
        'ai_estimated' => tr('KI-Schätzung', 'AI Est.'),
        'open_food_facts' => 'OpenFoodFacts',
        _ => tr('Eigen', 'Custom'),
      };

  List<String> get suggestedTags => isDe
      ? const [
          'Proteinreich',
          'Schnell',
          'Feierabend',
          'Meal Prep',
          'Vegetarisch',
          'Vegan',
          'Glutenfrei',
          'Low Carb',
          'Soulfood',
          'One-Pot',
          'Gesund',
          'Scharf',
          'Italienisch',
          'Asiatisch',
          'Mediterran',
        ]
      : const [
          'High Protein',
          'Quick',
          'Weeknight',
          'Meal Prep',
          'Vegetarian',
          'Vegan',
          'Gluten-Free',
          'Low Carb',
          'Comfort Food',
          'One-Pot',
          'Healthy',
          'Spicy',
          'Italian',
          'Asian',
          'Mediterranean',
        ];

  String styleLabel(String name) => switch (name) {
        'fluid' => tr('Fluid', 'Fluid'),
        'crisp' => tr('Klar', 'Crisp'),
        'pebble' => tr('Rund', 'Pebble'),
        'sharp' => tr('Kantig', 'Sharp'),
        _ => name,
      };

  String colorSchemeLabel(ColorSchemes scheme) {
    if (!isDe) return scheme.label;
    return switch (scheme) {
      ColorSchemes.slate => 'Schiefer',
      ColorSchemes.ocean => 'Ozean',
      ColorSchemes.graphite => 'Graphit',
      ColorSchemes.forest => 'Wald',
      ColorSchemes.iris => 'Iris',
      ColorSchemes.ember => 'Glut',
      ColorSchemes.rose => 'Rosé',
    };
  }

  // Date formatting
  String formatMonthDay(DateTime date) =>
      DateFormat.MMMd(languageCode).format(date);

  String formatFullMonthDay(DateTime date) =>
      DateFormat.yMMMd(languageCode).format(date);

  String formatWeekday(DateTime date) =>
      DateFormat.EEEE(languageCode).format(date);

  String formatShortWeekday(DateTime date) =>
      DateFormat.E(languageCode).format(date);

  String formatWeekdayMonthDay(DateTime date) =>
      DateFormat.MMMEd(languageCode).format(date);

  // Nutrition card
  String get nutritionPerServing =>
      tr('Nährwerte pro Portion', 'Nutrition per serving');
  String get liveNutritionPreview => tr(
        'Live-Nährwertvorschau (pro Portion)',
        'Live nutrition preview (per serving)',
      );
  String get addIngredientsForMacros => tr(
        'Füge Zutaten hinzu, um Nährwerte automatisch zu berechnen.',
        'Add ingredients to calculate macros automatically.',
      );
  String matchedIngredientsCount(int matched, int total) => tr(
        '$matched von $total Zutaten zugeordnet',
        '$matched of $total ingredients matched',
      );
  String estimateCount(int count) => tr('Schätzen ($count)', 'Estimate ($count)');
  String get noNutritionYet =>
      tr('Noch keine Nährwerte vorhanden', 'No nutrition data yet');
  String get noNutritionDesc => tr(
        'Verknüpfe Zutaten aus dem Katalog oder nutze die smarte Schätzung für Kalorien und Makros.',
        'Link ingredients from the catalog or use smart estimation to calculate calories and macros.',
      );
  String get smartEstimateMacros =>
      tr('Makros smart schätzen', 'Smart Estimate Macros');
  String get protein => tr('Protein', 'Protein');
  String get carbs => tr('Kohlenhydrate', 'Carbs');
  String get carbsShort => tr('KH', 'C');
  String get fat => tr('Fett', 'Fat');
  String get fatShort => tr('F', 'F');
  String get fiber => tr('Ballaststoffe', 'Fiber');
  String get calories => tr('Kalorien', 'Calories');
}
