import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../app/theme/theme_controller.dart';
import '../../data/state/cookbook_store.dart';
import '../ingredients/ingredients_screen.dart';
import '../meal_plan/meal_plan_screen.dart';
import '../recipes/recipe_editor_screen.dart';
import '../recipes/recipes_screen.dart';
import '../settings/settings_screen.dart';
import '../shopping/shopping_list_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    required this.store,
    required this.themeController,
    super.key,
  });

  final CookbookStore store;
  final ThemeController themeController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    if (!widget.store.hasLoaded && !widget.store.isLoading) {
      widget.store.loadAll();
    }
  }

  void _openNewRecipe() {
    Navigator.of(context).push(
      UnaPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => RecipeEditorScreen(store: widget.store),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final uncheckedCount = widget.store.uncheckedShoppingCount;

        return UnaNavigationScaffold(
          leading: const UnaIconTile(
            size: 32,
            iconSize: 18,
            icon: PhosphorIcon(PhosphorIconsFill.cookingPot),
          ),
          title: const Text('Atelier Cookbook'),
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) =>
              setState(() => _selectedIndex = index),
          action: UnaNavigationAction(
            icon: const PhosphorIcon(PhosphorIconsRegular.plus),
            label: 'New Recipe',
            onPressed: _openNewRecipe,
          ),
          actions: [
            UnaIconButton(
              icon: const PhosphorIcon(PhosphorIconsRegular.plus),
              semanticLabel: 'New Recipe',
              onPressed: _openNewRecipe,
            ),
          ],
          destinations: [
            const UnaNavigationDestination(
              icon: PhosphorIcon(PhosphorIconsRegular.bookOpenText),
              selectedIcon: PhosphorIcon(PhosphorIconsFill.bookOpenText),
              label: 'Recipes',
            ),
            const UnaNavigationDestination(
              icon: PhosphorIcon(PhosphorIconsRegular.calendarDots),
              selectedIcon: PhosphorIcon(PhosphorIconsFill.calendarDots),
              label: 'Meal Plan',
            ),
            UnaNavigationDestination(
              icon: const PhosphorIcon(PhosphorIconsRegular.shoppingCartSimple),
              selectedIcon: const PhosphorIcon(
                PhosphorIconsFill.shoppingCartSimple,
              ),
              label: 'Shopping',
              badgeCount: uncheckedCount > 0 ? uncheckedCount : null,
            ),
            const UnaNavigationDestination(
              icon: PhosphorIcon(PhosphorIconsRegular.carrot),
              selectedIcon: PhosphorIcon(PhosphorIconsFill.carrot),
              label: 'Ingredients',
            ),
            const UnaNavigationDestination(
              icon: PhosphorIcon(PhosphorIconsRegular.slidersHorizontal),
              selectedIcon: PhosphorIcon(PhosphorIconsFill.slidersHorizontal),
              label: 'Settings',
            ),
          ],
          body: DestinationStack(
            index: _selectedIndex,
            builders: [
              (context) => RecipesScreen(
                    store: widget.store,
                    onCreateRecipe: _openNewRecipe,
                  ),
              (context) => MealPlanScreen(store: widget.store),
              (context) => ShoppingListScreen(store: widget.store),
              (context) => IngredientsScreen(store: widget.store),
              (context) => SettingsScreen(
                    store: widget.store,
                    themeController: widget.themeController,
                  ),
            ],
          ),
        );
      },
    );
  }
}
