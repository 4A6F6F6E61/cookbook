import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../../core/constants/cookbook_constants.dart';
import '../../../core/widgets/page_header.dart';
import '../../../data/models/recipe.dart';
import '../../../data/state/cookbook_store.dart';
import 'recipe_detail_screen.dart';
import 'recipe_editor_screen.dart';
import 'widgets/recipe_card.dart';

enum _RecipeSort {
  recent('Recently updated'),
  fastest('Quickest first'),
  caloriesLow('Lowest calories'),
  highestRated('Highest rated'),
  alphabetical('A to Z');

  const _RecipeSort(this.label);
  final String label;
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
      if (recipe.ingredients.any((i) => i.name.toLowerCase().contains(q))) {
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
    setState(() => _importingStarters = true);
    try {
      await widget.store.importStarterRecipes();
      if (!mounted) return;
      UnaToaster.of(context).show(
        const UnaToast(
          variant: UnaToastVariant.success,
          title: Text('Starter recipes added'),
          description: Text(
            '3 curated recipes with live nutrition are ready to cook.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: UnaToastVariant.destructive,
          title: const Text('Could not add starter recipes'),
          description: Text(e.toString()),
        ),
      );
    } finally {
      if (mounted) setState(() => _importingStarters = false);
    }
  }

  Future<void> _confirmDelete(Recipe recipe) async {
    final confirmed = await showUnaDialog<bool>(
      context: context,
      builder: (context) => UnaDialog.alert(
        title: Text('Delete "${recipe.title}"?'),
        description: const Text(
          'This removes the recipe, its ingredients, steps, and uploaded cover photo.',
        ),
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
    UnaToaster.of(context).show(
      UnaToast(title: Text('Deleted "${recipe.title}"')),
    );
  }

  Future<void> _openAddToMealPlanSheet(Recipe recipe) async {
    DateTime selectedDate = DateTime.now();
    String mealType = 'dinner';
    int servings = recipe.servings;

    await showUnaSheet<void>(
      context: context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => UnaSheet(
          title: Text('Plan "${recipe.title}"'),
          description: const Text('Pick a day, meal slot, and servings.'),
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
                  date: selectedDate,
                  mealType: mealType,
                  servings: servings,
                );
                if (!mounted) return;
                UnaToaster.of(this.context).show(
                  UnaToast(
                    variant: UnaToastVariant.success,
                    title: Text('Added to ${CookbookConstants.mealTypeLabel(mealType)}'),
                    description: Text(
                      '${recipe.title} · ${DateFormat.MMMd().format(selectedDate)}',
                    ),
                  ),
                );
              },
              child: const Text('Add to Meal Plan'),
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
                    max: 20,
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

  Future<void> _addToShoppingList(Recipe recipe) async {
    final added = await widget.store.addRecipeToShoppingList(recipe);
    if (!mounted) return;
    UnaToaster.of(context).show(
      UnaToast(
        variant: UnaToastVariant.success,
        title: const Text('Added to shopping list'),
        description: Text('$added ingredients from "${recipe.title}"'),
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
                  title: 'Recipes',
                  subtitle: allRecipes.isEmpty
                      ? 'Organize your kitchen with live nutrition & smart scaling.'
                      : '${allRecipes.length} recipes · ${widget.store.favoriteRecipesCount} favorites',
                  actions: [
                    if (!isMobile)
                      UnaButton(
                        leading: const PhosphorIcon(PhosphorIconsRegular.plus),
                        onPressed: widget.onCreateRecipe,
                        child: const Text('New Recipe'),
                      ),
                  ],
                ),

                // Summary Strip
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

                // Search & Sort row
                LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = constraints.maxWidth < 600;
                    final searchField = UnaSearchField(
                      initialValue: _query,
                      placeholder: const Text(
                        'Search by title, ingredient, cuisine, or tag…',
                      ),
                      onChanged: (value) => setState(() => _query = value),
                    );
                    final controls = UnaRow(
                      gap: GapSize.sm,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        UnaChip(
                          label: const Text('Favorites'),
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
                            child: Text(_sort.label),
                          ),
                          items: [
                            const UnaMenuLabel(child: Text('Sort recipes')),
                            UnaMenuRadioGroup<_RecipeSort>(
                              value: _sort,
                              onChanged: (v) => setState(() => _sort = v),
                              children: [
                                for (final option in _RecipeSort.values)
                                  UnaMenuRadioItem(
                                    value: option,
                                    child: Text(option.label),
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

                // Category filter chips
                UnaChipGroup<String>(
                  semanticLabel: 'Recipe category filter',
                  value: _category,
                  onChanged: (value) =>
                      setState(() => _category = value ?? 'All'),
                  allowDeselection: false,
                  wrap: false,
                  items: [
                    for (final cat in categories)
                      UnaChipGroupItem(value: cat, label: Text(cat)),
                  ],
                ),

                // Content states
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
                      title: const Text('Could not load your cookbook'),
                      description: Text(widget.store.error!),
                      actions: [
                        UnaButton.outline(
                          onPressed: () => widget.store.loadAll(),
                          child: const Text('Try again'),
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
                      title: const Text('Your cookbook is ready'),
                      description: const Text(
                        'Create your first recipe with photos and automatic macro calculation, or load 3 curated starter recipes to explore immediately.',
                      ),
                      actions: [
                        UnaButton(
                          leading:
                              const PhosphorIcon(PhosphorIconsRegular.plus),
                          onPressed: widget.onCreateRecipe,
                          child: const Text('Create Recipe'),
                        ),
                        UnaButton.outline(
                          loading: _importingStarters,
                          leading:
                              const PhosphorIcon(PhosphorIconsRegular.sparkle),
                          onPressed:
                              _importingStarters ? null : _importStarters,
                          child: const Text('Load Starter Recipes'),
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
                      title: const Text('No recipes match'),
                      description: const Text(
                        'Try a different search term or clear your active filters.',
                      ),
                      actions: [
                        UnaButton.outline(
                          onPressed: () => setState(() {
                            _query = '';
                            _category = 'All';
                            _favoritesOnly = false;
                          }),
                          child: const Text('Reset filters'),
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
    final tiles = [
      UnaStatTile(
        icon: const PhosphorIcon(PhosphorIconsRegular.bookOpenText),
        value: Text('$totalRecipes'),
        label: const Text('Recipes'),
      ),
      UnaStatTile(
        icon: const PhosphorIcon(PhosphorIconsRegular.heart),
        value: Text('$favoritesCount'),
        label: const Text('Favorites'),
        onTap: onTapFavorites,
      ),
      UnaStatTile(
        icon: const PhosphorIcon(PhosphorIconsRegular.fire),
        value: Text('$cookedCount'),
        label: const Text('Times cooked'),
      ),
      UnaStatTile(
        icon: const PhosphorIcon(PhosphorIconsRegular.carrot),
        value: Text('$catalogCount'),
        label: const Text('Ingredients'),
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
