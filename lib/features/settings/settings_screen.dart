import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:una/una.dart';

import '../../../app/l10n/app_strings.dart';
import '../../../app/l10n/locale_controller.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../core/widgets/page_header.dart';
import '../../../data/models/user_preferences.dart';
import '../../../data/state/cookbook_store.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.store,
    required this.themeController,
    required this.localeController,
    super.key,
  });

  final CookbookStore store;
  final ThemeController themeController;
  final LocaleController localeController;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _savingGoals = false;

  Future<void> _openGoalsSheet() async {
    final s = AppStrings.of(context);
    final current = widget.store.preferences;
    num? calories = current.dailyCaloriesGoal;
    num? protein = current.dailyProteinGoal;
    num? carbs = current.dailyCarbsGoal;
    num? fat = current.dailyFatGoal;

    await showUnaSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheetState) => UnaSheet(
          title: Text(
            s.tr('Tägliche Nährwertziele', 'Daily Nutrition Goals'),
          ),
          description: Text(
            s.tr(
              'Wird im Wochenplan für deinen täglichen Fortschritt genutzt.',
              'Used in your weekly Meal Plan to track daily progress.',
            ),
          ),
          actions: [
            UnaButton.outline(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(s.cancel),
            ),
            UnaButton(
              loading: _savingGoals,
              onPressed: () async {
                setState(() => _savingGoals = true);
                try {
                  await widget.store.updatePreferences(
                    UserPreferences(
                      dailyCaloriesGoal:
                          (calories ?? 2200).round().clamp(500, 10000),
                      dailyProteinGoal: (protein ?? 140).round().clamp(10, 500),
                      dailyCarbsGoal: (carbs ?? 240).round().clamp(10, 1000),
                      dailyFatGoal: (fat ?? 70).round().clamp(10, 400),
                      preferredUnitSystem: current.preferredUnitSystem,
                    ),
                  );
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  if (!mounted) return;
                  UnaToaster.of(this.context).show(
                    UnaToast(
                      variant: UnaToastVariant.success,
                      title: Text(
                        s.tr(
                          'Nährwertziele gespeichert',
                          'Nutrition goals saved',
                        ),
                      ),
                    ),
                  );
                } finally {
                  if (mounted) setState(() => _savingGoals = false);
                }
              },
              child: Text(s.save),
            ),
          ],
          child: UnaColumn(
            gap: GapSize.md,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _GoalField(
                label: s.tr('Tägliche Kalorien (kcal)', 'Daily calories (kcal)'),
                value: calories,
                step: 50,
                onChanged: (v) => setSheetState(() => calories = v),
              ),
              _GoalField(
                label: s.tr('Tägliches Protein (g)', 'Daily protein (g)'),
                value: protein,
                step: 5,
                onChanged: (v) => setSheetState(() => protein = v),
              ),
              _GoalField(
                label: s.tr('Tägliche Kohlenhydrate (g)', 'Daily carbs (g)'),
                value: carbs,
                step: 10,
                onChanged: (v) => setSheetState(() => carbs = v),
              ),
              _GoalField(
                label: s.tr('Tägliches Fett (g)', 'Daily fat (g)'),
                value: fat,
                step: 5,
                onChanged: (v) => setSheetState(() => fat = v),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    final s = AppStrings.of(context);
    final confirmed = await showUnaDialog<bool>(
      context: context,
      builder: (context) => UnaDialog.alert(
        title: Text(s.tr('Abmelden?', 'Sign out?')),
        description: Text(
          s.tr(
            'Du kannst dich jederzeit wieder mit deinem Super-Konto anmelden.',
            'You can sign back in anytime with your Super account.',
          ),
        ),
        actions: [
          UnaButton.outline(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancel),
          ),
          UnaButton.destructive(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.tr('Abmelden', 'Sign out')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await Supabase.instance.client.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final s = AppStrings.of(context);
    final user = Supabase.instance.client.auth.currentUser;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.store,
        widget.themeController,
        widget.localeController,
      ]),
      builder: (context, _) {
        final prefs = widget.store.preferences;
        final profile = widget.store.profile;
        final displayName = (profile?['display_name'] as String?) ??
            (profile?['username'] as String?) ??
            user?.email?.split('@').first ??
            s.tr('Koch', 'Chef');
        final avatarUrl = profile?['avatar_url'] as String?;

        return UnaPageContainer(
          scrollable: true,
          maxWidth: 820,
          child: UnaColumn(
            gap: GapSize.xl,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              PageHeader(
                title: s.navSettings,
                subtitle: s.tr(
                  'Sprache, Erscheinungsbild, Nährwertziele und dein Super-Konto.',
                  'Language, appearance, nutrition targets, and your Super account.',
                ),
              ),

              UnaCard(
                child: Row(
                  children: [
                    UnaAvatar(
                      avatarUrl,
                      size: const Size.square(48),
                      fallback: Text(
                        displayName.isNotEmpty
                            ? displayName[0].toUpperCase()
                            : 'K',
                      ),
                    ),
                    const Gap.md(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            displayName,
                            style: theme.textTheme.large.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (user?.email != null)
                            Text(user!.email!, style: theme.textTheme.muted),
                        ],
                      ),
                    ),
                    UnaBadge.secondary(
                      child: Text(
                        s.tr('Super Synchronisiert', 'Super Synced'),
                      ),
                    ),
                  ],
                ),
              ),

              // Language card
              UnaCard(
                title: Text(s.tr('Sprache', 'Language')),
                description: Text(
                  s.tr(
                    'Wechselt Oberfläche, Zutatenkatalog, Einheiten und Datumsformate sofort.',
                    'Switches the interface, ingredient catalog, units, and date formats instantly.',
                  ),
                ),
                child: UnaSegmentedControl<String>(
                  value: widget.localeController.languageCode,
                  onChanged: widget.localeController.setLanguageCode,
                  segments: const [
                    UnaSegment(value: 'de', label: Text('Deutsch')),
                    UnaSegment(value: 'en', label: Text('English')),
                  ],
                ),
              ),

              UnaCard(
                title: Text(s.tr('Erscheinungsbild', 'Appearance')),
                description: Text(
                  s.tr(
                    'Passe Hell-/Dunkelmodus, Farbschema und Una-Designstil an.',
                    'Customize light/dark mode, color palette, and Una design style.',
                  ),
                ),
                child: UnaColumn(
                  gap: GapSize.lg,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    UnaColumn(
                      gap: GapSize.xs,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.tr('Farbmodus', 'Theme mode'),
                          style: theme.textTheme.small,
                        ),
                        UnaSegmentedControl<UnaThemeMode>(
                          value: widget.themeController.themeMode,
                          onChanged: widget.themeController.setThemeMode,
                          segments: [
                            UnaSegment(
                              value: UnaThemeMode.system,
                              label: Text(s.tr('System', 'System')),
                            ),
                            UnaSegment(
                              value: UnaThemeMode.light,
                              label: Text(s.tr('Hell', 'Light')),
                            ),
                            UnaSegment(
                              value: UnaThemeMode.dark,
                              label: Text(s.tr('Dunkel', 'Dark')),
                            ),
                          ],
                        ),
                      ],
                    ),
                    UnaColumn(
                      gap: GapSize.xs,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.tr('Farbschema', 'Color scheme'),
                          style: theme.textTheme.small,
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final scheme in ColorSchemes.values)
                              UnaChip(
                                label: Text(s.colorSchemeLabel(scheme)),
                                leading: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: scheme.of(theme.brightness).tint,
                                    borderRadius: theme.radii.full,
                                  ),
                                ),
                                selected:
                                    widget.themeController.colorScheme ==
                                        scheme,
                                onSelected: (_) => widget.themeController
                                    .setColorScheme(scheme),
                              ),
                          ],
                        ),
                      ],
                    ),
                    UnaColumn(
                      gap: GapSize.xs,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.tr('Designstil', 'Design style'),
                          style: theme.textTheme.small,
                        ),
                        UnaSegmentedControl<CookbookStylePreset>(
                          value: widget.themeController.stylePreset,
                          onChanged: widget.themeController.setStylePreset,
                          segments: [
                            for (final preset in CookbookStylePreset.values)
                              UnaSegment(
                                value: preset,
                                label: Text(s.styleLabel(preset.name)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              UnaListSection(
                header: Text(s.tr('Ernährung & Küche', 'Nutrition & Kitchen')),
                children: [
                  UnaListTile(
                    leading: const UnaIconTile(
                      icon: PhosphorIcon(PhosphorIconsRegular.flame),
                    ),
                    title: Text(
                      s.tr('Tägliches Kalorienziel', 'Daily calorie target'),
                    ),
                    value: Text('${prefs.dailyCaloriesGoal} kcal'),
                    showChevron: true,
                    onTap: _openGoalsSheet,
                  ),
                  UnaListTile(
                    leading: const UnaIconTile(
                      icon: PhosphorIcon(PhosphorIconsRegular.barbell),
                    ),
                    title: Text(
                      s.tr('Tägliche Makroziele', 'Daily macro targets'),
                    ),
                    subtitle: Text(
                      '${s.protein} ${prefs.dailyProteinGoal}g · ${s.carbs} ${prefs.dailyCarbsGoal}g · ${s.fat} ${prefs.dailyFatGoal}g',
                    ),
                    showChevron: true,
                    onTap: _openGoalsSheet,
                  ),
                ],
              ),

              UnaListSection(
                header: Text(s.tr('Konto', 'Account')),
                children: [
                  UnaListTile(
                    leading: const UnaIconTile(
                      icon: PhosphorIcon(PhosphorIconsRegular.arrowsClockwise),
                    ),
                    title: Text(s.tr('Daten jetzt synchronisieren', 'Sync data now')),
                    subtitle: Text(
                      s.tr(
                        'Rezepte, Zutaten, Wochenplan und Einkaufsliste aktualisieren',
                        'Refresh recipes, ingredients, meal plans, and shopping list',
                      ),
                    ),
                    onTap: () async {
                      await widget.store.loadAll(silent: true);
                      if (!mounted) return;
                      UnaToaster.of(this.context).show(
                        UnaToast(
                          variant: UnaToastVariant.success,
                          title: Text(
                            s.tr(
                              'Mit Supabase synchronisiert',
                              'Synced with Supabase',
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  UnaListTile(
                    leading: const UnaIconTile(
                      icon: PhosphorIcon(PhosphorIconsRegular.signOut),
                    ),
                    title: Text(s.tr('Abmelden', 'Sign out')),
                    destructive: true,
                    onTap: _signOut,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GoalField extends StatelessWidget {
  const _GoalField({
    required this.label,
    required this.value,
    required this.step,
    required this.onChanged,
  });

  final String label;
  final num? value;
  final num step;
  final ValueChanged<num?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: UnaTheme.of(context).textTheme.p)),
        SizedBox(
          width: 140,
          child: UnaNumberField(
            value: value,
            min: 10,
            max: 10000,
            step: step,
            semanticLabel: label,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
