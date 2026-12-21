import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../../core/constants/cookbook_constants.dart';
import '../../../core/widgets/page_header.dart';
import '../../../data/models/meal_plan_entry.dart';
import '../../../data/models/recipe.dart';
import '../../../data/state/cookbook_store.dart';
import '../recipes/recipe_detail_screen.dart';

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({required this.store, super.key});

  final CookbookStore store;

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  bool _generatingShopping = false;

  Future<void> _generateShoppingList() async {
    setState(() => _generatingShopping = true);
    try {
      final count = await widget.store.generateShoppingListFromCurrentWeek();
      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: count > 0
              ? UnaToastVariant.success
              : UnaToastVariant.neutral,
          title: Text(
            count > 0
                ? 'Shopping list updated'
                : 'No meals planned this week',
          ),
          description: Text(
            count > 0
                ? 'Added & merged $count ingredient lines from this week\'s plan.'
                : 'Add recipes to days below first.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: UnaToastVariant.destructive,
          title: const Text('Could not generate shopping list'),
          description: Text(e.toString()),
        ),
      );
    } finally {
      if (mounted) setState(() => _generatingShopping = false);
    }
  }

  Future<void> _openPlanMealSheet(DateTime date) async {
    final recipes = widget.store.recipes;
    if (recipes.isEmpty) {
      UnaToaster.of(context).show(
        const UnaToast(
          title: Text('Add a recipe first'),
          description: Text(
            'Create or load starter recipes in the Recipes tab before planning meals.',
          ),
        ),
      );
      return;
    }

    String? selectedRecipeId = recipes.first.id;
    String mealType = 'dinner';
    int servings = recipes.first.servings;

    await showUnaSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheetState) => UnaSheet(
          title: Text('Plan meal · ${DateFormat.MMMEd().format(date)}'),
          actions: [
            UnaButton.outline(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            UnaButton(
              onPressed: selectedRecipeId == null
                  ? null
                  : () async {
                      Navigator.of(context).pop();
                      await widget.store.addMealPlan(
                        recipeId: selectedRecipeId!,
                        date: date,
                        mealType: mealType,
                        servings: servings,
                      );
                      if (!mounted) return;
                      UnaToaster.of(this.context).show(
                        const UnaToast(
                          variant: UnaToastVariant.success,
                          title: Text('Meal added to plan'),
                        ),
                      );
                    },
              child: const Text('Add Meal'),
            ),
          ],
          child: UnaColumn(
            gap: GapSize.lg,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              UnaSelect<String>.withSearch(
                value: selectedRecipeId,
                placeholder: const Text('Choose a recipe'),
                searchPlaceholder: const Text('Search recipes…'),
                onChanged: (id) {
                  if (id == null) return;
                  final match = widget.store.recipeById(id);
                  setSheetState(() {
                    selectedRecipeId = id;
                    if (match != null) servings = match.servings;
                  });
                },
                options: [
                  for (final r in recipes)
                    UnaSelectOption(value: r.id, label: r.title),
                ],
                selectedOptionBuilder: (context, value) => Text(
                  widget.store.recipeById(value)?.title ?? value,
                ),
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

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final weekStart = widget.store.selectedWeekStart;
        final weekEnd = weekStart.add(const Duration(days: 6));
        final days = [
          for (var i = 0; i < 7; i++) weekStart.add(Duration(days: i)),
        ];
        final prefs = widget.store.preferences;

        final dailyCalories = [
          for (final day in days) widget.store.dayNutrition(day).calories,
        ];
        final hasAnyCalories = dailyCalories.any((c) => c > 0);

        final today = DateTime.now();

        return UnaRefreshIndicator(
          onRefresh: () => widget.store.loadAll(silent: true),
          child: UnaPageContainer(
            scrollable: true,
            maxWidth: 1120,
            child: UnaColumn(
              gap: GapSize.lg,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                PageHeader(
                  title: 'Meal Plan',
                  subtitle:
                      '${DateFormat.MMMd().format(weekStart)} – ${DateFormat.MMMd().format(weekEnd)}',
                  actions: [
                    UnaButton.outline(
                      loading: _generatingShopping,
                      leading: const PhosphorIcon(
                        PhosphorIconsRegular.shoppingCartSimple,
                      ),
                      onPressed: _generatingShopping ||
                              widget.store.mealPlans.isEmpty
                          ? null
                          : _generateShoppingList,
                      child: const Text('Shop Week'),
                    ),
                  ],
                ),

                // Week navigation controls
                UnaCard(
                  child: Row(
                    children: [
                      UnaIconButton.outline(
                        icon: const PhosphorIcon(
                          PhosphorIconsRegular.caretLeft,
                        ),
                        semanticLabel: 'Previous week',
                        onPressed: () => widget.store.changeWeek(-1),
                      ),
                      Expanded(
                        child: Center(
                          child: UnaButton.ghost(
                            onPressed: widget.store.goToCurrentWeek,
                            child: Text(
                              '${DateFormat.MMMd().format(weekStart)} – ${DateFormat.yMMMd().format(weekEnd)}',
                              style: theme.textTheme.large.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      UnaIconButton.outline(
                        icon: const PhosphorIcon(
                          PhosphorIconsRegular.caretRight,
                        ),
                        semanticLabel: 'Next week',
                        onPressed: () => widget.store.changeWeek(1),
                      ),
                    ],
                  ),
                ),

                // Weekly Calories Bar Chart
                if (hasAnyCalories)
                  UnaCard(
                    title: const Text('Weekly Nutrition Overview'),
                    description: Text(
                      'Daily goal: ${prefs.dailyCaloriesGoal} kcal · ${prefs.dailyProteinGoal}g protein',
                    ),
                    child: SizedBox(
                      height: 190,
                      child: UnaBarChart(
                        labels: [
                          for (final d in days) DateFormat.E().format(d),
                        ],
                        valueFormatter: (v) => '${v.round()} kcal',
                        series: [
                          UnaChartSeries(
                            label: 'Planned kcal',
                            values: dailyCalories,
                          ),
                        ],
                        semanticLabel: 'Planned daily calories for the week',
                      ),
                    ),
                  ),

                // Day cards
                for (final day in days)
                  _DayPlanCard(
                    day: day,
                    isToday: day.year == today.year &&
                        day.month == today.month &&
                        day.day == today.day,
                    entries: widget.store.mealPlans
                        .where(
                          (e) =>
                              e.plannedDate.year == day.year &&
                              e.plannedDate.month == day.month &&
                              e.plannedDate.day == day.day,
                        )
                        .toList(),
                    store: widget.store,
                    dailyCaloriesGoal: prefs.dailyCaloriesGoal,
                    dailyProteinGoal: prefs.dailyProteinGoal,
                    onPlanMeal: () => _openPlanMealSheet(day),
                    onOpenRecipe: (recipe) => Navigator.of(context).push(
                      UnaPageRoute<void>(
                        builder: (context) => RecipeDetailScreen(
                          store: widget.store,
                          recipeId: recipe.id,
                        ),
                      ),
                    ),
                    onRemoveEntry: (entry) =>
                        widget.store.removeMealPlan(entry.id),
                    tintColor: scheme.tint,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DayPlanCard extends StatelessWidget {
  const _DayPlanCard({
    required this.day,
    required this.isToday,
    required this.entries,
    required this.store,
    required this.dailyCaloriesGoal,
    required this.dailyProteinGoal,
    required this.onPlanMeal,
    required this.onOpenRecipe,
    required this.onRemoveEntry,
    required this.tintColor,
  });

  final DateTime day;
  final bool isToday;
  final List<MealPlanEntry> entries;
  final CookbookStore store;
  final int dailyCaloriesGoal;
  final int dailyProteinGoal;
  final VoidCallback onPlanMeal;
  final ValueChanged<Recipe> onOpenRecipe;
  final ValueChanged<MealPlanEntry> onRemoveEntry;
  final Color tintColor;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final dayNutr = store.dayNutrition(day);
    final calProgress = (dayNutr.calories / dailyCaloriesGoal).clamp(0.0, 1.0);

    return UnaCard(
      title: Row(
        children: [
          Text(DateFormat.EEEE().format(day)),
          const Gap.sm(),
          Text(
            DateFormat.MMMd().format(day),
            style: theme.textTheme.muted,
          ),
          if (isToday) ...[
            const Gap.sm(),
            const UnaBadge(child: Text('Today')),
          ],
        ],
      ),
      description: dayNutr.hasData
          ? Text(
              '${dayNutr.calories.round()} / $dailyCaloriesGoal kcal · ${dayNutr.protein.round()}g / ${dailyProteinGoal}g protein',
            )
          : const Text('Nothing planned yet'),
      action: UnaButton.outline(
        size: UnaButtonSize.sm,
        leading: const PhosphorIcon(PhosphorIconsRegular.plus),
        onPressed: onPlanMeal,
        child: const Text('Add'),
      ),
      child: UnaColumn(
        gap: GapSize.sm,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dayNutr.hasData) UnaProgressBar(value: calProgress),
          if (entries.isNotEmpty)
            for (final entry in entries)
              Builder(
                builder: (context) {
                  final recipe = store.recipeById(entry.recipeId);
                  if (recipe == null) return const SizedBox.shrink();
                  final nutr = store
                      .nutritionPerServing(recipe)
                      .scale(entry.servings.toDouble());
                  return UnaListTile(
                    leading: UnaIconTile(
                      size: 36,
                      iconSize: 18,
                      icon: PhosphorIcon(_mealIcon(entry.mealType)),
                    ),
                    title: Text(recipe.title),
                    subtitle: Text(
                      [
                        CookbookConstants.mealTypeLabel(entry.mealType),
                        '${entry.servings} serv',
                        if (nutr.hasData)
                          '${nutr.calories.round()} kcal · ${nutr.protein.round()}g P',
                      ].join(' · '),
                    ),
                    trailing: UnaIconButton.ghost(
                      size: UnaButtonSize.sm,
                      icon: PhosphorIcon(
                        PhosphorIconsRegular.x,
                        color: scheme.mutedForeground,
                      ),
                      semanticLabel: 'Remove ${recipe.title} from plan',
                      onPressed: () => onRemoveEntry(entry),
                    ),
                    onTap: () => onOpenRecipe(recipe),
                  );
                },
              ),
        ],
      ),
    );
  }

  static IconData _mealIcon(String mealType) => switch (mealType) {
        'breakfast' => PhosphorIconsRegular.sunHorizon,
        'lunch' => PhosphorIconsRegular.sun,
        'snack' => PhosphorIconsRegular.cookie,
        _ => PhosphorIconsRegular.moonStars,
      };
}
