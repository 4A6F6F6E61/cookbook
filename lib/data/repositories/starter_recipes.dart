import '../models/ingredient.dart';
import '../models/recipe.dart';
import '../models/recipe_ingredient.dart';
import '../models/recipe_step.dart';
import '../../core/nutrition/ingredient_parser.dart';

class StarterRecipeDraft {
  const StarterRecipeDraft({
    required this.recipe,
    required this.ingredients,
    required this.steps,
  });

  final Recipe recipe;
  final List<RecipeIngredient> ingredients;
  final List<RecipeStep> steps;
}

abstract final class StarterRecipes {
  static List<StarterRecipeDraft> build(List<Ingredient> catalog) {
    RecipeIngredient item(
      String name,
      double quantity,
      String unit, {
      String notes = '',
      String section = '',
    }) {
      final matched = IngredientParser.findBestMatch(name, catalog);
      return RecipeIngredient(
        id: '',
        ingredientId: matched?.id,
        ingredient: matched,
        name: matched?.name ?? name,
        quantity: quantity,
        unit: unit,
        notes: notes,
        section: section,
      );
    }

    return [
      StarterRecipeDraft(
        recipe: const Recipe(
          id: '',
          userId: '',
          title: 'Lemon Herb Pan-Seared Salmon',
          description:
              'Crisp-skinned salmon fillets basted in garlic butter and bright lemon juice over wilted spinach and roasted asparagus.',
          category: 'Dinner',
          cuisine: 'Mediterranean',
          difficulty: 'easy',
          prepTimeMinutes: 10,
          cookTimeMinutes: 15,
          servings: 2,
          imageUrl:
              'https://images.unsplash.com/photo-1467003909585-2f8a72700288?w=1200&q=80',
          tags: ['High Protein', 'Quick', 'Weeknight', 'Gluten-Free'],
          isFavorite: true,
          rating: 5,
          notes:
              'Pat the salmon completely dry before seasoning for ultra-crispy skin.',
        ),
        ingredients: [
          item('Salmon Fillet', 340, 'g', notes: 'skin-on, patted dry'),
          item('Olive Oil', 1, 'tbsp'),
          item('Butter', 1, 'tbsp'),
          item('Garlic', 3, 'clove', notes: 'smashed'),
          item('Lemon', 1, 'pcs', notes: 'zested and juiced'),
          item('Asparagus', 200, 'g', notes: 'woody ends trimmed'),
          item('Spinach', 90, 'g', notes: 'fresh baby leaves'),
          item('Salt', 0.5, 'tsp'),
          item('Black Pepper', 0.5, 'tsp'),
        ],
        steps: const [
          RecipeStep(
            id: '',
            title: 'Prep & Season',
            instruction:
                'Pat salmon fillets dry with paper towels. Season generously on all sides with salt, freshly cracked black pepper, and lemon zest.',
            durationMinutes: 3,
          ),
          RecipeStep(
            id: '',
            title: 'Sear Skin-Side Down',
            instruction:
                'Heat olive oil in a heavy skillet over medium-high heat. Place salmon skin-side down, pressing gently for 15 seconds so the skin stays flat. Sear undisturbed for 5 minutes until crisp.',
            durationMinutes: 5,
          ),
          RecipeStep(
            id: '',
            title: 'Garlic Butter Baste',
            instruction:
                'Flip fillets and add butter, smashed garlic cloves, and asparagus to the pan. Baste the salmon continuously with the foaming butter for 4 minutes until cooked through.',
            durationMinutes: 4,
          ),
          RecipeStep(
            id: '',
            title: 'Wilt Spinach & Serve',
            instruction:
                'Transfer salmon and asparagus to warm plates. Toss spinach into the warm skillet with fresh lemon juice for 1 minute until just wilted, then plate alongside the fish.',
            durationMinutes: 2,
          ),
        ],
      ),
      StarterRecipeDraft(
        recipe: const Recipe(
          id: '',
          userId: '',
          title: 'Creamy Garlic Parmesan Chicken Pasta',
          description:
              'Golden seared chicken breast sliced over al dente spaghetti tossed in a velvety garlic-parmesan sauce with blistered cherry tomatoes and fresh basil.',
          category: 'Dinner',
          cuisine: 'Italian',
          difficulty: 'medium',
          prepTimeMinutes: 15,
          cookTimeMinutes: 25,
          servings: 3,
          imageUrl:
              'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=1200&q=80',
          tags: ['Comfort Food', 'High Protein', 'Italian'],
          rating: 5,
          notes:
              'Reserve a ladle of starchy pasta water to loosen the sauce to a glossy finish.',
        ),
        ingredients: [
          item('Spaghetti', 270, 'g'),
          item('Chicken Breast', 400, 'g', notes: 'sliced into cutlets'),
          item('Olive Oil', 1.5, 'tbsp'),
          item('Garlic', 4, 'clove', notes: 'finely minced'),
          item('Cherry Tomatoes', 220, 'g', notes: 'halved'),
          item('Heavy Cream', 120, 'ml', section: 'Sauce'),
          item('Chicken Broth', 120, 'ml', section: 'Sauce'),
          item('Parmesan Cheese', 75, 'g', notes: 'freshly grated', section: 'Sauce'),
          item('Spinach', 80, 'g', section: 'Sauce'),
          item('Fresh Basil', 15, 'g', notes: 'torn'),
        ],
        steps: const [
          RecipeStep(
            id: '',
            title: 'Cook Pasta',
            instruction:
                'Bring a large pot of salted water to a boil. Cook spaghetti until just shy of al dente, about 9 minutes. Reserve 1 cup of pasta cooking water before draining.',
            durationMinutes: 9,
          ),
          RecipeStep(
            id: '',
            title: 'Sear Chicken',
            instruction:
                'Season chicken breast with salt and pepper. Sear in olive oil over medium-high heat for 4 minutes per side until golden and cooked to 74°C. Transfer to a board to rest.',
            durationMinutes: 8,
          ),
          RecipeStep(
            id: '',
            title: 'Build the Sauce',
            instruction:
                'Lower heat to medium. Sauté garlic and cherry tomatoes for 3 minutes until tomatoes soften. Pour in chicken broth and heavy cream, simmering gently for 4 minutes.',
            durationMinutes: 7,
          ),
          RecipeStep(
            id: '',
            title: 'Toss & Finish',
            instruction:
                'Stir in grated Parmesan and spinach until melted and silky. Toss in the spaghetti with splashes of pasta water. Top with sliced chicken and torn fresh basil.',
            durationMinutes: 2,
          ),
        ],
      ),
      StarterRecipeDraft(
        recipe: const Recipe(
          id: '',
          userId: '',
          title: 'Protein Berry Overnight Oats',
          description:
              'Creamy chilled oats steeped with Greek yogurt, chia seeds, maple syrup, and topped with juicy blueberries and toasted almonds.',
          category: 'Breakfast',
          cuisine: 'Modern',
          difficulty: 'easy',
          prepTimeMinutes: 5,
          cookTimeMinutes: 0,
          servings: 2,
          imageUrl:
              'https://images.unsplash.com/photo-1517673400267-0251440c45dc?w=1200&q=80',
          tags: ['Meal Prep', 'Healthy', 'Vegetarian', 'Quick'],
          isFavorite: true,
          rating: 4,
          notes:
              'Keeps well in sealed jars in the fridge for up to 4 days.',
        ),
        ingredients: [
          item('Rolled Oats', 120, 'g'),
          item('Greek Yogurt', 180, 'g'),
          item('Milk (Whole)', 240, 'ml'),
          item('Chia Seeds', 2, 'tbsp'),
          item('Maple Syrup', 2, 'tbsp'),
          item('Blueberries', 120, 'g'),
          item('Almonds', 30, 'g', notes: 'roughly chopped'),
          item('Cinnamon', 0.5, 'tsp'),
        ],
        steps: const [
          RecipeStep(
            id: '',
            title: 'Combine Base',
            instruction:
                'In a bowl or two jars, whisk together milk, Greek yogurt, maple syrup, and cinnamon until smooth.',
            durationMinutes: 2,
          ),
          RecipeStep(
            id: '',
            title: 'Fold & Chill',
            instruction:
                'Stir in rolled oats and chia seeds thoroughly so no dry pockets remain. Cover and refrigerate for at least 4 hours or overnight.',
          ),
          RecipeStep(
            id: '',
            title: 'Top & Serve',
            instruction:
                'Give the chilled oats a stir, loosening with a splash of milk if needed, and top with fresh blueberries and chopped almonds.',
            durationMinutes: 2,
          ),
        ],
      ),
    ];
  }
}
