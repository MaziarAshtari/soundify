import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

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
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary.withValues(alpha: 0.25),
            scheme.secondary.withValues(alpha: 0.25),
          ],
        ),
      ),
      child: Icon(
        Icons.music_note_rounded,
        size: iconSize ?? size * 0.42,
        color: scheme.primary,
      ),
    );

    if (url.trim().isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: CachedNetworkImage(
        imageUrl: url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (context, _) => fallback,
        errorWidget: (context, _, _) => fallback,
      ),
    );
  }
}
