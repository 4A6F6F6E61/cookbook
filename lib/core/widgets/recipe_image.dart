import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

import '../../app/l10n/app_strings.dart';

class RecipeCoverImage extends StatelessWidget {
  const RecipeCoverImage({
    required this.imageUrl,
    required this.title,
    this.borderRadius,
    this.height,
    this.fit = BoxFit.cover,
    super.key,
  });

  final String? imageUrl;
  final String title;
  final BorderRadius? borderRadius;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final s = AppStrings.of(context);
    final hasUrl = imageUrl != null && imageUrl!.trim().isNotEmpty;

    Widget content;
    if (hasUrl) {
      content = UnaRevealImage.network(
        imageUrl!,
        fit: fit,
        width: double.infinity,
        height: height,
        semanticLabel: title,
      );
    } else {
      content = Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.accent,
              scheme.muted,
            ],
          ),
        ),
        child: Center(
          child: UnaColumn(
            gap: GapSize.xs,
            mainAxisSize: MainAxisSize.min,
            children: [
              PhosphorDuotoneIcon(
                PhosphorIconsDuotone.cookingPot,
                size: 40,
                color: scheme.tint,
              ),
              Text(
                s.noPhotoYet,
                style: theme.textTheme.caption,
              ),
            ],
          ),
        ),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: content);
    }
    return content;
  }
}
