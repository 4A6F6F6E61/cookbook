import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../../core/constants/cookbook_constants.dart';
import '../../../core/widgets/page_header.dart';
import '../../../data/models/ingredient.dart';
import '../../../data/state/cookbook_store.dart';

class IngredientsScreen extends StatefulWidget {
  const IngredientsScreen({required this.store, super.key});

  final CookbookStore store;

  @override
  State<IngredientsScreen> createState() => _IngredientsScreenState();
}

class _IngredientsScreenState extends State<IngredientsScreen> {
  String _query = '';
  String _category = 'All';
  bool _customOnly = false;

  Future<void> _openIngredientSheet([Ingredient? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    String category = existing?.category ?? 'Produce';
    String defaultUnit = existing?.defaultUnit ?? 'g';
    num? gramsPerUnit = existing?.gramsPerUnit ?? 100;
    num? calories = existing?.caloriesPer100g;
    num? protein = existing?.proteinPer100g;
    num? carbs = existing?.carbsPer100g;
    num? fat = existing?.fatPer100g;
    num? fiber = existing?.fiberPer100g;
    String nutritionSource = existing?.nutritionSource ?? 'user';
    bool estimating = false;
    bool saving = false;

    await showUnaSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheetState) {
          final theme = UnaTheme.of(context);
          final isReadOnly = existing != null && existing.isGlobal;

          Future<void> runSmartLookup() async {
            final query = nameCtrl.text.trim();
            if (query.isEmpty) {
              UnaToaster.of(this.context).show(
                const UnaToast(
                  title: Text('Enter an ingredient name first'),
                ),
              );
              return;
            }
            setSheetState(() => estimating = true);
            try {
              final res = await widget.store.estimateAndSaveIngredient(
                query,
                saveToCatalog: false,
              );
              final est = res.ingredient;
              setSheetState(() {
                if (CookbookConstants.ingredientCategories
                    .contains(est.category)) {
                  category = est.category;
                }
                if (CookbookConstants.commonUnits.contains(est.defaultUnit)) {
                  defaultUnit = est.defaultUnit;
                }
                gramsPerUnit = est.gramsPerUnit;
                calories = est.caloriesPer100g;
                protein = est.proteinPer100g;
                carbs = est.carbsPer100g;
                fat = est.fatPer100g;
                fiber = est.fiberPer100g;
                nutritionSource = est.nutritionSource;
              });
              if (!mounted) return;
              UnaToaster.of(this.context).show(
                UnaToast(
                  variant: UnaToastVariant.success,
                  title: Text('Filled macros (${est.sourceLabel})'),
                  description: Text(
                    '${est.caloriesPer100g?.round() ?? 0} kcal · ${est.proteinPer100g?.round() ?? 0}g P per 100g',
                  ),
                ),
              );
            } catch (e) {
              if (!mounted) return;
              UnaToaster.of(this.context).show(
                UnaToast(
                  variant: UnaToastVariant.destructive,
                  title: const Text('Lookup failed'),
                  description: Text(e.toString()),
                ),
              );
            } finally {
              setSheetState(() => estimating = false);
            }
          }

          Future<void> save() async {
            final name = nameCtrl.text.trim();
            if (name.isEmpty) return;
            setSheetState(() => saving = true);
            try {
              final next = Ingredient(
                id: existing?.id ?? '',
                userId: existing?.userId,
                name: name,
                category: category,
                defaultUnit: defaultUnit,
                gramsPerUnit: (gramsPerUnit ?? 100).toDouble().clamp(1, 5000),
                caloriesPer100g: calories?.toDouble(),
                proteinPer100g: protein?.toDouble(),
                carbsPer100g: carbs?.toDouble(),
                fatPer100g: fat?.toDouble(),
                fiberPer100g: fiber?.toDouble(),
                nutritionSource: nutritionSource,
              );
              await widget.store.saveIngredient(next);
              if (!context.mounted) return;
              Navigator.of(context).pop();
              if (!mounted) return;
              UnaToaster.of(this.context).show(
                UnaToast(
                  variant: UnaToastVariant.success,
                  title: Text(
                    existing == null
                        ? 'Ingredient added'
                        : 'Ingredient updated',
                  ),
                ),
              );
            } catch (e) {
              if (!mounted) return;
              UnaToaster.of(this.context).show(
                UnaToast(
                  variant: UnaToastVariant.destructive,
                  title: const Text('Could not save ingredient'),
                  description: Text(e.toString()),
                ),
              );
            } finally {
              setSheetState(() => saving = false);
            }
          }

          return UnaSheet(
            title: Text(
              isReadOnly
                  ? existing.name
                  : existing == null
                      ? 'Add Ingredient'
                      : 'Edit Ingredient',
            ),
            description: Text(
              isReadOnly
                  ? 'Built-in USDA reference ingredient (per 100g).'
                  : 'Enter values per 100g or tap Smart Estimate to auto-fill.',
            ),
            detents: const [UnaSheetDetent.large],
            actions: isReadOnly
                ? [
                    UnaButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Done'),
                    ),
                  ]
                : [
                    UnaButton.outline(
                      onPressed: saving ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    UnaButton(
                      loading: saving,
                      onPressed: saving ? null : save,
                      child: const Text('Save'),
                    ),
                  ],
            child: UnaColumn(
              gap: GapSize.md,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isReadOnly) ...[
                  Row(
                    children: [
                      Expanded(
                        child: UnaTextField(
                          controller: nameCtrl,
                          placeholder:
                              const Text('e.g. Halloumi, Matcha powder…'),
                        ),
                      ),
                      const Gap.sm(),
                      UnaButton.outline(
                        loading: estimating,
                        leading:
                            const PhosphorIcon(PhosphorIconsRegular.sparkle),
                        onPressed: estimating ? null : runSmartLookup,
                        child: const Text('Smart Fill'),
                      ),
                    ],
                  ),
                  UnaRow(
                    gap: GapSize.sm,
                    children: [
                      Expanded(
                        child: UnaSelect<String>(
                          value: category,
                          onChanged: (v) {
                            if (v != null) setSheetState(() => category = v);
                          },
                          options: [
                            for (final c
                                in CookbookConstants.ingredientCategories)
                              UnaSelectOption(value: c, label: c),
                          ],
                          selectedOptionBuilder: (context, value) =>
                              Text(value),
                        ),
                      ),
                      Expanded(
                        child: UnaSelect<String>(
                          value: defaultUnit,
                          onChanged: (v) {
                            if (v != null) setSheetState(() => defaultUnit = v);
                          },
                          options: [
                            for (final u in CookbookConstants.commonUnits)
                              UnaSelectOption(value: u, label: u),
                          ],
                          selectedOptionBuilder: (context, value) =>
                              Text('Unit: $value'),
                        ),
                      ),
                    ],
                  ),
                  _MacroFieldRow(
                    label: 'Grams per 1 $defaultUnit',
                    value: gramsPerUnit,
                    onChanged: (v) => setSheetState(() => gramsPerUnit = v),
                  ),
                  const UnaDivider(margin: EdgeInsets.zero),
                  Text('Nutrition per 100g', style: theme.textTheme.small),
                  UnaRow(
                    gap: GapSize.sm,
                    children: [
                      Expanded(
                        child: _MacroFieldRow(
                          label: 'Calories (kcal)',
                          value: calories,
                          onChanged: (v) => setSheetState(() => calories = v),
                        ),
                      ),
                      Expanded(
                        child: _MacroFieldRow(
                          label: 'Protein (g)',
                          value: protein,
                          onChanged: (v) => setSheetState(() => protein = v),
                        ),
                      ),
                    ],
                  ),
                  UnaRow(
                    gap: GapSize.sm,
                    children: [
                      Expanded(
                        child: _MacroFieldRow(
                          label: 'Carbs (g)',
                          value: carbs,
                          onChanged: (v) => setSheetState(() => carbs = v),
                        ),
                      ),
                      Expanded(
                        child: _MacroFieldRow(
                          label: 'Fat (g)',
                          value: fat,
                          onChanged: (v) => setSheetState(() => fat = v),
                        ),
                      ),
                    ],
                  ),
                  _MacroFieldRow(
                    label: 'Fiber (g)',
                    value: fiber,
                    onChanged: (v) => setSheetState(() => fiber = v),
                  ),
                ] else ...[
                  UnaListSection(
                    children: [
                      UnaListTile(
                        title: const Text('Category'),
                        value: Text(existing.category),
                      ),
                      UnaListTile(
                        title: const Text('Default unit'),
                        value: Text(
                          '1 ${existing.defaultUnit} ≈ ${existing.gramsPerUnit.round()}g',
                        ),
                      ),
                      UnaListTile(
                        title: const Text('Calories'),
                        value: Text(
                          '${existing.caloriesPer100g?.round() ?? 0} kcal / 100g',
                        ),
                      ),
                      UnaListTile(
                        title: const Text('Protein'),
                        value: Text(
                          '${existing.proteinPer100g?.toStringAsFixed(1) ?? '0'} g',
                        ),
                      ),
                      UnaListTile(
                        title: const Text('Carbohydrates'),
                        value: Text(
                          '${existing.carbsPer100g?.toStringAsFixed(1) ?? '0'} g',
                        ),
                      ),
                      UnaListTile(
                        title: const Text('Fat'),
                        value: Text(
                          '${existing.fatPer100g?.toStringAsFixed(1) ?? '0'} g',
                        ),
                      ),
                      UnaListTile(
                        title: const Text('Fiber'),
                        value: Text(
                          '${existing.fiberPer100g?.toStringAsFixed(1) ?? '0'} g',
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
    nameCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final categories = ['All', ...CookbookConstants.ingredientCategories];

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final q = _query.trim().toLowerCase();
        final filtered = widget.store.ingredients.where((i) {
          if (_customOnly && i.isGlobal) return false;
          if (_category != 'All' && i.category != _category) return false;
          if (q.isEmpty) return true;
          return i.name.toLowerCase().contains(q) ||
              i.category.toLowerCase().contains(q);
        }).toList();

        final customCount =
            widget.store.ingredients.where((i) => !i.isGlobal).length;

        return UnaRefreshIndicator(
          onRefresh: () => widget.store.loadAll(silent: true),
          child: UnaPageContainer(
            scrollable: true,
            maxWidth: 960,
            child: UnaColumn(
              gap: GapSize.lg,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                PageHeader(
                  title: 'Ingredients',
                  subtitle:
                      '${widget.store.ingredients.length} foods in catalog ($customCount custom / estimated) · Powers automatic recipe macros.',
                  actions: [
                    UnaButton(
                      leading: const PhosphorIcon(PhosphorIconsRegular.plus),
                      onPressed: () => _openIngredientSheet(),
                      child: const Text('Add Ingredient'),
                    ),
                  ],
                ),

                UnaRow(
                  gap: GapSize.sm,
                  children: [
                    Expanded(
                      child: UnaSearchField(
                        initialValue: _query,
                        placeholder:
                            const Text('Search ingredients & nutrition…'),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ),
                    UnaChip(
                      label: const Text('My Custom'),
                      selected: _customOnly,
                      onSelected: (v) => setState(() => _customOnly = v),
                    ),
                  ],
                ),

                UnaChipGroup<String>(
                  semanticLabel: 'Ingredient category',
                  value: _category,
                  onChanged: (v) => setState(() => _category = v ?? 'All'),
                  allowDeselection: false,
                  wrap: false,
                  items: [
                    for (final c in categories)
                      UnaChipGroupItem(value: c, label: Text(c)),
                  ],
                ),

                if (filtered.isEmpty)
                  UnaCard(
                    child: UnaEmpty(
                      icon: const PhosphorIcon(PhosphorIconsRegular.carrot),
                      title: const Text('No ingredients found'),
                      description: const Text(
                        'Add a custom ingredient and use Smart Fill to estimate its macros automatically.',
                      ),
                      actions: [
                        UnaButton(
                          leading:
                              const PhosphorIcon(PhosphorIconsRegular.sparkle),
                          onPressed: () => _openIngredientSheet(),
                          child: const Text('Add & Estimate'),
                        ),
                      ],
                    ),
                  )
                else
                  UnaListSection(
                    header: Text('Showing ${filtered.length} ingredients'),
                    children: [
                      for (final item in filtered)
                        UnaListTile(
                          title: Text(item.name),
                          subtitle: Text(
                            item.hasNutrition
                                ? '${item.category} · P ${item.proteinPer100g?.round() ?? 0}g · C ${item.carbsPer100g?.round() ?? 0}g · F ${item.fatPer100g?.round() ?? 0}g'
                                : '${item.category} · No macros set',
                          ),
                          value: Text(
                            item.hasNutrition
                                ? '${item.caloriesPer100g!.round()} kcal'
                                : '—',
                            style: theme.textTheme.small.copyWith(
                              fontWeight: FontWeight.w600,
                              color: scheme.foreground,
                            ),
                          ),
                          trailing: !item.isGlobal
                              ? UnaRow(
                                  gap: GapSize.xs,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    UnaBadge.secondary(
                                      child: Text(item.sourceLabel),
                                    ),
                                    UnaIconButton.ghost(
                                      size: UnaButtonSize.sm,
                                      icon: PhosphorIcon(
                                        PhosphorIconsRegular.trash,
                                        color: scheme.destructive,
                                      ),
                                      semanticLabel: 'Delete ${item.name}',
                                      onPressed: () =>
                                          widget.store.deleteIngredient(item),
                                    ),
                                  ],
                                )
                              : const UnaBadge.secondary(child: Text('USDA')),
                          onTap: () => _openIngredientSheet(item),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MacroFieldRow extends StatelessWidget {
  const _MacroFieldRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final num? value;
  final ValueChanged<num?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    return UnaColumn(
      gap: GapSize.xs,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: theme.textTheme.caption),
        UnaNumberField(
          value: value,
          min: 0,
          max: 5000,
          decimalDigits: 1,
          semanticLabel: label,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
