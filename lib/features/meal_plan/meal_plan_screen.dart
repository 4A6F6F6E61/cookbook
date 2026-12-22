import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../../app/l10n/app_strings.dart';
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
    final s = AppStrings.of(context);
    setState(() => _generatingShopping = true);
    try {
      final count = await widget.store.generateShoppingListFromCurrentWeek(
        isGerman: s.isDe,
      );
      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: count > 0
              ? UnaToastVariant.success
              : UnaToastVariant.neutral,
          title: Text(
            count > 0
                ? s.tr('Einkaufsliste aktualisiert', 'Shopping list updated')
                : s.tr(
                    'Keine Mahlzeiten in dieser Woche geplant',
                    'No meals planned this week',
                  ),
          ),
          description: Text(
            count > 0
                ? s.tr(
                    '$count Zutaten aus dem Wochenplan hinzugefügt & zusammengefasst.',
                    'Added & merged $count ingredient lines from this week\'s plan.',
                  )
                : s.tr(
                    'Füge zuerst Rezepte zu den Tagen unten hinzu.',
                    'Add recipes to days below first.',
                  ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: UnaToastVariant.destructive,
          title: Text(
            s.tr(
              'Einkaufsliste konnte nicht erstellt werden',
              'Could not generate shopping list',
            ),
          ),
          description: Text(e.toString()),
        ),
      );
    } finally {
      if (mounted) setState(() => _generatingShopping = false);
    }
  }

  Future<void> _openPlanMealSheet(DateTime date) async {
    final s = AppStrings.of(context);
    final recipes = widget.store.recipes;
    if (recipes.isEmpty) {
      UnaToaster.of(context).show(
        UnaToast(
          title: Text(s.tr('Zuerst ein Rezept anlegen', 'Add a recipe first')),
          description: Text(
            s.tr(
              'Erstelle oder lade Starter-Rezepte im Reiter „Rezepte“, bevor du Mahlzeiten einplanst.',
              'Create or load starter recipes in the Recipes tab before planning meals.',
            ),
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
          title: Text(
            '${s.tr('Mahlzeit planen', 'Plan meal')} · ${s.formatWeekdayMonthDay(date)}',
          ),
          actions: [
            UnaButton.outline(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(s.cancel),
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
                        UnaToast(
                          variant: UnaToastVariant.success,
                          title: Text(
                            s.tr(
                              'Mahlzeit eingeplant',
                              'Meal added to plan',
                            ),
                          ),
                        ),
                      );
                    },
              child: Text(s.tr('Einplanen', 'Add Meal')),
            ),
          ],
          child: UnaColumn(
            gap: GapSize.lg,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              UnaSelect<String>.withSearch(
                value: selectedRecipeId,
                placeholder: Text(s.tr('Rezept auswählen', 'Choose a recipe')),
                searchPlaceholder:
                    Text(s.tr('Rezepte suchen…', 'Search recipes…')),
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
                      label: Text(s.mealTypeLabel(type)),
                    ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(s.servings, style: UnaTheme.of(context).textTheme.p),
                  UnaNumberField.stepper(
                    value: servings,
                    min: 1,
                    max: 24,
                    semanticLabel: s.servings,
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
    final s = AppStrings.of(context);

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
                  title: s.navMealPlan,
                  subtitle:
                      '${s.formatMonthDay(weekStart)} – ${s.formatMonthDay(weekEnd)}',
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
                      child: Text(s.tr('Woche einkaufen', 'Shop Week')),
                    ),
                  ],
                ),
                UnaCard(
                  child: Row(
                    children: [
                      UnaIconButton.outline(
                        icon: const PhosphorIcon(
                          PhosphorIconsRegular.caretLeft,
                        ),
                        semanticLabel:
                            s.tr('Vorherige Woche', 'Previous week'),
                        onPressed: () => widget.store.changeWeek(-1),
                      ),
                      Expanded(
                        child: Center(
                          child: UnaButton.ghost(
                            onPressed: widget.store.goToCurrentWeek,
                            child: Text(
                              '${s.formatMonthDay(weekStart)} – ${s.formatFullMonthDay(weekEnd)}',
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
                        semanticLabel: s.tr('Nächste Woche', 'Next week'),
                        onPressed: () => widget.store.changeWeek(1),
                      ),
                    ],
                  ),
                ),
                if (hasAnyCalories)
                  UnaCard(
                    title: Text(
                      s.tr(
                        'Wöchentliche Nährwertübersicht',
                        'Weekly Nutrition Overview',
                      ),
                    ),
                    description: Text(
                      s.tr(
                        'Tagesziel: ${prefs.dailyCaloriesGoal} kcal · ${prefs.dailyProteinGoal}g Protein',
                        'Daily goal: ${prefs.dailyCaloriesGoal} kcal · ${prefs.dailyProteinGoal}g protein',
                      ),
                    ),
                    child: SizedBox(
                      height: 190,
                      child: UnaBarChart(
                        labels: [
                          for (final d in days) s.formatShortWeekday(d),
                        ],
                        valueFormatter: (v) => '${v.round()} kcal',
                        series: [
                          UnaChartSeries(
                            label: s.tr('Geplante kcal', 'Planned kcal'),
                            values: dailyCalories,
                          ),
                        ],
                        semanticLabel: s.tr(
                          'Geplante tägliche Kalorien der Woche',
                          'Planned daily calories for the week',
                        ),
                      ),
                    ),
                  ),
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
    final s = AppStrings.of(context);
    final dayNutr = store.dayNutrition(day);
    final calProgress = (dayNutr.calories / dailyCaloriesGoal).clamp(0.0, 1.0);

    return UnaCard(
      title: Row(
        children: [
          Text(s.formatWeekday(day)),
          const Gap.sm(),
          Text(
            s.formatMonthDay(day),
            style: theme.textTheme.muted,
          ),
          if (isToday) ...[
            const Gap.sm(),
            UnaBadge(child: Text(s.today)),
          ],
        ],
      ),
      description: dayNutr.hasData
          ? Text(
              '${dayNutr.calories.round()} / $dailyCaloriesGoal kcal · ${dayNutr.protein.round()}g / ${dailyProteinGoal}g ${s.protein}',
            )
          : Text(s.tr('Noch nichts geplant', 'Nothing planned yet')),
      action: UnaButton.outline(
        size: UnaButtonSize.sm,
        leading: const PhosphorIcon(PhosphorIconsRegular.plus),
        onPressed: onPlanMeal,
        child: Text(s.add),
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
                        s.mealTypeLabel(entry.mealType),
                        '${entry.servings} ${s.servShort}',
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
                      semanticLabel: s.tr(
                        '${recipe.title} aus Plan entfernen',
                        'Remove ${recipe.title} from plan',
                      ),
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
