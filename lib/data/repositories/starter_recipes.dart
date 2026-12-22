import '../../core/nutrition/ingredient_parser.dart';
import '../models/ingredient.dart';
import '../models/recipe.dart';
import '../models/recipe_ingredient.dart';
import '../models/recipe_step.dart';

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
  static List<StarterRecipeDraft> build(
    List<Ingredient> catalog, {
    required bool isGerman,
  }) {
    RecipeIngredient item(
      String canonicalEnName,
      double quantity,
      String unit, {
      String notesDe = '',
      String notesEn = '',
      String sectionDe = '',
      String sectionEn = '',
    }) {
      final matched = IngredientParser.findBestMatch(canonicalEnName, catalog);
      final displayName = matched != null
          ? matched.localizedName(isGerman: isGerman)
          : canonicalEnName;
      return RecipeIngredient(
        id: '',
        ingredientId: matched?.id,
        ingredient: matched,
        name: displayName,
        quantity: quantity,
        unit: unit,
        notes: isGerman ? notesDe : notesEn,
        section: isGerman ? sectionDe : sectionEn,
      );
    }

    return [
      StarterRecipeDraft(
        recipe: Recipe(
          id: '',
          userId: '',
          title: isGerman
              ? 'Zitronen-Kräuter-Lachs aus der Pfanne'
              : 'Lemon Herb Pan-Seared Salmon',
          description: isGerman
              ? 'Knusprig gebratenes Lachsfilet in Knoblauchbutter und frischer Zitrone auf gedünstetem Spinat und grünem Spargel.'
              : 'Crisp-skinned salmon fillets basted in garlic butter and bright lemon juice over wilted spinach and roasted asparagus.',
          category: 'Dinner',
          cuisine: isGerman ? 'Mediterran' : 'Mediterranean',
          difficulty: 'easy',
          prepTimeMinutes: 10,
          cookTimeMinutes: 15,
          servings: 2,
          imageUrl:
              'https://images.unsplash.com/photo-1467003909585-2f8a72700288?w=1200&q=80',
          tags: isGerman
              ? const ['Proteinreich', 'Schnell', 'Feierabend', 'Glutenfrei']
              : const ['High Protein', 'Quick', 'Weeknight', 'Gluten-Free'],
          isFavorite: true,
          rating: 5,
          notes: isGerman
              ? 'Den Lachs vor dem Würzen gut trocken tupfen, damit die Haut besonders knusprig wird.'
              : 'Pat the salmon completely dry before seasoning for ultra-crispy skin.',
        ),
        ingredients: [
          item(
            'Salmon Fillet',
            340,
            'g',
            notesDe: 'mit Haut, trocken getupft',
            notesEn: 'skin-on, patted dry',
          ),
          item('Olive Oil', 1, 'tbsp'),
          item('Butter', 1, 'tbsp'),
          item(
            'Garlic',
            3,
            'clove',
            notesDe: 'angedrückt',
            notesEn: 'smashed',
          ),
          item(
            'Lemon',
            1,
            'pcs',
            notesDe: 'Abrieb & Saft',
            notesEn: 'zested and juiced',
          ),
          item(
            'Asparagus',
            200,
            'g',
            notesDe: 'holzige Enden entfernt',
            notesEn: 'woody ends trimmed',
          ),
          item(
            'Spinach',
            90,
            'g',
            notesDe: 'frischer Babyspinat',
            notesEn: 'fresh baby leaves',
          ),
          item('Salt', 0.5, 'tsp'),
          item('Black Pepper', 0.5, 'tsp'),
        ],
        steps: isGerman
            ? const [
                RecipeStep(
                  id: '',
                  title: 'Vorbereiten & Würzen',
                  instruction:
                      'Lachsfilets mit Küchenpapier trocken tupfen und rundum großzügig mit Salz, frisch gemahlenem Pfeffer und Zitronenabrieb würzen.',
                  durationMinutes: 3,
                ),
                RecipeStep(
                  id: '',
                  title: 'Auf der Haut anbraten',
                  instruction:
                      'Olivenöl in einer schweren Pfanne bei mittlerer bis hoher Hitze erhitzen. Lachs mit der Hautseite nach unten hineinlegen, 15 Sekunden sanft andrücken und 5 Minuten knusprig braten.',
                  durationMinutes: 5,
                ),
                RecipeStep(
                  id: '',
                  title: 'In Knoblauchbutter aromatisieren',
                  instruction:
                      'Filets wenden und Butter, angedrückten Knoblauch sowie Spargel dazugeben. Den Lachs 4 Minuten lang immer wieder mit der schäumenden Butter übergießen.',
                  durationMinutes: 4,
                ),
                RecipeStep(
                  id: '',
                  title: 'Spinat schwenken & anrichten',
                  instruction:
                      'Lachs und Spargel auf vorgewärmte Teller legen. Spinat mit frischem Zitronensaft 1 Minute in der warmen Pfanne zusammenfallen lassen und dazu servieren.',
                  durationMinutes: 2,
                ),
              ]
            : const [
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
        recipe: Recipe(
          id: '',
          userId: '',
          title: isGerman
              ? 'Cremige Knoblauch-Parmesan-Hähnchenpasta'
              : 'Creamy Garlic Parmesan Chicken Pasta',
          description: isGerman
              ? 'Goldbraun gebratene Hähnchenbrust auf al dente Spaghetti in samtiger Knoblauch-Parmesan-Soße mit Kirschtomaten und frischem Basilikum.'
              : 'Golden seared chicken breast sliced over al dente spaghetti tossed in a velvety garlic-parmesan sauce with blistered cherry tomatoes and fresh basil.',
          category: 'Dinner',
          cuisine: isGerman ? 'Italienisch' : 'Italian',
          difficulty: 'medium',
          prepTimeMinutes: 15,
          cookTimeMinutes: 25,
          servings: 3,
          imageUrl:
              'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=1200&q=80',
          tags: isGerman
              ? const ['Soulfood', 'Proteinreich', 'Italienisch']
              : const ['Comfort Food', 'High Protein', 'Italian'],
          rating: 5,
          notes: isGerman
              ? 'Eine Kelle Nudelwasser auffangen — damit wird die Soße besonders seidig und glänzend.'
              : 'Reserve a ladle of starchy pasta water to loosen the sauce to a glossy finish.',
        ),
        ingredients: [
          item('Spaghetti', 270, 'g'),
          item(
            'Chicken Breast',
            400,
            'g',
            notesDe: 'in Medaillons geschnitten',
            notesEn: 'sliced into cutlets',
          ),
          item('Olive Oil', 1.5, 'tbsp'),
          item(
            'Garlic',
            4,
            'clove',
            notesDe: 'fein gehackt',
            notesEn: 'finely minced',
          ),
          item(
            'Cherry Tomatoes',
            220,
            'g',
            notesDe: 'halbiert',
            notesEn: 'halved',
          ),
          item(
            'Heavy Cream',
            120,
            'ml',
            sectionDe: 'Soße',
            sectionEn: 'Sauce',
          ),
          item(
            'Chicken Broth',
            120,
            'ml',
            sectionDe: 'Soße',
            sectionEn: 'Sauce',
          ),
          item(
            'Parmesan Cheese',
            75,
            'g',
            notesDe: 'frisch gerieben',
            notesEn: 'freshly grated',
            sectionDe: 'Soße',
            sectionEn: 'Sauce',
          ),
          item(
            'Spinach',
            80,
            'g',
            sectionDe: 'Soße',
            sectionEn: 'Sauce',
          ),
          item(
            'Fresh Basil',
            15,
            'g',
            notesDe: 'gezupft',
            notesEn: 'torn',
          ),
        ],
        steps: isGerman
            ? const [
                RecipeStep(
                  id: '',
                  title: 'Pasta kochen',
                  instruction:
                      'Einen großen Topf Salzwasser zum Kochen bringen. Spaghetti ca. 9 Minuten bissfest garen. Vor dem Abgießen 1 Tasse Nudelwasser auffangen.',
                  durationMinutes: 9,
                ),
                RecipeStep(
                  id: '',
                  title: 'Hähnchen anbraten',
                  instruction:
                      'Hähnchenbrust mit Salz und Pfeffer würzen und im Olivenöl bei mittelhoher Hitze je Seite 4 Minuten goldbraun braten. Kurz auf einem Brett ruhen lassen.',
                  durationMinutes: 8,
                ),
                RecipeStep(
                  id: '',
                  title: 'Soße ansetzen',
                  instruction:
                      'Hitze reduzieren. Knoblauch und Kirschtomaten 3 Minuten anschwitzen, bis die Tomaten weich werden. Mit Hühnerbrühe und Sahne ablöschen und 4 Minuten leicht köcheln lassen.',
                  durationMinutes: 7,
                ),
                RecipeStep(
                  id: '',
                  title: 'Vermengen & Servieren',
                  instruction:
                      'Parmesan und Spinat einrühren, bis die Soße sämig ist. Spaghetti mit etwas Nudelwasser unterschwenken, mit aufgeschnittenem Hähnchen und Basilikum anrichten.',
                  durationMinutes: 2,
                ),
              ]
            : const [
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
        recipe: Recipe(
          id: '',
          userId: '',
          title: isGerman
              ? 'Protein-Beeren Overnight Oats'
              : 'Protein Berry Overnight Oats',
          description: isGerman
              ? 'Cremige Haferflocken über Nacht gezogen mit griechischem Joghurt, Chiasamen, Ahornsirup, Blaubeeren und gehackten Mandeln.'
              : 'Creamy chilled oats steeped with Greek yogurt, chia seeds, maple syrup, and topped with juicy blueberries and toasted almonds.',
          category: 'Breakfast',
          cuisine: isGerman ? 'Modern' : 'Modern',
          difficulty: 'easy',
          prepTimeMinutes: 5,
          cookTimeMinutes: 0,
          servings: 2,
          imageUrl:
              'https://images.unsplash.com/photo-1517673400267-0251440c45dc?w=1200&q=80',
          tags: isGerman
              ? const ['Meal Prep', 'Gesund', 'Vegetarisch', 'Schnell']
              : const ['Meal Prep', 'Healthy', 'Vegetarian', 'Quick'],
          isFavorite: true,
          rating: 4,
          notes: isGerman
              ? 'Hält sich in verschlossenen Gläsern bis zu 4 Tage im Kühlschrank.'
              : 'Keeps well in sealed jars in the fridge for up to 4 days.',
        ),
        ingredients: [
          item('Rolled Oats', 120, 'g'),
          item('Greek Yogurt', 180, 'g'),
          item('Milk (Whole)', 240, 'ml'),
          item('Chia Seeds', 2, 'tbsp'),
          item('Maple Syrup', 2, 'tbsp'),
          item('Blueberries', 120, 'g'),
          item(
            'Almonds',
            30,
            'g',
            notesDe: 'grob gehackt',
            notesEn: 'roughly chopped',
          ),
          item('Cinnamon', 0.5, 'tsp'),
        ],
        steps: isGerman
            ? const [
                RecipeStep(
                  id: '',
                  title: 'Basis verrühren',
                  instruction:
                      'Milch, griechischen Joghurt, Ahornsirup und Zimt in einer Schüssel oder zwei Gläsern glatt verrühren.',
                  durationMinutes: 2,
                ),
                RecipeStep(
                  id: '',
                  title: 'Quellen lassen',
                  instruction:
                      'Haferflocken und Chiasamen gründlich unterrühren. Abdecken und mindestens 4 Stunden oder über Nacht im Kühlschrank ziehen lassen.',
                ),
                RecipeStep(
                  id: '',
                  title: 'Toppen & Genießen',
                  instruction:
                      'Einmal umrühren (bei Bedarf mit einem Schuss Milch auflockern) und mit frischen Blaubeeren sowie gehackten Mandeln toppen.',
                  durationMinutes: 2,
                ),
              ]
            : const [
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
