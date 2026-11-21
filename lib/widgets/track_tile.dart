import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/track.dart';
import '../providers/favorites_provider.dart';
import '../providers/player_provider.dart';
import 'add_to_playlist_sheet.dart';
import 'equalizer_bars.dart';
import 'track_artwork.dart';

class TrackTile extends ConsumerWidget {
  const TrackTile({
    super.key,
    required this.track,
    this.queueContext,
    this.onTap,
    this.trailingAction,
  });

  final Track track;
  final List<Track>? queueContext;
  final VoidCallback? onTap;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final playerState = ref.watch(playerProvider);
    final isCurrent = playerState.currentTrack?.id == track.id;
    final isFavorite = ref.watch(favoritesProvider.select((s) => s.isFavorite(track.id)));
    final radius = BorderRadius.circular(16);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: isCurrent
            ? LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  scheme.primary.withValues(alpha: isDark ? 0.17 : 0.12),
                  scheme.secondary.withValues(alpha: isDark ? 0.09 : 0.05),
                ],
              )
            : null,
        color: isCurrent
            ? null
            : (isDark
                ? Colors.white.withValues(alpha: 0.032)
                : Colors.white.withValues(alpha: 0.78)),
        border: Border.all(
          color: isCurrent
              ? scheme.primary.withValues(alpha: isDark ? 0.52 : 0.45)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.065)
                  : AppColors.lightBorder.withValues(alpha: 0.72)),
          width: isCurrent ? 1.15 : 1,
        ),
        boxShadow: isCurrent
            ? [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: isDark ? 0.16 : 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : (isDark
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          splashColor: scheme.primary.withValues(alpha: 0.12),
          highlightColor: scheme.primary.withValues(alpha: 0.06),
          onTap: onTap ??
              () {
                if (isCurrent) {
                  ref.read(playerProvider.notifier).togglePlayPause();
                } else {
                  ref.read(playerProvider.notifier).playSingle(track, contextList: queueContext);
                }
              },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: isCurrent
                            ? [
                                BoxShadow(
                                  color: scheme.primary.withValues(alpha: 0.32),
                                  blurRadius: 12,
                                ),
                              ]
                            : null,
                      ),
                      child: TrackArtwork(url: track.coverUrl, size: 54, borderRadius: 13),
                    ),
                    if (isCurrent)
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.56),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: scheme.primary.withValues(alpha: 0.65),
                            width: 1.2,
                          ),
                        ),
                        child: Center(
                          child: playerState.isBuffering
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: scheme.primary,
                                  ),
                                )
                              : EqualizerBars(
                                  isPlaying: playerState.isPlaying,
                                  barCount: 3,
                                  height: 18,
                                  barWidth: 3.4,
                                  color: scheme.primary,
                                  secondaryColor: AppColors.accentCyan,
                                ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: isCurrent ? scheme.primary : scheme.onSurface,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        track.album.isNotEmpty ? '${track.artist} • ${track.album}' : track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurface.withValues(alpha: isDark ? 0.64 : 0.6),
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: isCurrent
                        ? scheme.primary.withValues(alpha: isDark ? 0.16 : 0.12)
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.055)
                            : AppColors.lightSurfaceHigh),
                  ),
                  child: Text(
                    formatSeconds(track.duration),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isCurrent
                          ? scheme.primary
                          : scheme.onSurface.withValues(alpha: 0.62),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                _AnimatedHeartButton(
                  isFavorite: isFavorite,
                  onPressed: () async {
                    final err = await ref.read(favoritesProvider.notifier).toggle(track);
                    if (err != null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                    }
                  },
                ),
                if (trailingAction != null)
                  trailingAction!
                else
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 185),
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: scheme.onSurface.withValues(alpha: 0.64),
                    ),
                    onSelected: (value) async {
                      if (value == 'playlist') {
                        await showAddToPlaylistSheet(context, track);
                      } else if (value == 'queue') {
                        await ref.read(playerProvider.notifier).addToQueue(track);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('به صف پخش اضافه شد')),
                          );
                        }
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'playlist',
                        child: Row(
                          children: [
                            Icon(Icons.playlist_add_rounded, size: 20, color: scheme.primary),
                            const SizedBox(width: 10),
                            const Text('افزودن به پلی‌لیست'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'queue',
                        child: Row(
                          children: [
                            Icon(Icons.queue_music_rounded, size: 20, color: scheme.secondary),
                            const SizedBox(width: 10),
                            const Text('افزودن به صف پخش'),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedHeartButton extends StatefulWidget {
  const _AnimatedHeartButton({
    required this.isFavorite,
    required this.onPressed,
  });

  final bool isFavorite;
  final VoidCallback onPressed;

  @override
  State<_AnimatedHeartButton> createState() => _AnimatedHeartButtonState();
}

class _AnimatedHeartButtonState extends State<_AnimatedHeartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.32), weight: 45),
      TweenSequenceItem(tween: Tween(begin: 1.32, end: 0.92), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.92, end: 1.0), weight: 25),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void didUpdateWidget(covariant _AnimatedHeartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFavorite != widget.isFavorite) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = widget.isFavorite;

    return Tooltip(
      message: active ? 'حذف از علاقه‌مندی‌ها' : 'افزودن به علاقه‌مندی‌ها',
      child: InkResponse(
        radius: 20,
        onTap: () {
          _controller.forward(from: 0);
          widget.onPressed();
        },
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: ScaleTransition(
            scale: _scale,
            child: Icon(
              active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: active ? AppColors.accentPink : scheme.onSurface.withValues(alpha: 0.58),
              size: 21,
              shadows: active
                  ? [
                      Shadow(
                        color: AppColors.accentPink.withValues(alpha: 0.55),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
