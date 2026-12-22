import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../../app/l10n/app_strings.dart';
import '../../../core/nutrition/nutrition_calculator.dart';
import '../../../core/widgets/recipe_image.dart';
import '../../../data/models/recipe.dart';

class RecipeCard extends StatelessWidget {
  const RecipeCard({
    required this.recipe,
    required this.nutrition,
    required this.onTap,
    required this.onToggleFavorite,
    required this.onAddToMealPlan,
    required this.onAddToShoppingList,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final Recipe recipe;
  final NutritionSummary nutrition;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final VoidCallback onAddToMealPlan;
  final VoidCallback onAddToShoppingList;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final s = AppStrings.of(context);

    return UnaContextMenuRegion(
      items: [
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.pencilSimple),
          onPressed: onEdit,
          child: Text(s.tr('Rezept bearbeiten', 'Edit recipe')),
        ),
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.calendarPlus),
          onPressed: onAddToMealPlan,
          child: Text(s.tr('Zum Wochenplan hinzufügen', 'Plan for meal')),
        ),
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.shoppingCartSimple),
          onPressed: onAddToShoppingList,
          child: Text(
            s.tr('Auf die Einkaufsliste', 'Add to shopping list'),
          ),
        ),
        const UnaMenuDivider(),
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.trash),
          destructive: true,
          onPressed: onDelete,
          child: Text(s.tr('Rezept löschen', 'Delete recipe')),
        ),
      ],
      child: UnaCard(
        onTap: onTap,
        style: UnaCardTheme(padding: EdgeInsets.zero),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: RecipeCoverImage(
                    imageUrl: recipe.imageUrl,
                    title: recipe.title,
                    borderRadius: BorderRadius.vertical(
                      top: theme.radii.lg.topLeft,
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: UnaGlass(
                    frosted: false,
                    color: scheme.card.withValues(alpha: 0.88),
                    borderRadius: theme.radii.full,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Text(
                      s.recipeCategory(recipe.category),
                      style: theme.textTheme.caption.copyWith(
                        color: scheme.foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: UnaGlass(
                    frosted: false,
                    color: scheme.card.withValues(alpha: 0.86),
                    borderRadius: theme.radii.full,
                    child: UnaIconButton.ghost(
                      size: UnaButtonSize.sm,
                      semanticLabel: recipe.isFavorite
                          ? s.tr(
                              'Aus Favoriten entfernen',
                              'Remove from favorites',
                            )
                          : s.tr('Zu Favoriten hinzufügen', 'Add to favorites'),
                      icon: PhosphorIcon(
                        recipe.isFavorite
                            ? PhosphorIconsFill.heart
                            : PhosphorIconsRegular.heart,
                        color: recipe.isFavorite
                            ? scheme.destructive
                            : scheme.foreground,
                      ),
                      onPressed: onToggleFavorite,
                    ),
                  ),
                ),
                if (nutrition.hasData)
                  Positioned(
                    bottom: 10,
                    right: 10,
                    child: UnaGlass(
                      frosted: false,
                      color: scheme.card.withValues(alpha: 0.9),
                      borderRadius: theme.radii.full,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PhosphorIcon(
                            PhosphorIconsFill.flame,
                            size: 13,
                            color: scheme.tint,
                          ),
                          const Gap.xs(),
                          Text(
                            '${nutrition.calories.round()} kcal',
                            style: theme.textTheme.caption.copyWith(
                              color: scheme.foreground,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            UnaPadding.all(
              4,
              child: UnaColumn(
                gap: GapSize.sm,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          recipe.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.large.copyWith(
                            color: scheme.foreground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      UnaDropdownMenu(
                        builder: (context, controller, child) =>
                            UnaIconButton.ghost(
                          size: UnaButtonSize.sm,
                          icon: const PhosphorIcon(
                            PhosphorIconsRegular.dotsThree,
                          ),
                          semanticLabel:
                              s.tr('Rezept-Optionen', 'Recipe options'),
                          onPressed: controller.toggle,
                        ),
                        items: [
                          UnaMenuItem(
                            leading: const PhosphorIcon(
                              PhosphorIconsRegular.pencilSimple,
                            ),
                            onPressed: onEdit,
                            child: Text(s.edit),
                          ),
                          UnaMenuItem(
                            leading: const PhosphorIcon(
                              PhosphorIconsRegular.calendarPlus,
                            ),
                            onPressed: onAddToMealPlan,
                            child: Text(
                              s.tr(
                                'Zum Wochenplan hinzufügen',
                                'Add to meal plan',
                              ),
                            ),
                          ),
                          UnaMenuItem(
                            leading: const PhosphorIcon(
                              PhosphorIconsRegular.shoppingCartSimple,
                            ),
                            onPressed: onAddToShoppingList,
                            child: Text(
                              s.tr(
                                'Auf die Einkaufsliste',
                                'Add to shopping list',
                              ),
                            ),
                          ),
                          const UnaMenuDivider(),
                          UnaMenuItem(
                            leading: const PhosphorIcon(
                              PhosphorIconsRegular.trash,
                            ),
                            destructive: true,
                            onPressed: onDelete,
                            child: Text(s.delete),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (recipe.description.isNotEmpty)
                    Text(
                      recipe.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.muted,
                    ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _MetaChip(
                        icon: PhosphorIconsRegular.clock,
                        label: '${recipe.totalTimeMinutes} ${s.minShort}',
                      ),
                      _MetaChip(
                        icon: PhosphorIconsRegular.users,
                        label: '${recipe.servings} ${s.servShort}',
                      ),
                      _MetaChip(
                        icon: PhosphorIconsRegular.chefHat,
                        label: s.difficultyLabel(recipe.difficulty),
                      ),
                      if (nutrition.hasData)
                        _MetaChip(
                          icon: PhosphorIconsRegular.barbell,
                          label: '${nutrition.protein.round()}g P',
                        ),
                    ],
                  ),
                  if (recipe.tags.isNotEmpty || recipe.rating != null) ...[
                    const UnaDivider(margin: EdgeInsets.zero),
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final tag in recipe.tags.take(3))
                                UnaBadge.secondary(child: Text(tag)),
                            ],
                          ),
                        ),
                        if (recipe.rating != null) ...[
                          const Gap.sm(),
                          UnaRating(
                            value: recipe.rating!.toDouble(),
                            size: 14,
                            semanticLabel: s.tr(
                              '${recipe.rating} von 5 Sternen',
                              '${recipe.rating} out of 5 stars',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PhosphorIcon(icon, size: 14, color: scheme.mutedForeground),
        const Gap.xs(),
        Text(label, style: theme.textTheme.caption),
      ],
    );
  }
}
