import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../nutrition/nutrition_calculator.dart';

class NutritionSummaryCard extends StatelessWidget {
  const NutritionSummaryCard({
    required this.nutrition,
    this.title = 'Nutrition per serving',
    this.subtitle,
    this.isEstimating = false,
    this.onEstimateMissing,
    super.key,
  });

  final NutritionSummary nutrition;
  final String title;
  final String? subtitle;
  final bool isEstimating;
  final VoidCallback? onEstimateMissing;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;

    final proteinKcal = nutrition.protein * 4;
    final carbsKcal = nutrition.carbs * 4;
    final fatKcal = nutrition.fat * 9;

    final segments = [
      UnaChartSegment(
        label: 'Protein (${nutrition.protein.round()}g)',
        value: proteinKcal > 0 ? proteinKcal : 0.1,
      ),
      UnaChartSegment(
        label: 'Carbs (${nutrition.carbs.round()}g)',
        value: carbsKcal > 0 ? carbsKcal : 0.1,
      ),
      UnaChartSegment(
        label: 'Fat (${nutrition.fat.round()}g)',
        value: fatKcal > 0 ? fatKcal : 0.1,
      ),
    ];

    final coverageText = subtitle ??
        (nutrition.totalIngredients == 0
            ? 'Add ingredients to calculate macros automatically.'
            : '${nutrition.matchedIngredients} of ${nutrition.totalIngredients} ingredients matched');

    return UnaCard(
      title: Text(title),
      description: Text(coverageText),
      action: (nutrition.missingCount > 0 && onEstimateMissing != null)
          ? UnaButton.outline(
              size: UnaButtonSize.sm,
              loading: isEstimating,
              leading: const PhosphorIcon(PhosphorIconsRegular.sparkle),
              onPressed: isEstimating ? null : onEstimateMissing,
              child: Text('Estimate (${nutrition.missingCount})'),
            )
          : null,
      child: !nutrition.hasData
          ? UnaEmpty(
              icon: const PhosphorIcon(PhosphorIconsRegular.chartPieSlice),
              title: const Text('No nutrition data yet'),
              description: const Text(
                'Link ingredients from the catalog or use smart estimation to calculate calories and macros.',
              ),
              actions: [
                if (onEstimateMissing != null && nutrition.totalIngredients > 0)
                  UnaButton(
                    loading: isEstimating,
                    leading: const PhosphorIcon(PhosphorIconsRegular.sparkle),
                    onPressed: isEstimating ? null : onEstimateMissing,
                    child: const Text('Smart Estimate Macros'),
                  ),
              ],
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 420;
                final donut = SizedBox(
                  height: 196,
                  width: compact ? double.infinity : 196,
                  child: UnaDonutChart(
                    segments: segments,
                    semanticLabel: 'Macro breakdown chart',
                    center: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${nutrition.calories.round()}',
                            style: theme.textTheme.h3,
                          ),
                          Text('kcal', style: theme.textTheme.caption),
                        ],
                      ),
                    ),
                  ),
                );

                final stats = UnaColumn(
                  gap: GapSize.md,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    UnaRow(
                      gap: GapSize.sm,
                      children: [
                        Expanded(
                          child: _MacroPill(
                            label: 'Protein',
                            value: '${nutrition.protein.round()}g',
                            accentColor: scheme.chart1,
                          ),
                        ),
                        Expanded(
                          child: _MacroPill(
                            label: 'Carbs',
                            value: '${nutrition.carbs.round()}g',
                            accentColor: scheme.chart2,
                          ),
                        ),
                      ],
                    ),
                    UnaRow(
                      gap: GapSize.sm,
                      children: [
                        Expanded(
                          child: _MacroPill(
                            label: 'Fat',
                            value: '${nutrition.fat.round()}g',
                            accentColor: scheme.chart3,
                          ),
                        ),
                        Expanded(
                          child: _MacroPill(
                            label: 'Fiber',
                            value: '${nutrition.fiber.round()}g',
                            accentColor: scheme.tint,
                          ),
                        ),
                      ],
                    ),
                    UnaChartLegend(entries: segments),
                  ],
                );

                if (compact) {
                  return UnaColumn(
                    gap: GapSize.lg,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [donut, stats],
                  );
                }

                return UnaRow(
                  gap: GapSize.xl,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    donut,
                    Expanded(child: stats),
                  ],
                );
              },
            ),
    );
  }
}

class _MacroPill extends StatelessWidget {
  const _MacroPill({
    required this.label,
    required this.value,
    required this.accentColor,
  });

  final String label;
  final String value;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.muted,
        borderRadius: theme.radii.md,
      ),
      child: UnaPadding.symmetric(
        horizontal: 3,
        vertical: 2,
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: theme.radii.full,
              ),
            ),
            const Gap.sm(),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              value,
              style: theme.textTheme.small.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
