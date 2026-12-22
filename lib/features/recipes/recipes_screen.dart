import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../../app/l10n/app_strings.dart';
import '../../../core/constants/cookbook_constants.dart';
import '../../../core/widgets/page_header.dart';
import '../../../data/models/recipe.dart';
import '../../../data/state/cookbook_store.dart';
import 'recipe_detail_screen.dart';
import 'recipe_editor_screen.dart';
import 'widgets/recipe_card.dart';

enum _RecipeSort {
  recent,
  fastest,
  caloriesLow,
  highestRated,
  alphabetical;

  String label(AppStrings s) => switch (this) {
        _RecipeSort.recent => s.tr('Zuletzt aktualisiert', 'Recently updated'),
        _RecipeSort.fastest => s.tr('Am schnellsten', 'Quickest first'),
        _RecipeSort.caloriesLow => s.tr('Wenigste Kalorien', 'Lowest calories'),
        _RecipeSort.highestRated => s.tr('Bestbewertet', 'Highest rated'),
        _RecipeSort.alphabetical => s.tr('A bis Z', 'A to Z'),
      };
}

class RecipesScreen extends StatefulWidget {
  const RecipesScreen({
    required this.store,
    required this.onCreateRecipe,
    super.key,
  });

  final CookbookStore store;
  final VoidCallback onCreateRecipe;

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  String _query = '';
  String _category = 'All';
  bool _favoritesOnly = false;
  _RecipeSort _sort = _RecipeSort.recent;
  bool _importingStarters = false;

  List<Recipe> _filteredRecipes() {
    final q = _query.trim().toLowerCase();
    final list = widget.store.recipes.where((recipe) {
      if (_favoritesOnly && !recipe.isFavorite) return false;
      if (_category != 'All' && recipe.category != _category) return false;
      if (q.isEmpty) return true;

      if (recipe.title.toLowerCase().contains(q)) return true;
      if (recipe.description.toLowerCase().contains(q)) return true;
      if (recipe.cuisine.toLowerCase().contains(q)) return true;
      if (recipe.tags.any((t) => t.toLowerCase().contains(q))) return true;
      if (recipe.ingredients.any((i) =>
          i.name.toLowerCase().contains(q) ||
          (i.ingredient?.matchesQuery(q) ?? false))) {
        return true;
      }
      return false;
    }).toList();

    switch (_sort) {
      case _RecipeSort.recent:
        list.sort(
          (a, b) => (b.updatedAt ?? DateTime(2000))
              .compareTo(a.updatedAt ?? DateTime(2000)),
        );
      case _RecipeSort.fastest:
        list.sort((a, b) => a.totalTimeMinutes.compareTo(b.totalTimeMinutes));
      case _RecipeSort.caloriesLow:
        list.sort((a, b) {
          final calA = widget.store.nutritionPerServing(a).calories;
          final calB = widget.store.nutritionPerServing(b).calories;
          final scoreA = calA <= 0 ? 99999.0 : calA;
          final scoreB = calB <= 0 ? 99999.0 : calB;
          return scoreA.compareTo(scoreB);
        });
      case _RecipeSort.highestRated:
        list.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
      case _RecipeSort.alphabetical:
        list.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    }

    return list;
  }

  Future<void> _importStarters() async {
    final s = AppStrings.of(context);
    setState(() => _importingStarters = true);
    try {
      await widget.store.importStarterRecipes(isGerman: s.isDe);
      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: UnaToastVariant.success,
          title: Text(s.tr('Starter-Rezepte geladen', 'Starter recipes added')),
          description: Text(
            s.tr(
              '3 kuratierte Rezepte mit Live-Nährwerten sind bereit zum Kochen.',
              '3 curated recipes with live nutrition are ready to cook.',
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
              'Starter-Rezepte konnten nicht geladen werden',
              'Could not add starter recipes',
            ),
          ),
          description: Text(e.toString()),
        ),
      );
    } finally {
      if (mounted) setState(() => _importingStarters = false);
    }
  }

  Future<void> _confirmDelete(Recipe recipe) async {
    final s = AppStrings.of(context);
    final confirmed = await showUnaDialog<bool>(
      context: context,
      builder: (context) => UnaDialog.alert(
        title: Text(
          s.tr('„${recipe.title}“ löschen?', 'Delete "${recipe.title}"?'),
        ),
        description: Text(
          s.tr(
            'Dadurch werden das Rezept, seine Zutaten, Schritte und das Titelbild entfernt.',
            'This removes the recipe, its ingredients, steps, and uploaded cover photo.',
          ),
        ),
        actions: [
          UnaButton.outline(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancel),
          ),
          UnaButton.destructive(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.store.deleteRecipe(recipe);
    if (!mounted) return;
    UnaToaster.of(context).show(
      UnaToast(
        title: Text(
          s.tr('„${recipe.title}“ gelöscht', 'Deleted "${recipe.title}"'),
        ),
      ),
    );
  }

  Future<void> _openAddToMealPlanSheet(Recipe recipe) async {
    final s = AppStrings.of(context);
    DateTime selectedDate = DateTime.now();
    String mealType = 'dinner';
    int servings = recipe.servings;

    await showUnaSheet<void>(
      context: context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => UnaSheet(
          title: Text(s.tr('„${recipe.title}“ planen', 'Plan "${recipe.title}"')),
          description: Text(
            s.tr(
              'Wähle Tag, Mahlzeit und Portionen.',
              'Pick a day, meal slot, and servings.',
            ),
          ),
          actions: [
            UnaButton.outline(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(s.cancel),
            ),
            UnaButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await widget.store.addMealPlan(
                  recipeId: recipe.id,
                  date: selectedDate,
                  mealType: mealType,
                  servings: servings,
                );
                if (!mounted) return;
                UnaToaster.of(this.context).show(
                  UnaToast(
                    variant: UnaToastVariant.success,
                    title: Text(
                      s.tr(
                        'Für ${s.mealTypeLabel(mealType)} eingeplant',
                        'Added to ${s.mealTypeLabel(mealType)}',
                      ),
                    ),
                    description: Text(
                      '${recipe.title} · ${s.formatMonthDay(selectedDate)}',
                    ),
                  ),
                );
              },
              child: Text(s.tr('Zum Wochenplan', 'Add to Meal Plan')),
            ),
          ],
          child: UnaColumn(
            gap: GapSize.lg,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              UnaDatePicker(
                value: selectedDate,
                onChanged: (value) {
                  if (value != null) setSheetState(() => selectedDate = value);
                },
              ),
              UnaSegmentedControl<String>(
                value: mealType,
                onChanged: (value) => setSheetState(() => mealType = value),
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
                    max: 20,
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

  Future<void> _addToShoppingList(Recipe recipe) async {
    final s = AppStrings.of(context);
    final added = await widget.store.addRecipeToShoppingList(
      recipe,
      isGerman: s.isDe,
    );
    if (!mounted) return;
    UnaToaster.of(context).show(
      UnaToast(
        variant: UnaToastVariant.success,
        title: Text(
          s.tr('Auf die Einkaufsliste gesetzt', 'Added to shopping list'),
        ),
        description: Text(
          s.tr(
            '$added Zutaten aus „${recipe.title}“',
            '$added ingredients from "${recipe.title}"',
          ),
        ),
      ),
    );
  }

  void _openDetail(Recipe recipe) {
    Navigator.of(context).push(
      UnaPageRoute<void>(
        builder: (context) => RecipeDetailScreen(
          store: widget.store,
          recipeId: recipe.id,
        ),
      ),
    );
  }

  void _openEdit(Recipe recipe) {
    Navigator.of(context).push(
      UnaPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => RecipeEditorScreen(
          store: widget.store,
          initialRecipe: recipe,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final s = AppStrings.of(context);
    final isMobile = theme.formFactor == FormFactor.mobile;

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final recipes = _filteredRecipes();
        final allRecipes = widget.store.recipes;
        final categories = ['All', ...CookbookConstants.recipeCategories];

        return UnaRefreshIndicator(
          onRefresh: () => widget.store.loadAll(silent: true),
          child: UnaPageContainer(
            scrollable: true,
            maxWidth: 1200,
            child: UnaColumn(
              gap: GapSize.lg,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                PageHeader(
                  title: s.navRecipes,
                  subtitle: allRecipes.isEmpty
                      ? s.tr(
                          'Organisiere deine Küche mit Live-Nährwerten und smartem Skalieren.',
                          'Organize your kitchen with live nutrition & smart scaling.',
                        )
                      : s.tr(
                          '${allRecipes.length} Rezepte · ${widget.store.favoriteRecipesCount} Favoriten',
                          '${allRecipes.length} recipes · ${widget.store.favoriteRecipesCount} favorites',
                        ),
                  actions: [
                    if (!isMobile)
                      UnaButton(
                        leading: const PhosphorIcon(PhosphorIconsRegular.plus),
                        onPressed: widget.onCreateRecipe,
                        child: Text(s.newRecipe),
                      ),
                  ],
                ),

                if (allRecipes.isNotEmpty)
                  _StatsStrip(
                    totalRecipes: allRecipes.length,
                    favoritesCount: widget.store.favoriteRecipesCount,
                    catalogCount: widget.store.ingredients.length,
                    cookedCount: allRecipes.fold<int>(
                      0,
                      (sum, r) => sum + r.timesCooked,
                    ),
                    onTapFavorites: () =>
                        setState(() => _favoritesOnly = !_favoritesOnly),
                  ),

                LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = constraints.maxWidth < 600;
                    final searchField = UnaSearchField(
                      initialValue: _query,
                      placeholder: Text(
                        s.tr(
                          'Nach Titel, Zutat, Küche oder Tag suchen…',
                          'Search by title, ingredient, cuisine, or tag…',
                        ),
                      ),
                      onChanged: (value) => setState(() => _query = value),
                    );
                    final controls = UnaRow(
                      gap: GapSize.sm,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        UnaChip(
                          label: Text(s.tr('Favoriten', 'Favorites')),
                          leading: PhosphorIcon(
                            _favoritesOnly
                                ? PhosphorIconsFill.heart
                                : PhosphorIconsRegular.heart,
                          ),
                          selected: _favoritesOnly,
                          onSelected: (v) =>
                              setState(() => _favoritesOnly = v),
                        ),
                        UnaDropdownMenu(
                          builder: (context, controller, child) =>
                              UnaButton.outline(
                            leading: const PhosphorIcon(
                              PhosphorIconsRegular.arrowsDownUp,
                            ),
                            trailing: const PhosphorIcon(
                              PhosphorIconsRegular.caretDown,
                            ),
                            onPressed: controller.toggle,
                            child: Text(_sort.label(s)),
                          ),
                          items: [
                            UnaMenuLabel(
                              child: Text(
                                s.tr('Rezepte sortieren', 'Sort recipes'),
                              ),
                            ),
                            UnaMenuRadioGroup<_RecipeSort>(
                              value: _sort,
                              onChanged: (v) => setState(() => _sort = v),
                              children: [
                                for (final option in _RecipeSort.values)
                                  UnaMenuRadioItem(
                                    value: option,
                                    child: Text(option.label(s)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    );

                    if (narrow) {
                      return UnaColumn(
                        gap: GapSize.sm,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [searchField, controls],
                      );
                    }
                    return UnaRow(
                      gap: GapSize.md,
                      children: [
                        Expanded(child: searchField),
                        controls,
                      ],
                    );
                  },
                ),

                UnaChipGroup<String>(
                  semanticLabel: s.tr(
                    'Rezeptkategorie filtern',
                    'Recipe category filter',
                  ),
                  value: _category,
                  onChanged: (value) =>
                      setState(() => _category = value ?? 'All'),
                  allowDeselection: false,
                  wrap: false,
                  items: [
                    for (final cat in categories)
                      UnaChipGroupItem(
                        value: cat,
                        label: Text(s.recipeCategory(cat)),
                      ),
                  ],
                ),

                if (widget.store.isLoading && !widget.store.hasLoaded)
                  const UnaColumn(
                    gap: GapSize.lg,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      UnaSkeleton(height: 240),
                      UnaSkeleton(height: 240),
                    ],
                  )
                else if (widget.store.error != null && allRecipes.isEmpty)
                  UnaCard(
                    child: UnaEmpty(
                      icon: const PhosphorIcon(
                        PhosphorIconsRegular.warningCircle,
                      ),
                      title: Text(
                        s.tr(
                          'Kochbuch konnte nicht geladen werden',
                          'Could not load your cookbook',
                        ),
                      ),
                      description: Text(widget.store.error!),
                      actions: [
                        UnaButton.outline(
                          onPressed: () => widget.store.loadAll(),
                          child: Text(s.tryAgain),
                        ),
                      ],
                    ),
                  )
                else if (allRecipes.isEmpty)
                  UnaCard(
                    child: UnaEmpty(
                      icon: const PhosphorDuotoneIcon(
                        PhosphorIconsDuotone.cookingPot,
                      ),
                      title: Text(
                        s.tr(
                          'Dein Kochbuch ist bereit',
                          'Your cookbook is ready',
                        ),
                      ),
                      description: Text(
                        s.tr(
                          'Erstelle dein erstes Rezept mit Fotos und automatischer Nährwertberechnung oder lade 3 kuratierte Starter-Rezepte.',
                          'Create your first recipe with photos and automatic macro calculation, or load 3 curated starter recipes to explore immediately.',
                        ),
                      ),
                      actions: [
                        UnaButton(
                          leading:
                              const PhosphorIcon(PhosphorIconsRegular.plus),
                          onPressed: widget.onCreateRecipe,
                          child: Text(
                            s.tr('Rezept erstellen', 'Create Recipe'),
                          ),
                        ),
                        UnaButton.outline(
                          loading: _importingStarters,
                          leading:
                              const PhosphorIcon(PhosphorIconsRegular.sparkle),
                          onPressed:
                              _importingStarters ? null : _importStarters,
                          child: Text(
                            s.tr(
                              'Starter-Rezepte laden',
                              'Load Starter Recipes',
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (recipes.isEmpty)
                  UnaCard(
                    child: UnaEmpty(
                      icon: const PhosphorIcon(
                        PhosphorIconsRegular.magnifyingGlass,
                      ),
                      title: Text(
                        s.tr('Keine passenden Rezepte', 'No recipes match'),
                      ),
                      description: Text(
                        s.tr(
                          'Versuche einen anderen Suchbegriff oder setze die Filter zurück.',
                          'Try a different search term or clear your active filters.',
                        ),
                      ),
                      actions: [
                        UnaButton.outline(
                          onPressed: () => setState(() {
                            _query = '';
                            _category = 'All';
                            _favoritesOnly = false;
                          }),
                          child: Text(s.resetFilters),
                        ),
                      ],
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final gap = theme.layoutTheme.gap(GapSize.lg);
                      final width = constraints.maxWidth;
                      final cols = width >= 960
                          ? 3
                          : width >= 600
                              ? 2
                              : 1;
                      final cardWidth = (width - gap * (cols - 1)) / cols;

                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final recipe in recipes)
                            SizedBox(
                              width: cardWidth,
                              child: RecipeCard(
                                recipe: recipe,
                                nutrition:
                                    widget.store.nutritionPerServing(recipe),
                                onTap: () => _openDetail(recipe),
                                onToggleFavorite: () =>
                                    widget.store.toggleFavorite(recipe),
                                onAddToMealPlan: () =>
                                    _openAddToMealPlanSheet(recipe),
                                onAddToShoppingList: () =>
                                    _addToShoppingList(recipe),
                                onEdit: () => _openEdit(recipe),
                                onDelete: () => _confirmDelete(recipe),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({
    required this.totalRecipes,
    required this.favoritesCount,
    required this.catalogCount,
    required this.cookedCount,
    required this.onTapFavorites,
  });

  final int totalRecipes;
  final int favoritesCount;
  final int catalogCount;
  final int cookedCount;
  final VoidCallback onTapFavorites;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final tiles = [
      UnaStatTile(
        icon: const PhosphorIcon(PhosphorIconsRegular.bookOpenText),
        value: Text('$totalRecipes'),
        label: Text(s.navRecipes),
      ),
      UnaStatTile(
        icon: const PhosphorIcon(PhosphorIconsRegular.heart),
        value: Text('$favoritesCount'),
        label: Text(s.tr('Favoriten', 'Favorites')),
        onTap: onTapFavorites,
      ),
      UnaStatTile(
        icon: const PhosphorIcon(PhosphorIconsRegular.fire),
        value: Text('$cookedCount'),
        label: Text(s.tr('Mal gekocht', 'Times cooked')),
      ),
      UnaStatTile(
        icon: const PhosphorIcon(PhosphorIconsRegular.carrot),
        value: Text('$catalogCount'),
        label: Text(s.navIngredients),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 720) {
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
          children: [for (final tile in tiles) Expanded(child: tile)],
        );
      },
    );
  }
}
