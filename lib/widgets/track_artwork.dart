import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class TrackArtwork extends StatelessWidget {
  const TrackArtwork({
    super.key,
    required this.url,
    required this.size,
    this.borderRadius = 12,
    this.iconSize,
  });

  final String url;
  final double size;
  final double borderRadius;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);
    final resolvedIconSize = iconSize ?? size * 0.42;

    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color(0xFF19233D),
                  Color.lerp(AppColors.darkSurface, scheme.primary, 0.18)!,
                  Color.lerp(AppColors.darkSurface, scheme.secondary, 0.24)!,
                ]
              : [
                  Color.lerp(Colors.white, scheme.primary, 0.14)!,
                  Color.lerp(const Color(0xFFF1F5F9), scheme.secondary, 0.16)!,
                ],
        ),
      ),
      child: Center(
        child: Container(
          width: (resolvedIconSize * 1.65).clamp(24.0, size * 0.72),
          height: (resolvedIconSize * 1.65).clamp(24.0, size * 0.72),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                scheme.primary.withValues(alpha: isDark ? 0.3 : 0.2),
                scheme.secondary.withValues(alpha: isDark ? 0.12 : 0.08),
                Colors.transparent,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(alpha: isDark ? 0.25 : 0.12),
                blurRadius: size * 0.22,
              ),
            ],
          ),
          child: Icon(
            Icons.music_note_rounded,
            size: resolvedIconSize,
            color: scheme.primary,
          ),
        ),
      ),
    );

    final content = url.trim().isEmpty
        ? fallback
        : CachedNetworkImage(
            imageUrl: url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            fadeInDuration: const Duration(milliseconds: 260),
            fadeOutDuration: const Duration(milliseconds: 160),
            placeholder: (context, _) => fallback,
            errorWidget: (context, _, _) => fallback,
          );

    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            content,
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: isDark ? 0.14 : 0.24),
                      Colors.transparent,
                      Colors.black.withValues(alpha: isDark ? 0.12 : 0.04),
                    ],
                    stops: const [0.0, 0.42, 1.0],
                  ),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.13)
                        : Colors.black.withValues(alpha: 0.07),
                    width: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
