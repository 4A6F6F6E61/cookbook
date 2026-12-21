import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../../core/constants/cookbook_constants.dart';
import '../../../core/nutrition/nutrition_calculator.dart';
import '../../../core/widgets/nutrition_summary_card.dart';
import '../../../core/widgets/recipe_image.dart';
import '../../../data/models/recipe.dart';
import '../../../data/models/recipe_ingredient.dart';
import '../../../data/state/cookbook_store.dart';
import 'cook_mode_screen.dart';
import 'recipe_editor_screen.dart';

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({
    required this.store,
    required this.recipeId,
    super.key,
  });

  final CookbookStore store;
  final String recipeId;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  int? _targetServings;
  final Set<String> _checkedIds = {};
  bool _estimating = false;

  Future<void> _estimateMissing(Recipe recipe) async {
    setState(() => _estimating = true);
    try {
      final updated = await widget.store.estimateMissingForRecipe(recipe);
      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: updated > 0
              ? UnaToastVariant.success
              : UnaToastVariant.neutral,
          title: Text(
            updated > 0
                ? 'Estimated nutrition for $updated ingredient${updated == 1 ? '' : 's'}'
                : 'No additional nutrition matches found',
          ),
          description: const Text(
            'Matched items are saved to your ingredient catalog for instant reuse.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: UnaToastVariant.destructive,
          title: const Text('Estimation failed'),
          description: Text(e.toString()),
        ),
      );
    } finally {
      if (mounted) setState(() => _estimating = false);
    }
  }

  Future<void> _addToShoppingList(Recipe recipe, int servings) async {
    final added = await widget.store.addRecipeToShoppingList(
      recipe,
      targetServings: servings,
    );
    if (!mounted) return;
    UnaToaster.of(context).show(
      UnaToast(
        variant: UnaToastVariant.success,
        title: const Text('Added to shopping list'),
        description: Text('$added ingredients scaled for $servings servings.'),
      ),
    );
  }

  Future<void> _openMealPlanSheet(Recipe recipe, int initialServings) async {
    DateTime date = DateTime.now();
    String mealType = 'dinner';
    int servings = initialServings;

    await showUnaSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheetState) => UnaSheet(
          title: const Text('Schedule meal'),
          description: Text(recipe.title),
          actions: [
            UnaButton.outline(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            UnaButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await widget.store.addMealPlan(
                  recipeId: recipe.id,
                  date: date,
                  mealType: mealType,
                  servings: servings,
                );
                if (!mounted) return;
                UnaToaster.of(this.context).show(
                  UnaToast(
                    variant: UnaToastVariant.success,
                    title: const Text('Added to Meal Plan'),
                    description: Text(
                      '${CookbookConstants.mealTypeLabel(mealType)} · ${DateFormat.MMMd().format(date)}',
                    ),
                  ),
                );
              },
              child: const Text('Add'),
            ),
          ],
          child: UnaColumn(
            gap: GapSize.lg,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              UnaDatePicker(
                value: date,
                onChanged: (d) {
                  if (d != null) setSheetState(() => date = d);
                },
              ),
              UnaSegmentedControl<String>(
                value: mealType,
                onChanged: (v) => setSheetState(() => mealType = v),
                segments: [
                  for (final type in CookbookConstants.mealTypes)
                    UnaSegment(
                      value: type,
                      label: Text(CookbookConstants.mealTypeLabel(type)),
                    ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Servings', style: UnaTheme.of(context).textTheme.p),
                  UnaNumberField.stepper(
                    value: servings,
                    min: 1,
                    max: 24,
                    semanticLabel: 'Servings',
                    onChanged: (v) =>
                        setSheetState(() => servings = v?.toInt() ?? 1),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Recipe recipe) async {
    final confirmed = await showUnaDialog<bool>(
      context: context,
      builder: (context) => UnaDialog.alert(
        title: Text('Delete "${recipe.title}"?'),
        description: const Text('This action cannot be undone.'),
        actions: [
          UnaButton.outline(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          UnaButton.destructive(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.store.deleteRecipe(recipe);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final recipe = widget.store.recipeById(widget.recipeId);
        if (recipe == null) {
          return UnaScaffold(
            appBar: const UnaAppBar(title: Text('Recipe')),
            body: UnaPageContainer(
              child: UnaEmpty(
                icon: const PhosphorIcon(PhosphorIconsRegular.bookOpen),
                title: const Text('Recipe not found'),
                actions: [
                  UnaButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Go back'),
                  ),
                ],
              ),
            ),
          );
        }

        final servings = _targetServings ?? recipe.servings;
        final scale = servings / (recipe.servings > 0 ? recipe.servings : 1);
        final perServingNutrition = widget.store.nutritionPerServing(recipe);
        final hasPhoto =
            recipe.imageUrl != null && recipe.imageUrl!.trim().isNotEmpty;

        // Group ingredients by section while preserving order
        final grouped = <String, List<RecipeIngredient>>{};
        for (final item in recipe.ingredients) {
          grouped.putIfAbsent(item.section, () => []).add(item);
        }

        final byId = {for (final i in widget.store.ingredients) i.id: i};
        final byName = {
          for (final i in widget.store.ingredients) i.normalizedName: i,
        };

        return UnaScaffold(
          footer: SafeArea(
            top: false,
            child: UnaPadding.symmetric(
              horizontal: 4,
              vertical: 3,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: UnaRow(
                    gap: GapSize.sm,
                    children: [
                      Expanded(
                        child: UnaButton(
                          expands: true,
                          leading:
                              const PhosphorIcon(PhosphorIconsFill.cookingPot),
                          onPressed: () => Navigator.of(context).push(
                            UnaPageRoute<void>(
                              fullscreenDialog: true,
                              builder: (context) => CookModeScreen(
                                recipe: recipe,
                                servings: servings,
                                onFinishCooking: () async {
                                  await widget.store.markCooked(recipe);
                                  if (!mounted) return;
                                  UnaToaster.of(this.context).show(
                                    UnaToast(
                                      variant: UnaToastVariant.success,
                                      title: const Text('Nice cooking!'),
                                      description: Text(
                                        'Logged "${recipe.title}" (${recipe.timesCooked + 1}x cooked).',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          child: const Text('Start Cooking'),
                        ),
                      ),
                      UnaButton.outline(
                        leading: const PhosphorIcon(
                          PhosphorIconsRegular.shoppingCartSimple,
                        ),
                        onPressed: () => _addToShoppingList(recipe, servings),
                        child: const Text('Shop'),
                      ),
                      UnaButton.outline(
                        leading: const PhosphorIcon(
                          PhosphorIconsRegular.calendarPlus,
                        ),
                        onPressed: () => _openMealPlanSheet(recipe, servings),
                        child: const Text('Plan'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: CustomScrollView(
            slivers: [
              UnaSliverAppBar.large(
                title: Text(recipe.title),
                subtitle: Text(
                  [
                    recipe.category,
                    if (recipe.cuisine.isNotEmpty) recipe.cuisine,
                    '${recipe.totalTimeMinutes} min',
                  ].join(' · '),
                  style: hasPhoto
                      ? theme.textTheme.p.copyWith(
                          color: const Color(0xE6FFFFFF),
                        )
                      : theme.textTheme.muted,
                ),
                expandedHeight: hasPhoto ? 280 : 140,
                largeTitleStyle: hasPhoto
                    ? const TextStyle(color: Color(0xFFFFFFFF))
                    : null,
                background: hasPhoto
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          RecipeCoverImage(
                            imageUrl: recipe.imageUrl,
                            title: recipe.title,
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x55000000),
                                  Color(0x18000000),
                                  Color(0xCC000000),
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : null,
                actions: [
                  RepaintBoundary(
                    child: UnaIconButton(
                      icon: PhosphorIcon(
                        recipe.isFavorite
                            ? PhosphorIconsFill.heart
                            : PhosphorIconsRegular.heart,
                        color: recipe.isFavorite ? scheme.destructive : null,
                      ),
                      semanticLabel: recipe.isFavorite
                          ? 'Remove favorite'
                          : 'Favorite',
                      onPressed: () => widget.store.toggleFavorite(recipe),
                    ),
                  ),
                  RepaintBoundary(
                    child: UnaIconButton(
                      icon: const PhosphorIcon(
                        PhosphorIconsRegular.pencilSimple,
                      ),
                      semanticLabel: 'Edit recipe',
                      onPressed: () => Navigator.of(context).push(
                        UnaPageRoute<void>(
                          fullscreenDialog: true,
                          builder: (context) => RecipeEditorScreen(
                            store: widget.store,
                            initialRecipe: recipe,
                          ),
                        ),
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: UnaDropdownMenu(
                      builder: (context, controller, child) => UnaIconButton(
                        icon: const PhosphorIcon(
                          PhosphorIconsRegular.dotsThree,
                        ),
                        semanticLabel: 'More actions',
                        onPressed: controller.toggle,
                      ),
                      items: [
                        UnaMenuItem(
                          leading: const PhosphorIcon(
                            PhosphorIconsRegular.checkCircle,
                          ),
                          onPressed: () async {
                            await widget.store.markCooked(recipe);
                            if (!mounted) return;
                            UnaToaster.of(this.context).show(
                              const UnaToast(
                                variant: UnaToastVariant.success,
                                title: Text('Marked as cooked'),
                              ),
                            );
                          },
                          child: const Text('Mark as cooked'),
                        ),
                        UnaMenuItem(
                          leading: const PhosphorIcon(
                            PhosphorIconsRegular.calendarPlus,
                          ),
                          onPressed: () => _openMealPlanSheet(recipe, servings),
                          child: const Text('Add to meal plan'),
                        ),
                        const UnaMenuDivider(),
                        UnaMenuItem(
                          leading: const PhosphorIcon(
                            PhosphorIconsRegular.trash,
                          ),
                          destructive: true,
                          onPressed: () => _confirmDelete(recipe),
                          child: const Text('Delete recipe'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: UnaPageContainer(
                  maxWidth: 960,
                  child: UnaColumn(
                    gap: GapSize.xl,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (recipe.description.isNotEmpty)
                        Text(recipe.description, style: theme.textTheme.p),

                      // Tags & Rating bar
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          UnaBadge(
                            child: Text(
                              CookbookConstants.difficultyLabel(
                                recipe.difficulty,
                              ),
                            ),
                          ),
                          for (final tag in recipe.tags)
                            UnaChip(
                              label: Text(tag),
                              variant: UnaChipVariant.soft,
                            ),
                        ],
                      ),

                      // Quick metadata stats
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final tiles = [
                            UnaStatTile(
                              icon: const PhosphorIcon(
                                PhosphorIconsRegular.timer,
                              ),
                              value: Text('${recipe.prepTimeMinutes}m'),
                              label: const Text('Prep'),
                            ),
                            UnaStatTile(
                              icon: const PhosphorIcon(
                                PhosphorIconsRegular.flame,
                              ),
                              value: Text('${recipe.cookTimeMinutes}m'),
                              label: const Text('Cook'),
                            ),
                            UnaStatTile(
                              icon: const PhosphorIcon(
                                PhosphorIconsRegular.clock,
                              ),
                              value: Text('${recipe.totalTimeMinutes}m'),
                              label: const Text('Total'),
                            ),
                            UnaStatTile(
                              icon: const PhosphorIcon(
                                PhosphorIconsRegular.checkCircle,
                              ),
                              value: Text('${recipe.timesCooked}×'),
                              label: const Text('Cooked'),
                            ),
                          ];
                          if (constraints.maxWidth < 620) {
                            return UnaColumn(
                              gap: GapSize.sm,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                UnaRow(
                                  gap: GapSize.sm,
                                  children: [
                                    Expanded(child: tiles[0]),
                                    Expanded(child: tiles[1]),
                                  ],
                                ),
                                UnaRow(
                                  gap: GapSize.sm,
                                  children: [
                                    Expanded(child: tiles[2]),
                                    Expanded(child: tiles[3]),
                                  ],
                                ),
                              ],
                            );
                          }
                          return UnaRow(
                            gap: GapSize.md,
                            children: [
                              for (final tile in tiles) Expanded(child: tile),
                            ],
                          );
                        },
                      ),

                      // Nutrition Summary Card (live donut chart!)
                      NutritionSummaryCard(
                        nutrition: perServingNutrition,
                        title: 'Nutrition per serving',
                        isEstimating: _estimating,
                        onEstimateMissing: perServingNutrition.missingCount > 0
                            ? () => _estimateMissing(recipe)
                            : null,
                      ),

                      // Ingredients + Steps layout (2 columns on wide desktop)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final ingredientsColumn = UnaColumn(
                            gap: GapSize.md,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      'Ingredients',
                                      style: theme.textTheme.h3,
                                    ),
                                  ),
                                  UnaRow(
                                    gap: GapSize.sm,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Servings',
                                        style: theme.textTheme.caption,
                                      ),
                                      UnaNumberField.stepper(
                                        value: servings,
                                        min: 1,
                                        max: 32,
                                        semanticLabel: 'Scale servings',
                                        onChanged: (v) => setState(
                                          () => _targetServings =
                                              v?.toInt() ?? recipe.servings,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (recipe.ingredients.isEmpty)
                                const UnaCard(
                                  child: UnaEmpty(
                                    icon: PhosphorIcon(
                                      PhosphorIconsRegular.carrot,
                                    ),
                                    title: Text('No ingredients listed'),
                                  ),
                                )
                              else
                                for (final entry in grouped.entries)
                                  UnaListSection(
                                    header: entry.key.isNotEmpty
                                        ? Text(entry.key)
                                        : null,
                                    children: [
                                      for (final item in entry.value)
                                        Builder(
                                          builder: (context) {
                                            final itemNutr =
                                                NutritionCalculator.forItem(
                                              item,
                                              catalogById: byId,
                                              catalogByName: byName,
                                              scale: scale,
                                            );
                                            final checked =
                                                _checkedIds.contains(item.id);
                                            final qtyText = item.formatQuantity(
                                              scale: scale,
                                            );
                                            return UnaCheckboxListTile(
                                              title: Text(
                                                item.name,
                                                style: checked
                                                    ? theme.textTheme.p
                                                        .copyWith(
                                                        decoration:
                                                            TextDecoration
                                                                .lineThrough,
                                                        color: scheme
                                                            .mutedForeground,
                                                      )
                                                    : null,
                                              ),
                                              subtitle: [
                                                if (item.notes.isNotEmpty)
                                                  item.notes,
                                                if (itemNutr != null)
                                                  '${itemNutr.calories.round()} kcal',
                                              ].isNotEmpty
                                                  ? Text(
                                                      [
                                                        if (item
                                                            .notes.isNotEmpty)
                                                          item.notes,
                                                        if (itemNutr != null)
                                                          '${itemNutr.calories.round()} kcal',
                                                      ].join(' · '),
                                                    )
                                                  : null,
                                              secondary: qtyText.isNotEmpty
                                                  ? Text(
                                                      qtyText,
                                                      style: theme
                                                          .textTheme.small
                                                          .copyWith(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color:
                                                            scheme.foreground,
                                                      ),
                                                    )
                                                  : null,
                                              value: checked,
                                              onChanged: (v) {
                                                setState(() {
                                                  if (v == true) {
                                                    _checkedIds.add(item.id);
                                                  } else {
                                                    _checkedIds.remove(item.id);
                                                  }
                                                });
                                              },
                                            );
                                          },
                                        ),
                                    ],
                                  ),
                            ],
                          );

                          final stepsColumn = UnaColumn(
                            gap: GapSize.md,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  'Instructions',
                                  style: theme.textTheme.h3,
                                ),
                              ),
                              if (recipe.steps.isEmpty)
                                const UnaCard(
                                  child: UnaEmpty(
                                    icon: PhosphorIcon(
                                      PhosphorIconsRegular.listNumbers,
                                    ),
                                    title: Text('No steps added yet'),
                                  ),
                                )
                              else
                                for (var i = 0; i < recipe.steps.length; i++)
                                  UnaCard(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        UnaIconTile(
                                          size: 32,
                                          iconSize: 16,
                                          icon: Text(
                                            '${i + 1}',
                                            style: theme.textTheme.small
                                                .copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: scheme.tint,
                                            ),
                                          ),
                                        ),
                                        const Gap.md(),
                                        Expanded(
                                          child: UnaColumn(
                                            gap: GapSize.xs,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (recipe
                                                  .steps[i].title.isNotEmpty)
                                                Text(
                                                  recipe.steps[i].title,
                                                  style: theme.textTheme.large
                                                      .copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              Text(
                                                recipe.steps[i].instruction,
                                                style: theme.textTheme.p,
                                              ),
                                              if (recipe.steps[i]
                                                      .detectedTimerMinutes
                                                  case final mins?)
                                                UnaBadge.secondary(
                                                  child: Text('$mins min'),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                            ],
                          );

                          if (constraints.maxWidth >= 820) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: theme.layoutTheme.gap(GapSize.xl),
                              children: [
                                Expanded(flex: 5, child: ingredientsColumn),
                                Expanded(flex: 7, child: stepsColumn),
                              ],
                            );
                          }

                          return UnaColumn(
                            gap: GapSize.xl,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [ingredientsColumn, stepsColumn],
                          );
                        },
                      ),

                      // Personal Rating & Chef Notes
                      UnaCard(
                        title: const Text('Rating & Chef Notes'),
                        child: UnaColumn(
                          gap: GapSize.md,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Your rating',
                                  style: theme.textTheme.small,
                                ),
                                const Gap.md(),
                                UnaRating(
                                  semanticLabel: 'Rate recipe',
                                  value: (recipe.rating ?? 0).toDouble(),
                                  onChanged: (value) {
                                    widget.store.setRecipeRating(
                                      recipe,
                                      value.round().clamp(1, 5),
                                    );
                                  },
                                ),
                              ],
                            ),
                            if (recipe.notes.isNotEmpty) ...[
                              const UnaDivider(margin: EdgeInsets.zero),
                              Text(recipe.notes, style: theme.textTheme.p),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
