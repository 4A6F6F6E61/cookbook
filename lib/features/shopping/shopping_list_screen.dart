import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../../app/l10n/app_strings.dart';
import '../../../core/constants/cookbook_constants.dart';
import '../../../core/widgets/page_header.dart';
import '../../../data/models/shopping_item.dart';
import '../../../data/state/cookbook_store.dart';

class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({required this.store, super.key});

  final CookbookStore store;

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  final _addController = TextEditingController();
  bool _adding = false;

  @override
  void dispose() {
    _addController.dispose();
    super.dispose();
  }

  Future<void> _addItem() async {
    final text = _addController.text.trim();
    if (text.isEmpty) return;
    final s = AppStrings.of(context);
    setState(() => _adding = true);
    try {
      await widget.store.addManualShoppingItem(text, isGerman: s.isDe);
      _addController.clear();
    } catch (e) {
      if (!mounted) return;
      UnaToaster.of(context).show(
        UnaToast(
          variant: UnaToastVariant.destructive,
          title: Text(
            s.tr('Artikel konnte nicht hinzugefügt werden', 'Could not add item'),
          ),
          description: Text(e.toString()),
        ),
      );
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _clearChecked() async {
    final s = AppStrings.of(context);
    await widget.store.clearCheckedShoppingItems();
    if (!mounted) return;
    UnaToaster.of(context).show(
      UnaToast(
        title: Text(
          s.tr('Abgehakte Artikel entfernt', 'Cleared checked items'),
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
        final items = widget.store.shoppingItems;
        final byId = {for (final i in widget.store.ingredients) i.id: i};
        final active = items.where((i) => !i.isChecked).toList();
        final checked = items.where((i) => i.isChecked).toList();

        String displayItemName(ShoppingItem item) {
          if (item.ingredientId != null && byId.containsKey(item.ingredientId)) {
            return byId[item.ingredientId]!.localizedName(isGerman: s.isDe);
          }
          return item.name;
        }

        final grouped = <String, List<ShoppingItem>>{};
        for (final cat in CookbookConstants.ingredientCategories) {
          final matching = active.where((i) => i.category == cat).toList();
          if (matching.isNotEmpty) grouped[cat] = matching;
        }
        final remaining = active
            .where((i) =>
                !CookbookConstants.ingredientCategories.contains(i.category))
            .toList();
        if (remaining.isNotEmpty) {
          grouped.putIfAbsent('Other', () => []).addAll(remaining);
        }

        return UnaRefreshIndicator(
          onRefresh: () => widget.store.loadAll(silent: true),
          child: UnaPageContainer(
            scrollable: true,
            maxWidth: 880,
            child: UnaColumn(
              gap: GapSize.lg,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                PageHeader(
                  title: s.tr('Einkaufsliste', 'Shopping List'),
                  subtitle: items.isEmpty
                      ? s.tr(
                          'Automatisch nach Supermarkt-Abteilung gruppiert.',
                          'Automatically grouped by grocery aisle.',
                        )
                      : s.tr(
                          '${active.length} offen · ${checked.length} im Korb',
                          '${active.length} to buy · ${checked.length} checked off',
                        ),
                  actions: [
                    if (checked.isNotEmpty)
                      UnaButton.outline(
                        leading:
                            const PhosphorIcon(PhosphorIconsRegular.broom),
                        onPressed: _clearChecked,
                        child: Text(
                          s.tr(
                            'Erledigte entfernen (${checked.length})',
                            'Clear checked (${checked.length})',
                          ),
                        ),
                      ),
                  ],
                ),
                UnaCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: UnaTextField(
                          controller: _addController,
                          placeholder: Text(
                            s.tr(
                              'Schnell hinzufügen: z. B. 500g Hähnchenbrust, 2 Avocados…',
                              'Quick add: e.g. 500g chicken breast, 2 avocados…',
                            ),
                          ),
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _addItem(),
                        ),
                      ),
                      const Gap.sm(),
                      UnaButton(
                        loading: _adding,
                        leading:
                            const PhosphorIcon(PhosphorIconsRegular.plus),
                        onPressed: _adding ? null : _addItem,
                        child: Text(s.add),
                      ),
                    ],
                  ),
                ),
                if (items.isEmpty)
                  UnaCard(
                    child: UnaEmpty(
                      icon:
                          const PhosphorIcon(PhosphorIconsRegular.shoppingCart),
                      title: Text(
                        s.tr(
                          'Deine Einkaufsliste ist leer',
                          'Your shopping list is empty',
                        ),
                      ),
                      description: Text(
                        s.tr(
                          'Füge oben Artikel hinzu, tippe in einem Rezept auf „Einkaufen“ oder erstelle die Liste aus deinem Wochenplan.',
                          'Add items above, tap "Shop" on any recipe, or generate a full week\'s list from your Meal Plan.',
                        ),
                      ),
                    ),
                  )
                else ...[
                  for (final entry in grouped.entries)
                    UnaListSection(
                      header: Text(
                        '${s.ingredientCategory(entry.key)} (${entry.value.length})',
                      ),
                      children: [
                        for (final item in entry.value)
                          UnaSwipeActions(
                            key: ValueKey(item.id),
                            trailing: [
                              UnaSwipeAction(
                                icon: const PhosphorIcon(
                                  PhosphorIconsRegular.trash,
                                ),
                                label: s.delete,
                                destructive: true,
                                onPressed: () => true,
                              ),
                            ],
                            onRemoved: () =>
                                widget.store.removeShoppingItem(item),
                            child: UnaCheckboxListTile(
                              title: Text(displayItemName(item)),
                              secondary: item.formatQuantity(s).isNotEmpty
                                  ? Text(
                                      item.formatQuantity(s),
                                      style: theme.textTheme.small.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: scheme.foreground,
                                      ),
                                    )
                                  : null,
                              value: item.isChecked,
                              onChanged: (_) =>
                                  widget.store.toggleShoppingItem(item),
                            ),
                          ),
                      ],
                    ),
                  if (checked.isNotEmpty)
                    UnaListSection(
                      header: Text(
                        s.tr(
                          'Im Einkaufskorb (${checked.length})',
                          'In basket (${checked.length})',
                        ),
                      ),
                      children: [
                        for (final item in checked)
                          UnaSwipeActions(
                            key: ValueKey('checked_${item.id}'),
                            trailing: [
                              UnaSwipeAction(
                                icon: const PhosphorIcon(
                                  PhosphorIconsRegular.trash,
                                ),
                                label: s.delete,
                                destructive: true,
                                onPressed: () => true,
                              ),
                            ],
                            onRemoved: () =>
                                widget.store.removeShoppingItem(item),
                            child: UnaCheckboxListTile(
                              title: Text(
                                displayItemName(item),
                                style: theme.textTheme.p.copyWith(
                                  decoration: TextDecoration.lineThrough,
                                  color: scheme.mutedForeground,
                                ),
                              ),
                              secondary: item.formatQuantity(s).isNotEmpty
                                  ? Text(
                                      item.formatQuantity(s),
                                      style: theme.textTheme.caption,
                                    )
                                  : null,
                              value: item.isChecked,
                              onChanged: (_) =>
                                  widget.store.toggleShoppingItem(item),
                            ),
                          ),
                      ],
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
