import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/l10n/locale_controller.dart';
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
    required this.localeController,
    super.key,
  });

  final CookbookStore store;
  final ThemeController themeController;
  final LocaleController localeController;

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
    final s = AppStrings.of(context);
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
          title: Text(s.appTitle),
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) =>
              setState(() => _selectedIndex = index),
          action: UnaNavigationAction(
            icon: const PhosphorIcon(PhosphorIconsRegular.plus),
            label: s.newRecipe,
            onPressed: _openNewRecipe,
          ),
          actions: [
            UnaIconButton(
              icon: const PhosphorIcon(PhosphorIconsRegular.plus),
              semanticLabel: s.newRecipe,
              onPressed: _openNewRecipe,
            ),
          ],
          destinations: [
            UnaNavigationDestination(
              icon: const PhosphorIcon(PhosphorIconsRegular.bookOpenText),
              selectedIcon: const PhosphorIcon(PhosphorIconsFill.bookOpenText),
              label: s.navRecipes,
            ),
            UnaNavigationDestination(
              icon: const PhosphorIcon(PhosphorIconsRegular.calendarDots),
              selectedIcon: const PhosphorIcon(PhosphorIconsFill.calendarDots),
              label: s.navMealPlan,
            ),
            UnaNavigationDestination(
              icon: const PhosphorIcon(PhosphorIconsRegular.shoppingCartSimple),
              selectedIcon: const PhosphorIcon(
                PhosphorIconsFill.shoppingCartSimple,
              ),
              label: s.navShopping,
              badgeCount: uncheckedCount > 0 ? uncheckedCount : null,
            ),
            UnaNavigationDestination(
              icon: const PhosphorIcon(PhosphorIconsRegular.carrot),
              selectedIcon: const PhosphorIcon(PhosphorIconsFill.carrot),
              label: s.navIngredients,
            ),
            UnaNavigationDestination(
              icon: const PhosphorIcon(PhosphorIconsRegular.slidersHorizontal),
              selectedIcon: const PhosphorIcon(
                PhosphorIconsFill.slidersHorizontal,
              ),
              label: s.navSettings,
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
                    localeController: widget.localeController,
                  ),
            ],
          ),
        );
      },
    );
  }
}
