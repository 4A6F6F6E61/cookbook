import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../../app/l10n/app_strings.dart';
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
    final s = AppStrings.of(context);
    final nameDeCtrl = TextEditingController(
      text: existing?.nameDe ?? (s.isDe ? (existing?.name ?? '') : ''),
    );
    final nameEnCtrl = TextEditingController(text: existing?.name ?? '');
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
          final primaryCtrl = s.isDe ? nameDeCtrl : nameEnCtrl;
          final secondaryCtrl = s.isDe ? nameEnCtrl : nameDeCtrl;

          Future<void> runSmartLookup() async {
            final query = primaryCtrl.text.trim().isNotEmpty
                ? primaryCtrl.text.trim()
                : secondaryCtrl.text.trim();
            if (query.isEmpty) {
              UnaToaster.of(this.context).show(
                UnaToast(
                  title: Text(
                    s.tr(
                      'Bitte zuerst einen Zutatennamen eingeben',
                      'Enter an ingredient name first',
                    ),
                  ),
                ),
              );
              return;
            }
            setSheetState(() => estimating = true);
            try {
              final res = await widget.store.estimateAndSaveIngredient(
                query,
                saveToCatalog: false,
                language: s.languageCode,
              );
              final est = res.ingredient;
              setSheetState(() {
                if (nameEnCtrl.text.trim().isEmpty) nameEnCtrl.text = est.name;
                if (nameDeCtrl.text.trim().isEmpty &&
                    est.nameDe != null &&
                    est.nameDe!.trim().isNotEmpty) {
                  nameDeCtrl.text = est.nameDe!;
                }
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
                  title: Text(
                    s.tr(
                      'Nährwerte ergänzt (${s.nutritionSourceLabel(est.nutritionSource)})',
                      'Filled macros (${s.nutritionSourceLabel(est.nutritionSource)})',
                    ),
                  ),
                  description: Text(
                    '${est.caloriesPer100g?.round() ?? 0} kcal · ${est.proteinPer100g?.round() ?? 0}g P / 100g',
                  ),
                ),
              );
            } catch (e) {
              if (!mounted) return;
              UnaToaster.of(this.context).show(
                UnaToast(
                  variant: UnaToastVariant.destructive,
                  title: Text(s.tr('Abruf fehlgeschlagen', 'Lookup failed')),
                  description: Text(e.toString()),
                ),
              );
            } finally {
              setSheetState(() => estimating = false);
            }
          }

          Future<void> save() async {
            final deName = nameDeCtrl.text.trim();
            final enName = nameEnCtrl.text.trim();
            final canonicalName = enName.isNotEmpty ? enName : deName;
            if (canonicalName.isEmpty) return;

            setSheetState(() => saving = true);
            try {
              final next = Ingredient(
                id: existing?.id ?? '',
                userId: existing?.userId,
                name: canonicalName,
                nameDe: deName.isNotEmpty ? deName : canonicalName,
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
                        ? s.tr('Zutat hinzugefügt', 'Ingredient added')
                        : s.tr('Zutat aktualisiert', 'Ingredient updated'),
                  ),
                ),
              );
            } catch (e) {
              if (!mounted) return;
              UnaToaster.of(this.context).show(
                UnaToast(
                  variant: UnaToastVariant.destructive,
                  title: Text(
                    s.tr(
                      'Zutat konnte nicht gespeichert werden',
                      'Could not save ingredient',
                    ),
                  ),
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
                  ? existing.localizedName(isGerman: s.isDe)
                  : existing == null
                      ? s.tr('Zutat hinzufügen', 'Add Ingredient')
                      : s.tr('Zutat bearbeiten', 'Edit Ingredient'),
            ),
            description: Text(
              isReadOnly
                  ? s.tr(
                      'Integrierte USDA-Referenzzutat (Werte pro 100g).',
                      'Built-in USDA reference ingredient (per 100g).',
                    )
                  : s.tr(
                      'Werte pro 100g eingeben oder per Smart Fill automatisch schätzen.',
                      'Enter values per 100g or tap Smart Fill to auto-estimate.',
                    ),
            ),
            detents: const [UnaSheetDetent.large],
            actions: isReadOnly
                ? [
                    UnaButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(s.done),
                    ),
                  ]
                : [
                    UnaButton.outline(
                      onPressed:
                          saving ? null : () => Navigator.of(context).pop(),
                      child: Text(s.cancel),
                    ),
                    UnaButton(
                      loading: saving,
                      onPressed: saving ? null : save,
                      child: Text(s.save),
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
                          controller: primaryCtrl,
                          placeholder: Text(
                            s.tr(
                              'Name (Deutsch), z. B. Halloumi, Matcha…',
                              'Name (English), e.g. Halloumi, Matcha…',
                            ),
                          ),
                        ),
                      ),
                      const Gap.sm(),
                      UnaButton.outline(
                        loading: estimating,
                        leading:
                            const PhosphorIcon(PhosphorIconsRegular.sparkle),
                        onPressed: estimating ? null : runSmartLookup,
                        child: Text(s.tr('Smart Fill', 'Smart Fill')),
                      ),
                    ],
                  ),
                  UnaTextField(
                    controller: secondaryCtrl,
                    placeholder: Text(
                      s.tr(
                        'Englischer Name (optional)',
                        'German name (optional)',
                      ),
                    ),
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
                              UnaSelectOption(
                                value: c,
                                label: s.ingredientCategory(c),
                              ),
                          ],
                          selectedOptionBuilder: (context, value) =>
                              Text(s.ingredientCategory(value)),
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
                              UnaSelectOption(value: u, label: s.unitLabel(u)),
                          ],
                          selectedOptionBuilder: (context, value) => Text(
                            '${s.tr('Einheit', 'Unit')}: ${s.unitLabel(value)}',
                          ),
                        ),
                      ),
                    ],
                  ),
                  _MacroFieldRow(
                    label: s.tr(
                      'Gramm pro 1 ${s.unitLabel(defaultUnit)}',
                      'Grams per 1 ${s.unitLabel(defaultUnit)}',
                    ),
                    value: gramsPerUnit,
                    onChanged: (v) => setSheetState(() => gramsPerUnit = v),
                  ),
                  const UnaDivider(margin: EdgeInsets.zero),
                  Text(
                    s.tr('Nährwerte pro 100g', 'Nutrition per 100g'),
                    style: theme.textTheme.small,
                  ),
                  UnaRow(
                    gap: GapSize.sm,
                    children: [
                      Expanded(
                        child: _MacroFieldRow(
                          label: '${s.calories} (kcal)',
                          value: calories,
                          onChanged: (v) => setSheetState(() => calories = v),
                        ),
                      ),
                      Expanded(
                        child: _MacroFieldRow(
                          label: '${s.protein} (g)',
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
                          label: '${s.carbs} (g)',
                          value: carbs,
                          onChanged: (v) => setSheetState(() => carbs = v),
                        ),
                      ),
                      Expanded(
                        child: _MacroFieldRow(
                          label: '${s.fat} (g)',
                          value: fat,
                          onChanged: (v) => setSheetState(() => fat = v),
                        ),
                      ),
                    ],
                  ),
                  _MacroFieldRow(
                    label: '${s.fiber} (g)',
                    value: fiber,
                    onChanged: (v) => setSheetState(() => fiber = v),
                  ),
                ] else ...[
                  UnaListSection(
                    children: [
                      if (existing.nameDe != null &&
                          existing.nameDe!.isNotEmpty &&
                          existing.nameDe != existing.name)
                        UnaListTile(
                          title: Text(
                            s.tr('Englischer Name', 'German name'),
                          ),
                          value: Text(
                            s.isDe ? existing.name : existing.nameDe!,
                          ),
                        ),
                      UnaListTile(
                        title: Text(s.tr('Kategorie', 'Category')),
                        value: Text(s.ingredientCategory(existing.category)),
                      ),
                      UnaListTile(
                        title: Text(s.tr('Standardeinheit', 'Default unit')),
                        value: Text(
                          '1 ${s.unitLabel(existing.defaultUnit)} ≈ ${existing.gramsPerUnit.round()}g',
                        ),
                      ),
                      UnaListTile(
                        title: Text(s.calories),
                        value: Text(
                          '${existing.caloriesPer100g?.round() ?? 0} kcal / 100g',
                        ),
                      ),
                      UnaListTile(
                        title: Text(s.protein),
                        value: Text(
                          '${existing.proteinPer100g?.toStringAsFixed(1) ?? '0'} g',
                        ),
                      ),
                      UnaListTile(
                        title: Text(s.carbs),
                        value: Text(
                          '${existing.carbsPer100g?.toStringAsFixed(1) ?? '0'} g',
                        ),
                      ),
                      UnaListTile(
                        title: Text(s.fat),
                        value: Text(
                          '${existing.fatPer100g?.toStringAsFixed(1) ?? '0'} g',
                        ),
                      ),
                      UnaListTile(
                        title: Text(s.fiber),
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
    nameDeCtrl.dispose();
    nameEnCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final s = AppStrings.of(context);
    final categories = ['All', ...CookbookConstants.ingredientCategories];

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final q = _query.trim().toLowerCase();
        final filtered = widget.store.ingredients.where((i) {
          if (_customOnly && i.isGlobal) return false;
          if (_category != 'All' && i.category != _category) return false;
          if (q.isEmpty) return true;
          return i.matchesQuery(q) ||
              s.ingredientCategory(i.category).toLowerCase().contains(q);
        }).toList()
          ..sort(
            (a, b) => a
                .localizedName(isGerman: s.isDe)
                .toLowerCase()
                .compareTo(
                  b.localizedName(isGerman: s.isDe).toLowerCase(),
                ),
          );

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
                  title: s.navIngredients,
                  subtitle: s.tr(
                    '${widget.store.ingredients.length} Lebensmittel im Katalog ($customCount eigene / geschätzt) · Basis für Live-Nährwerte.',
                    '${widget.store.ingredients.length} foods in catalog ($customCount custom / estimated) · Powers automatic recipe macros.',
                  ),
                  actions: [
                    UnaButton(
                      leading: const PhosphorIcon(PhosphorIconsRegular.plus),
                      onPressed: () => _openIngredientSheet(),
                      child: Text(s.tr('Zutat hinzufügen', 'Add Ingredient')),
                    ),
                  ],
                ),
                UnaRow(
                  gap: GapSize.sm,
                  children: [
                    Expanded(
                      child: UnaSearchField(
                        initialValue: _query,
                        placeholder: Text(
                          s.tr(
                            'Zutaten & Nährwerte durchsuchen…',
                            'Search ingredients & nutrition…',
                          ),
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ),
                    UnaChip(
                      label: Text(s.tr('Eigene', 'My Custom')),
                      selected: _customOnly,
                      onSelected: (v) => setState(() => _customOnly = v),
                    ),
                  ],
                ),
                UnaChipGroup<String>(
                  semanticLabel:
                      s.tr('Zutatenkategorie', 'Ingredient category'),
                  value: _category,
                  onChanged: (v) => setState(() => _category = v ?? 'All'),
                  allowDeselection: false,
                  wrap: false,
                  items: [
                    for (final c in categories)
                      UnaChipGroupItem(
                        value: c,
                        label: Text(s.ingredientCategory(c)),
                      ),
                  ],
                ),
                if (filtered.isEmpty)
                  UnaCard(
                    child: UnaEmpty(
                      icon: const PhosphorIcon(PhosphorIconsRegular.carrot),
                      title: Text(
                        s.tr('Keine Zutaten gefunden', 'No ingredients found'),
                      ),
                      description: Text(
                        s.tr(
                          'Füge eine eigene Zutat hinzu und nutze Smart Fill für automatische Nährwerte.',
                          'Add a custom ingredient and use Smart Fill to estimate its macros automatically.',
                        ),
                      ),
                      actions: [
                        UnaButton(
                          leading:
                              const PhosphorIcon(PhosphorIconsRegular.sparkle),
                          onPressed: () => _openIngredientSheet(),
                          child: Text(
                            s.tr('Hinzufügen & schätzen', 'Add & Estimate'),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  UnaListSection(
                    header: Text(
                      s.tr(
                        '${filtered.length} Zutaten angezeigt',
                        'Showing ${filtered.length} ingredients',
                      ),
                    ),
                    children: [
                      for (final item in filtered)
                        UnaListTile(
                          title: Text(item.localizedName(isGerman: s.isDe)),
                          subtitle: Text(
                            item.hasNutrition
                                ? '${s.ingredientCategory(item.category)} · P ${item.proteinPer100g?.round() ?? 0}g · ${s.carbsShort} ${item.carbsPer100g?.round() ?? 0}g · ${s.fatShort} ${item.fatPer100g?.round() ?? 0}g'
                                : '${s.ingredientCategory(item.category)} · ${s.tr('Keine Makros', 'No macros set')}',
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
                                      child: Text(
                                        s.nutritionSourceLabel(
                                          item.nutritionSource,
                                        ),
                                      ),
                                    ),
                                    UnaIconButton.ghost(
                                      size: UnaButtonSize.sm,
                                      icon: PhosphorIcon(
                                        PhosphorIconsRegular.trash,
                                        color: scheme.destructive,
                                      ),
                                      semanticLabel:
                                          '${s.delete} ${item.localizedName(isGerman: s.isDe)}',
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
