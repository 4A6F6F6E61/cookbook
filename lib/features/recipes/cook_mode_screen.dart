import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../../app/l10n/app_strings.dart';
import '../../../data/models/recipe.dart';

class CookModeScreen extends StatefulWidget {
  const CookModeScreen({
    required this.recipe,
    required this.servings,
    required this.onFinishCooking,
    super.key,
  });

  final Recipe recipe;
  final int servings;
  final Future<void> Function() onFinishCooking;

  @override
  State<CookModeScreen> createState() => _CookModeScreenState();
}

class _CookModeScreenState extends State<CookModeScreen> {
  int _stepIndex = 0;
  final Map<int, int> _remainingSeconds = {};
  final Set<int> _runningTimers = {};
  final Set<String> _checkedIngredients = {};
  Timer? _ticker;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < widget.recipe.steps.length; i++) {
      final mins = widget.recipe.steps[i].detectedTimerMinutes;
      if (mins != null && mins > 0) {
        _remainingSeconds[i] = mins * 60;
      }
    }
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _onTick() {
    if (_runningTimers.isEmpty) return;
    final completed = <int>[];
    setState(() {
      for (final idx in [..._runningTimers]) {
        final current = _remainingSeconds[idx] ?? 0;
        if (current <= 1) {
          _remainingSeconds[idx] = 0;
          _runningTimers.remove(idx);
          completed.add(idx);
        } else {
          _remainingSeconds[idx] = current - 1;
        }
      }
    });

    if (!mounted) return;
    final s = AppStrings.of(context);
    for (final idx in completed) {
      Haptics.impact(context, HapticImpact.heavy);
      UnaToaster.of(context).show(
        UnaToast(
          variant: UnaToastVariant.success,
          title: Text(
            s.tr(
              'Timer für Schritt ${idx + 1} abgelaufen!',
              'Step ${idx + 1} timer finished!',
            ),
          ),
          description: Text(
            widget.recipe.steps[idx].title.isNotEmpty
                ? widget.recipe.steps[idx].title
                : s.tr(
                    'Bereit für den nächsten Schritt.',
                    'Ready to move to the next step.',
                  ),
          ),
        ),
      );
    }
  }

  void _toggleTimer(int stepIndex, int defaultMinutes) {
    setState(() {
      if (_runningTimers.contains(stepIndex)) {
        _runningTimers.remove(stepIndex);
      } else {
        if ((_remainingSeconds[stepIndex] ?? 0) <= 0) {
          _remainingSeconds[stepIndex] = defaultMinutes * 60;
        }
        _runningTimers.add(stepIndex);
      }
    });
  }

  void _resetTimer(int stepIndex, int defaultMinutes) {
    setState(() {
      _runningTimers.remove(stepIndex);
      _remainingSeconds[stepIndex] = defaultMinutes * 60;
    });
  }

  String _formatClock(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  void _showIngredientsSheet() {
    final s = AppStrings.of(context);
    final scale = widget.servings /
        (widget.recipe.servings > 0 ? widget.recipe.servings : 1);
    showUnaSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => UnaSheet(
          title: Text('${s.navIngredients} (${widget.servings} ${s.servings})'),
          detents: const [UnaSheetDetent.medium, UnaSheetDetent.large],
          child: UnaListSection(
            children: [
              for (final item in widget.recipe.ingredients)
                UnaCheckboxListTile(
                  title: Text(item.localizedName(isGerman: s.isDe)),
                  subtitle: item.notes.isNotEmpty ? Text(item.notes) : null,
                  secondary: Text(
                    item.formatQuantity(scale: scale, strings: s),
                    style: UnaTheme.of(context).textTheme.small.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  value: _checkedIngredients.contains(item.id),
                  onChanged: (checked) {
                    setSheetState(() {
                      if (checked == true) {
                        _checkedIngredients.add(item.id);
                      } else {
                        _checkedIngredients.remove(item.id);
                      }
                    });
                    setState(() {});
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _finish() async {
    setState(() => _finishing = true);
    try {
      await widget.onFinishCooking();
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _finishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final s = AppStrings.of(context);
    final steps = widget.recipe.steps;

    if (steps.isEmpty) {
      return UnaScaffold(
        appBar: UnaAppBar(title: Text(widget.recipe.title)),
        body: UnaPageContainer(
          child: UnaEmpty(
            icon: const PhosphorIcon(PhosphorIconsRegular.listNumbers),
            title: Text(
              s.tr('Noch keine Kochschritte', 'No steps to cook yet'),
            ),
            description: Text(
              s.tr(
                'Füge Zubereitungsschritte hinzu, um den Schritt-für-Schritt-Kochmodus zu nutzen.',
                'Add cooking instructions to this recipe to use step-by-step Cook Mode.',
              ),
            ),
            actions: [
              UnaButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(s.tr('Zurück zum Rezept', 'Back to recipe')),
              ),
            ],
          ),
        ),
      );
    }

    final currentStep = steps[_stepIndex];
    final progress = (_stepIndex + 1) / steps.length;
    final timerMins = currentStep.detectedTimerMinutes;
    final remaining = _remainingSeconds[_stepIndex] ?? ((timerMins ?? 0) * 60);
    final isRunning = _runningTimers.contains(_stepIndex);

    return UnaScaffold(
      appBar: UnaAppBar(
        title: Text(widget.recipe.title),
        actions: [
          UnaButton(
            leading: const PhosphorIcon(PhosphorIconsRegular.listChecks),
            onPressed: _showIngredientsSheet,
            child: Text(s.navIngredients),
          ),
        ],
      ),
      footer: SafeArea(
        top: false,
        child: UnaPadding.all(
          4,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: UnaRow(
                gap: GapSize.md,
                children: [
                  Expanded(
                    child: UnaButton.outline(
                      expands: true,
                      leading:
                          const PhosphorIcon(PhosphorIconsRegular.arrowLeft),
                      onPressed: _stepIndex > 0
                          ? () => setState(() => _stepIndex--)
                          : null,
                      child: Text(s.tr('Zurück', 'Previous')),
                    ),
                  ),
                  Expanded(
                    child: _stepIndex < steps.length - 1
                        ? UnaButton(
                            expands: true,
                            trailing: const PhosphorIcon(
                              PhosphorIconsRegular.arrowRight,
                            ),
                            onPressed: () {
                              Haptics.selection(context);
                              setState(() => _stepIndex++);
                            },
                            child: Text(s.tr('Nächster Schritt', 'Next step')),
                          )
                        : UnaButton(
                            expands: true,
                            loading: _finishing,
                            leading: const PhosphorIcon(
                              PhosphorIconsRegular.checkCircle,
                            ),
                            onPressed: _finishing ? null : _finish,
                            child: Text(
                              s.tr('Abschließen & loggen', 'Finish & Log'),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: UnaPageContainer(
        scrollable: true,
        maxWidth: 720,
        child: UnaColumn(
          gap: GapSize.xl,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            UnaColumn(
              gap: GapSize.sm,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      s.tr(
                        'Schritt ${_stepIndex + 1} von ${steps.length}',
                        'Step ${_stepIndex + 1} of ${steps.length}',
                      ),
                      style: theme.textTheme.small.copyWith(
                        color: scheme.tint,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_runningTimers.isNotEmpty)
                      UnaBadge(
                        child: Text(
                          s.tr(
                            '${_runningTimers.length} Timer aktiv',
                            '${_runningTimers.length} timer${_runningTimers.length == 1 ? '' : 's'} active',
                          ),
                        ),
                      ),
                  ],
                ),
                UnaProgressBar(value: progress),
              ],
            ),
            UnaCard(
              style: UnaCardTheme(
                padding: EdgeInsets.all(theme.layoutTheme.gap(GapSize.xl)),
              ),
              child: UnaColumn(
                gap: GapSize.lg,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (currentStep.title.isNotEmpty)
                    Text(currentStep.title, style: theme.textTheme.h2),
                  Text(
                    currentStep.instruction,
                    style: theme.textTheme.h4.copyWith(
                      fontWeight: FontWeight.w400,
                      height: 1.55,
                      color: scheme.foreground,
                    ),
                  ),
                  if (timerMins != null && timerMins > 0) ...[
                    const UnaDivider(margin: EdgeInsets.zero),
                    Row(
                      children: [
                        UnaIconTile(
                          backgroundColor:
                              isRunning ? scheme.accent : scheme.muted,
                          foregroundColor: isRunning
                              ? scheme.tint
                              : scheme.mutedForeground,
                          icon: const PhosphorIcon(PhosphorIconsRegular.timer),
                        ),
                        const Gap.md(),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatClock(remaining),
                                style: theme.textTheme.h2.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              Text(
                                isRunning
                                    ? s.tr('Timer läuft', 'Timer running')
                                    : s.tr(
                                        '$timerMins Min. Timer für diesen Schritt',
                                        '$timerMins min timer for this step',
                                      ),
                                style: theme.textTheme.caption,
                              ),
                            ],
                          ),
                        ),
                        UnaRow(
                          gap: GapSize.sm,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            UnaButton(
                              leading: PhosphorIcon(
                                isRunning
                                    ? PhosphorIconsFill.pause
                                    : PhosphorIconsFill.play,
                              ),
                              onPressed: () =>
                                  _toggleTimer(_stepIndex, timerMins),
                              child: Text(
                                isRunning
                                    ? s.tr('Pause', 'Pause')
                                    : s.tr('Start', 'Start'),
                              ),
                            ),
                            UnaIconButton.outline(
                              icon: const PhosphorIcon(
                                PhosphorIconsRegular.arrowCounterClockwise,
                              ),
                              semanticLabel:
                                  s.tr('Timer zurücksetzen', 'Reset timer'),
                              onPressed: () =>
                                  _resetTimer(_stepIndex, timerMins),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            UnaColumn(
              gap: GapSize.sm,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  s.tr('Alle Schritte', 'All steps'),
                  style: theme.textTheme.muted,
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < steps.length; i++)
                      UnaChip(
                        label: Text(
                          steps[i].title.isNotEmpty
                              ? '${i + 1}. ${steps[i].title}'
                              : s.tr('Schritt ${i + 1}', 'Step ${i + 1}'),
                        ),
                        selected: i == _stepIndex,
                        leading: _runningTimers.contains(i)
                            ? const PhosphorIcon(PhosphorIconsFill.timer)
                            : null,
                        onSelected: (_) => setState(() => _stepIndex = i),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
