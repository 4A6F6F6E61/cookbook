import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

class PageHeader extends StatelessWidget {
  const PageHeader({
    required this.title,
    this.subtitle,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final layout = theme.layoutTheme;
    final heading = Semantics(
      header: true,
      child: Text(title, style: theme.textTheme.h1),
    );

    if (theme.formFactor == FormFactor.mobile) {
      if (actions.isEmpty && subtitle == null) return heading;
      return UnaColumn(
        gap: GapSize.xs,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: heading),
              if (actions.isNotEmpty) ...[
                const Gap.sm(),
                UnaRow(
                  gap: GapSize.xs,
                  mainAxisSize: MainAxisSize.min,
                  children: actions,
                ),
              ],
            ],
          ),
          if (subtitle case final subtitle?)
            Text(subtitle, style: theme.textTheme.muted),
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: layout.gap(GapSize.xl),
      runSpacing: layout.gap(GapSize.md),
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading,
            if (subtitle case final subtitle?) ...[
              const Gap.xs(),
              Text(
                subtitle,
                style: theme.textTheme.p.copyWith(
                  color: theme.colorScheme.mutedForeground,
                ),
              ),
            ],
          ],
        ),
        if (actions.isNotEmpty)
          UnaRow(
            gap: GapSize.sm,
            mainAxisSize: MainAxisSize.min,
            children: actions,
          ),
      ],
    );
  }
}
