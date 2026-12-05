import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/player/fullscreen_player_screen.dart';
import '../providers/player_provider.dart';
import 'equalizer_bars.dart';
import 'premium_ui.dart';
import 'track_artwork.dart';

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerProvider);
    final track = state.currentTrack;
    if (track == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(22);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.12),
              blurRadius: 26,
              offset: const Offset(0, 10),
            ),
            if (state.isPlaying)
              BoxShadow(
                color: scheme.primary.withValues(alpha: isDark ? 0.18 : 0.14),
                blurRadius: 22,
                spreadRadius: -2,
                offset: const Offset(0, 6),
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              if (track.hasCover)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: isDark ? 0.24 : 0.12,
                      child: CachedNetworkImage(
                        imageUrl: track.coverUrl,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: isDark
                          ? [
                              const Color(0xD919233B),
                              const Color(0xE00E1424),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.9),
                              const Color(0xEBF1F6FD),
                            ],
                    ),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : AppColors.lightBorder.withValues(alpha: 0.95),
                      width: 1,
                    ),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: radius,
                      splashColor: scheme.primary.withValues(alpha: 0.12),
                      onTap: () {
                        Navigator.of(context).push(
                          PageRouteBuilder<void>(
                            transitionDuration: const Duration(milliseconds: 340),
                            reverseTransitionDuration: const Duration(milliseconds: 280),
                            pageBuilder: (_, animation, _) => const FullscreenPlayerScreen(),
                            transitionsBuilder: (_, animation, _, child) {
                              final curved = CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutCubic,
                                reverseCurve: Curves.easeInCubic,
                              );
                              return FadeTransition(
                                opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
                                child: SlideTransition(
                                  position: Tween(
                                    begin: const Offset(0, 0.24),
                                    end: Offset.zero,
                                  ).animate(curved),
                                  child: child,
                                ),
                              );
                            },
                          ),
                        );
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
                            child: Row(
                              children: [
                                TrackArtwork(
                                  url: track.coverUrl,
                                  size: 46,
                                  borderRadius: 13,
                                ),
                                const SizedBox(width: 11),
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
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: scheme.onSurface,
                                          height: 1.25,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        children: [
                                          if (state.isPlaying) ...[
                                            EqualizerBars(
                                              isPlaying: true,
                                              barCount: 3,
                                              height: 10,
                                              barWidth: 2,
                                              spacing: 1.5,
                                              color: scheme.primary,
                                              secondaryColor: AppColors.accentCyan,
                                            ),
                                            const SizedBox(width: 6),
                                          ],
                                          Expanded(
                                            child: Text(
                                              track.artist,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: scheme.onSurface.withValues(alpha: 0.66),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                PressScale(
                                  scale: 0.9,
                                  onTap: state.isBuffering
                                      ? null
                                      : () => ref.read(playerProvider.notifier).togglePlayPause(),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        begin: Alignment.topRight,
                                        end: Alignment.bottomLeft,
                                        colors: isDark
                                            ? const [AppColors.primaryDark, AppColors.accentCyan]
                                            : const [AppColors.primaryLight, Color(0xFF0891B2)],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: scheme.primary.withValues(alpha: 0.38),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: state.isBuffering
                                          ? SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: isDark
                                                    ? const Color(0xFF031C13)
                                                    : Colors.white,
                                              ),
                                            )
                                          : AnimatedSwitcher(
                                              duration: const Duration(milliseconds: 180),
                                              transitionBuilder: (child, anim) =>
                                                  ScaleTransition(scale: anim, child: child),
                                              child: Icon(
                                                state.isPlaying
                                                    ? Icons.pause_rounded
                                                    : Icons.play_arrow_rounded,
                                                key: ValueKey(state.isPlaying),
                                                size: 24,
                                                color: isDark
                                                    ? const Color(0xFF031C13)
                                                    : Colors.white,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Material(
                                  type: MaterialType.transparency,
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: state.hasNext
                                        ? () => ref.read(playerProvider.notifier).next()
                                        : null,
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isDark
                                            ? Colors.white.withValues(alpha: 0.08)
                                            : const Color(0xFF0F172A).withValues(alpha: 0.05),
                                      ),
                                      child: Icon(
                                        Icons.skip_next_rounded,
                                        size: 22,
                                        color: state.hasNext
                                            ? scheme.onSurface
                                            : scheme.onSurface.withValues(alpha: 0.28),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  tooltip: 'بستن پخش',
                                  onPressed: () => ref.read(playerProvider.notifier).stop(),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                                  style: IconButton.styleFrom(
                                    backgroundColor: isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : const Color(0xFF0F172A).withValues(alpha: 0.05),
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 19,
                                    color: scheme.onSurface.withValues(alpha: 0.72),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _GlowingProgressBar(
                            progress: state.progress,
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlowingProgressBar extends StatelessWidget {
  const _GlowingProgressBar({
    required this.progress,
    required this.isDark,
  });

  final double progress;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final colors = isDark
        ? const [AppColors.primaryDark, AppColors.accentCyan]
        : const [AppColors.primaryLight, AppColors.secondaryLight];

    return Container(
      height: 3,
      width: double.infinity,
      color: isDark
          ? Colors.white.withValues(alpha: 0.08)
          : const Color(0xFF0F172A).withValues(alpha: 0.07),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: clamped,
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors),
              boxShadow: [
                BoxShadow(
                  color: colors.first.withValues(alpha: 0.65),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
