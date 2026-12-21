import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:una/una.dart';

import '../../../app/theme/theme_controller.dart';
import '../../../core/widgets/page_header.dart';
import '../../../data/models/user_preferences.dart';
import '../../../data/state/cookbook_store.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.store,
    required this.themeController,
    super.key,
  });

  final CookbookStore store;
  final ThemeController themeController;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _savingGoals = false;

  Future<void> _openGoalsSheet() async {
    final current = widget.store.preferences;
    num? calories = current.dailyCaloriesGoal;
    num? protein = current.dailyProteinGoal;
    num? carbs = current.dailyCarbsGoal;
    num? fat = current.dailyFatGoal;

    await showUnaSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheetState) => UnaSheet(
          title: const Text('Daily Nutrition Goals'),
          description: const Text(
            'Used in your weekly Meal Plan to track daily progress.',
          ),
          actions: [
            UnaButton.outline(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            UnaButton(
              loading: _savingGoals,
              onPressed: () async {
                setState(() => _savingGoals = true);
                try {
                  await widget.store.updatePreferences(
                    UserPreferences(
                      dailyCaloriesGoal: (calories ?? 2200).round().clamp(500, 10000),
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
                    const UnaToast(
                      variant: UnaToastVariant.success,
                      title: Text('Nutrition goals saved'),
                    ),
                  );
                } finally {
                  if (mounted) setState(() => _savingGoals = false);
                }
              },
              child: const Text('Save'),
            ),
          ],
          child: UnaColumn(
            gap: GapSize.md,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _GoalField(
                label: 'Daily calories (kcal)',
                value: calories,
                step: 50,
                onChanged: (v) => setSheetState(() => calories = v),
              ),
              _GoalField(
                label: 'Daily protein (g)',
                value: protein,
                step: 5,
                onChanged: (v) => setSheetState(() => protein = v),
              ),
              _GoalField(
                label: 'Daily carbs (g)',
                value: carbs,
                step: 10,
                onChanged: (v) => setSheetState(() => carbs = v),
              ),
              _GoalField(
                label: 'Daily fat (g)',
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
    final confirmed = await showUnaDialog<bool>(
      context: context,
      builder: (context) => UnaDialog.alert(
        title: const Text('Sign out?'),
        description: const Text('You can sign back in anytime with your Super account.'),
        actions: [
          UnaButton.outline(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          UnaButton.destructive(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sign out'),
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
    final user = Supabase.instance.client.auth.currentUser;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, widget.themeController]),
      builder: (context, _) {
        final prefs = widget.store.preferences;
        final profile = widget.store.profile;
        final displayName = (profile?['display_name'] as String?) ??
            (profile?['username'] as String?) ??
            user?.email?.split('@').first ??
            'Chef';
        final avatarUrl = profile?['avatar_url'] as String?;

        return UnaPageContainer(
          scrollable: true,
          maxWidth: 820,
          child: UnaColumn(
            gap: GapSize.xl,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const PageHeader(
                title: 'Settings',
                subtitle: 'Appearance, nutrition targets, and your Super account.',
              ),

              // Account card
              UnaCard(
                child: Row(
                  children: [
                    UnaAvatar(
                      avatarUrl,
                      size: const Size.square(48),
                      fallback: Text(
                        displayName.isNotEmpty
                            ? displayName[0].toUpperCase()
                            : 'C',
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
                    const UnaBadge.secondary(child: Text('Super Synced')),
                  ],
                ),
              ),

              // Appearance section
              UnaCard(
                title: const Text('Appearance'),
                description: const Text(
                  'Customize light/dark mode, color palette, and Una design style.',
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
                        Text('Theme mode', style: theme.textTheme.small),
                        UnaSegmentedControl<UnaThemeMode>(
                          value: widget.themeController.themeMode,
                          onChanged: widget.themeController.setThemeMode,
                          segments: const [
                            UnaSegment(
                              value: UnaThemeMode.system,
                              label: Text('System'),
                            ),
                            UnaSegment(
                              value: UnaThemeMode.light,
                              label: Text('Light'),
                            ),
                            UnaSegment(
                              value: UnaThemeMode.dark,
                              label: Text('Dark'),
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
                        Text('Color scheme', style: theme.textTheme.small),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final scheme in ColorSchemes.values)
                              UnaChip(
                                label: Text(scheme.label),
                                leading: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: scheme
                                        .of(theme.brightness)
                                        .tint,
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
                        Text('Design style', style: theme.textTheme.small),
                        UnaSegmentedControl<CookbookStylePreset>(
                          value: widget.themeController.stylePreset,
                          onChanged: widget.themeController.setStylePreset,
                          segments: [
                            for (final preset in CookbookStylePreset.values)
                              UnaSegment(
                                value: preset,
                                label: Text(preset.label),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Nutrition goals
              UnaListSection(
                header: const Text('Nutrition & Kitchen'),
                children: [
                  UnaListTile(
                    leading: const UnaIconTile(
                      icon: PhosphorIcon(PhosphorIconsRegular.flame),
                    ),
                    title: const Text('Daily calorie target'),
                    value: Text('${prefs.dailyCaloriesGoal} kcal'),
                    showChevron: true,
                    onTap: _openGoalsSheet,
                  ),
                  UnaListTile(
                    leading: const UnaIconTile(
                      icon: PhosphorIcon(PhosphorIconsRegular.barbell),
                    ),
                    title: const Text('Daily macro targets'),
                    subtitle: Text(
                      'Protein ${prefs.dailyProteinGoal}g · Carbs ${prefs.dailyCarbsGoal}g · Fat ${prefs.dailyFatGoal}g',
                    ),
                    showChevron: true,
                    onTap: _openGoalsSheet,
                  ),
                ],
              ),

              // Account actions
              UnaListSection(
                header: const Text('Account'),
                children: [
                  UnaListTile(
                    leading: const UnaIconTile(
                      icon: PhosphorIcon(PhosphorIconsRegular.arrowsClockwise),
                    ),
                    title: const Text('Sync data now'),
                    subtitle: const Text(
                      'Refresh recipes, ingredients, meal plans, and shopping list',
                    ),
                    onTap: () async {
                      await widget.store.loadAll(silent: true);
                      if (!mounted) return;
                      UnaToaster.of(this.context).show(
                        const UnaToast(
                          variant: UnaToastVariant.success,
                          title: Text('Synced with Supabase'),
                        ),
                      );
                    },
                  ),
                  UnaListTile(
                    leading: const UnaIconTile(
                      icon: PhosphorIcon(PhosphorIconsRegular.signOut),
                    ),
                    title: const Text('Sign out'),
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
