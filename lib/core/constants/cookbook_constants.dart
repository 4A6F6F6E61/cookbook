abstract final class CookbookConstants {
  static const List<String> recipeCategories = [
    'Breakfast',
    'Lunch',
    'Dinner',
    'Salad',
    'Soup',
    'Side',
    'Snack',
    'Dessert',
    'Baking',
    'Drink',
  ];

  static const List<String> ingredientCategories = [
    'Produce',
    'Meat & Seafood',
    'Dairy & Eggs',
    'Pantry & Grains',
    'Oils & Condiments',
    'Spices & Herbs',
    'Bakery',
    'Nuts & Seeds',
    'Frozen',
    'Beverages',
    'Other',
  ];

  static const List<String> commonUnits = [
    'g',
    'kg',
    'ml',
    'l',
    'pcs',
    'tbsp',
    'tsp',
    'cup',
    'clove',
    'slice',
    'oz',
    'lb',
    'pinch',
    'bunch',
    'can',
  ];

  static const List<String> difficulties = [
    'easy',
    'medium',
    'hard',
  ];

  static const List<String> mealTypes = [
    'breakfast',
    'lunch',
    'dinner',
    'snack',
  ];

  static const List<String> suggestedTags = [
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

  static String difficultyLabel(String value) => switch (value) {
        'easy' => 'Easy',
        'hard' => 'Challenging',
        _ => 'Medium',
      };

  static String mealTypeLabel(String value) => switch (value) {
        'breakfast' => 'Breakfast',
        'lunch' => 'Lunch',
        'snack' => 'Snack',
        _ => 'Dinner',
      };
}
