import 'dart:math' as math;
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/player_provider.dart';
import '../../widgets/add_to_playlist_sheet.dart';
import '../../widgets/equalizer_bars.dart';
import '../../widgets/premium_ui.dart';
import '../../widgets/track_artwork.dart';

enum _EqPreset {
  balanced('بالانس', 0.92),
  bassBoost('باس قوی', 1.15),
  acoustic('آکوستیک', 0.78),
  club('کلاب', 1.25);

  const _EqPreset(this.label, this.factor);

  final String label;
  final double factor;
}

class FullscreenPlayerScreen extends ConsumerStatefulWidget {
  const FullscreenPlayerScreen({super.key});

  @override
  ConsumerState<FullscreenPlayerScreen> createState() => _FullscreenPlayerScreenState();
}

class _FullscreenPlayerScreenState extends ConsumerState<FullscreenPlayerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _auraController;
  double? _dragSeconds;
  _EqPreset _preset = _EqPreset.balanced;
  bool _heartPop = false;

  @override
  void initState() {
    super.initState();
    _auraController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    if (ref.read(playerProvider).isPlaying) {
      _auraController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _auraController.dispose();
    super.dispose();
  }

  void _triggerHeartBounce() {
    setState(() => _heartPop = true);
    Future<void>.delayed(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _heartPop = false);
    });
  }

  void _showQueueSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.56),
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final state = ref.watch(playerProvider);
          final scheme = Theme.of(context).colorScheme;
          final isDark = Theme.of(context).brightness == Brightness.dark;

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.62,
            maxChildSize: 0.9,
            minChildSize: 0.36,
            builder: (context, scrollController) => ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? [
                              AppColors.darkSurfaceHigh.withValues(alpha: 0.90),
                              AppColors.darkBg.withValues(alpha: 0.96),
                            ]
                          : [
                              AppColors.lightSurface.withValues(alpha: 0.94),
                              AppColors.lightBg.withValues(alpha: 0.97),
                            ],
                    ),
                    border: Border(
                      top: BorderSide(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.14)
                            : AppColors.lightBorder.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            margin: const EdgeInsets.only(top: 10, bottom: 12),
                            width: 42,
                            height: 4.5,
                            decoration: BoxDecoration(
                              color: scheme.onSurface.withValues(alpha: 0.24),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 2, 20, 14),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  gradient: LinearGradient(
                                    colors: [
                                      scheme.primary.withValues(alpha: 0.24),
                                      scheme.secondary.withValues(alpha: 0.22),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: scheme.primary.withValues(alpha: 0.32),
                                  ),
                                ),
                                child: Icon(
                                  Icons.queue_music_rounded,
                                  color: scheme.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'صف پخش',
                                      style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      'برای تغییر قطعه روی هر آهنگ لمس کنید',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: scheme.onSurface.withValues(alpha: 0.56),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                decoration: BoxDecoration(
                                  color: scheme.primary.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: scheme.primary.withValues(alpha: 0.28),
                                  ),
                                ),
                                child: Text(
                                  '${formatCount(state.queue.length)} قطعه',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          height: 1,
                          color: scheme.onSurface.withValues(alpha: 0.08),
                        ),
                        Expanded(
                          child: ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                            itemCount: state.queue.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final item = state.queue[index];
                              final active = index == state.currentIndex;
                              return PressScale(
                                scale: 0.98,
                                onTap: () {
                                  ref.read(playerProvider.notifier).skipToIndex(index);
                                  Navigator.of(context).pop();
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 240),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    gradient: active
                                        ? LinearGradient(
                                            begin: Alignment.topRight,
                                            end: Alignment.bottomLeft,
                                            colors: [
                                              scheme.primary.withValues(alpha: isDark ? 0.18 : 0.12),
                                              scheme.secondary.withValues(alpha: isDark ? 0.12 : 0.07),
                                            ],
                                          )
                                        : null,
                                    color: active
                                        ? null
                                        : scheme.onSurface.withValues(alpha: isDark ? 0.04 : 0.03),
                                    border: Border.all(
                                      color: active
                                          ? scheme.primary.withValues(alpha: 0.5)
                                          : scheme.onSurface.withValues(alpha: 0.07),
                                    ),
                                    boxShadow: active
                                        ? [
                                            BoxShadow(
                                              color: scheme.primary.withValues(alpha: isDark ? 0.18 : 0.10),
                                              blurRadius: 16,
                                              offset: const Offset(0, 6),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Row(
                                    children: [
                                      TrackArtwork(url: item.coverUrl, size: 48, borderRadius: 12),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                                                color: active ? scheme.primary : scheme.onSurface,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              item.artist,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: scheme.onSurface.withValues(alpha: 0.64),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      if (active)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                          decoration: BoxDecoration(
                                            color: scheme.primary.withValues(alpha: 0.14),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: EqualizerBars(
                                            isPlaying: state.isPlaying,
                                            barCount: 4,
                                            height: 16,
                                            barWidth: 3,
                                            spacing: 2.5,
                                          ),
                                        )
                                      else
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: scheme.onSurface.withValues(alpha: 0.06),
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            formatSeconds(item.duration),
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontFeatures: const [FontFeature.tabularFigures()],
                                              color: scheme.onSurface.withValues(alpha: 0.62),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(playerProvider.select((s) => s.isPlaying), (prev, next) {
      if (next) {
        if (!_auraController.isAnimating) {
          _auraController.repeat(reverse: true);
        }
      } else {
        _auraController.animateTo(
          0,
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
        );
      }
    });

    final state = ref.watch(playerProvider);
    final track = state.currentTrack;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (track == null) {
      return Scaffold(
        body: AmbientBackground(
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      _FrostedCircleButton(
                        tooltip: 'بستن',
                        icon: Icons.keyboard_arrow_down_rounded,
                        iconSize: 28,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Expanded(
                        child: Text(
                          'پخش‌کننده',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 44),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    scheme.primary.withValues(alpha: 0.24),
                                    scheme.secondary.withValues(alpha: 0.24),
                                  ],
                                ),
                              ),
                              child: Icon(
                                Icons.music_note_rounded,
                                size: 34,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'آهنگی برای پخش انتخاب نشده است',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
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

    final isFavorite = ref.watch(favoritesProvider.select((s) => s.isFavorite(track.id)));
    final totalDuration = state.effectiveDuration;
    final maxSeconds = totalDuration.inMilliseconds > 0 ? totalDuration.inMilliseconds / 1000.0 : 1.0;
    final currentSeconds = (_dragSeconds ?? (state.position.inMilliseconds / 1000.0)).clamp(0.0, maxSeconds);
    final bufferedSeconds = (state.bufferedPosition.inMilliseconds / 1000.0).clamp(0.0, maxSeconds);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final isCompactHeight = screenHeight < 760;

    return Scaffold(
      body: AmbientBackground(
        accentColor: scheme.primary,
        secondaryColor: scheme.secondary,
        intensity: track.hasCover ? 0.72 : 1.0,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (track.hasCover)
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRect(
                    child: Transform.scale(
                      scale: 1.24,
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 46, sigmaY: 46),
                        child: Opacity(
                          opacity: isDark ? 0.34 : 0.22,
                          child: CachedNetworkImage(
                            imageUrl: track.coverUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => const SizedBox.shrink(),
                            errorWidget: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.36, 0.74, 1.0],
                      colors: isDark
                          ? [
                              AppColors.darkBg.withValues(alpha: 0.40),
                              AppColors.secondaryDark.withValues(alpha: 0.14),
                              AppColors.darkBg.withValues(alpha: 0.84),
                              AppColors.darkBg.withValues(alpha: 0.97),
                            ]
                          : [
                              AppColors.lightBg.withValues(alpha: 0.32),
                              AppColors.lightBg.withValues(alpha: 0.66),
                              AppColors.lightBg.withValues(alpha: 0.91),
                              AppColors.lightBg.withValues(alpha: 0.98),
                            ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Row(
                      children: [
                        _FrostedCircleButton(
                          tooltip: 'بازگشت',
                          icon: Icons.keyboard_arrow_down_rounded,
                          iconSize: 28,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.06),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: scheme.onSurface.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AnimatedBuilder(
                                      animation: _auraController,
                                      builder: (context, _) {
                                        final glow = state.isPlaying ? (0.45 + _auraController.value * 0.55) : 0.35;
                                        return Container(
                                          width: 6.5,
                                          height: 6.5,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: state.isPlaying
                                                ? scheme.primary
                                                : scheme.onSurface.withValues(alpha: 0.45),
                                            boxShadow: state.isPlaying
                                                ? [
                                                    BoxShadow(
                                                      color: scheme.primary.withValues(alpha: glow),
                                                      blurRadius: 8,
                                                      spreadRadius: 1,
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'در حال پخش',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onSurface.withValues(alpha: 0.78),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (track.album.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  track.album,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        _FrostedCircleButton(
                          tooltip: 'صف پخش',
                          icon: Icons.queue_music_rounded,
                          iconSize: 22,
                          badgeCount: state.queue.length > 1 ? state.queue.length : null,
                          onTap: () => _showQueueSheet(context),
                        ),
                      ],
                    ),
                  ),
                  if (state.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 2),
                      child: GlassCard(
                        borderRadius: 16,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        color: AppColors.danger.withValues(alpha: isDark ? 0.18 : 0.10),
                        borderColor: AppColors.danger.withValues(alpha: 0.46),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, size: 19, color: AppColors.danger),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                state.errorMessage!,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                if (state.queue.isNotEmpty) {
                                  ref
                                      .read(playerProvider.notifier)
                                      .playTracks(state.queue, initialIndex: state.currentIndex);
                                } else {
                                  ref.read(playerProvider.notifier).togglePlayPause();
                                }
                              },
                              child: const Text('تلاش مجدد'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Column(
                        children: [
                          SizedBox(height: isCompactHeight ? 8 : 14),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final artSize = math
                                  .min(constraints.maxWidth * 0.84, screenHeight * (isCompactHeight ? 0.31 : 0.35))
                                  .clamp(184.0, 294.0);
                              return SizedBox(
                                width: constraints.maxWidth,
                                height: artSize + 24,
                                child: Stack(
                                  alignment: Alignment.center,
                                  clipBehavior: Clip.none,
                                  children: [
                                    AnimatedBuilder(
                                      animation: _auraController,
                                      builder: (context, _) {
                                        final pulse = state.isPlaying ? _auraController.value : 0.0;
                                        final auraSize = artSize * (0.86 + pulse * 0.14);
                                        return IgnorePointer(
                                          child: Container(
                                            width: auraSize,
                                            height: auraSize,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: RadialGradient(
                                                colors: [
                                                  scheme.primary.withValues(
                                                    alpha: isDark
                                                        ? (state.isPlaying ? 0.34 + pulse * 0.14 : 0.12)
                                                        : (state.isPlaying ? 0.24 + pulse * 0.10 : 0.08),
                                                  ),
                                                  scheme.secondary.withValues(
                                                    alpha: isDark
                                                        ? (state.isPlaying ? 0.24 + pulse * 0.10 : 0.08)
                                                        : (state.isPlaying ? 0.14 + pulse * 0.06 : 0.04),
                                                  ),
                                                  Colors.transparent,
                                                ],
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: scheme.primary.withValues(
                                                    alpha: isDark
                                                        ? (state.isPlaying ? 0.28 + pulse * 0.12 : 0.08)
                                                        : (state.isPlaying ? 0.18 + pulse * 0.08 : 0.05),
                                                  ),
                                                  blurRadius: 46 + pulse * 22,
                                                  spreadRadius: 4 + pulse * 8,
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    AnimatedScale(
                                      scale: state.isPlaying ? 1.0 : 0.93,
                                      duration: const Duration(milliseconds: 380),
                                      curve: Curves.easeOutCubic,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(30),
                                          boxShadow: [
                                            BoxShadow(
                                              color: scheme.primary.withValues(
                                                alpha: isDark
                                                    ? (state.isPlaying ? 0.28 : 0.12)
                                                    : (state.isPlaying ? 0.20 : 0.09),
                                              ),
                                              blurRadius: 34,
                                              spreadRadius: 1,
                                              offset: const Offset(0, 14),
                                            ),
                                            BoxShadow(
                                              color: scheme.secondary.withValues(
                                                alpha: isDark ? 0.20 : 0.10,
                                              ),
                                              blurRadius: 28,
                                              offset: const Offset(0, -4),
                                            ),
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: isDark ? 0.52 : 0.14,
                                              ),
                                              blurRadius: 24,
                                              offset: const Offset(0, 16),
                                            ),
                                          ],
                                        ),
                                        child: Stack(
                                          children: [
                                            TrackArtwork(
                                              url: track.coverUrl,
                                              size: artSize,
                                              borderRadius: 30,
                                              iconSize: 84,
                                            ),
                                            Positioned.fill(
                                              child: IgnorePointer(
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.circular(30),
                                                    border: Border.all(
                                                      color: Colors.white.withValues(
                                                        alpha: isDark ? 0.22 : 0.55,
                                                      ),
                                                      width: 1.2,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          SizedBox(height: isCompactHeight ? 14 : 20),
                          GlassCard(
                            borderRadius: 22,
                            blur: 16,
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(9),
                                        color: scheme.primary.withValues(alpha: 0.16),
                                      ),
                                      child: Icon(
                                        Icons.graphic_eq_rounded,
                                        size: 16,
                                        color: scheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Expanded(
                                      child: Text(
                                        'اکولایزر صوتی',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: state.isPlaying
                                            ? scheme.primary.withValues(alpha: 0.14)
                                            : scheme.onSurface.withValues(alpha: 0.07),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: state.isPlaying
                                              ? scheme.primary.withValues(alpha: 0.34)
                                              : scheme.onSurface.withValues(alpha: 0.08),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          AnimatedBuilder(
                                            animation: _auraController,
                                            builder: (context, _) {
                                              final pulse = state.isPlaying ? _auraController.value : 0.0;
                                              return Container(
                                                width: 7,
                                                height: 7,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: state.isPlaying
                                                      ? scheme.primary
                                                      : scheme.onSurface.withValues(alpha: 0.4),
                                                  boxShadow: state.isPlaying
                                                      ? [
                                                          BoxShadow(
                                                            color: scheme.primary.withValues(
                                                              alpha: 0.45 + pulse * 0.55,
                                                            ),
                                                            blurRadius: 6 + pulse * 4,
                                                            spreadRadius: 1,
                                                          ),
                                                        ]
                                                      : null,
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            state.isPlaying ? 'فعال' : 'متوقف',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: state.isPlaying
                                                  ? scheme.primary
                                                  : scheme.onSurface.withValues(alpha: 0.56),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  height: 38,
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: EqualizerBars(
                                        isPlaying: state.isPlaying,
                                        barCount: 24,
                                        height: 36,
                                        barWidth: 4.5,
                                        spacing: 4,
                                        color: scheme.primary,
                                        secondaryColor: scheme.secondary,
                                        presetFactor: _preset.factor,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 7,
                                  runSpacing: 7,
                                  alignment: WrapAlignment.center,
                                  children: _EqPreset.values.map((preset) {
                                    final selected = preset == _preset;
                                    return PressScale(
                                      scale: 0.94,
                                      onTap: () => setState(() => _preset = preset),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 220),
                                        curve: Curves.easeOutCubic,
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(999),
                                          gradient: selected
                                              ? LinearGradient(
                                                  colors: [
                                                    scheme.primary.withValues(alpha: isDark ? 0.28 : 0.18),
                                                    scheme.secondary.withValues(alpha: isDark ? 0.22 : 0.14),
                                                  ],
                                                )
                                              : null,
                                          color: selected
                                              ? null
                                              : scheme.onSurface.withValues(alpha: isDark ? 0.06 : 0.05),
                                          border: Border.all(
                                            color: selected
                                                ? scheme.primary.withValues(alpha: 0.72)
                                                : scheme.onSurface.withValues(alpha: 0.10),
                                            width: selected ? 1.2 : 1,
                                          ),
                                          boxShadow: selected
                                              ? [
                                                  BoxShadow(
                                                    color: scheme.primary.withValues(alpha: isDark ? 0.28 : 0.16),
                                                    blurRadius: 12,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: Text(
                                          preset.label,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                            color: selected
                                                ? (isDark ? Colors.white : scheme.primary)
                                                : scheme.onSurface.withValues(alpha: 0.72),
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: isCompactHeight ? 16 : 22),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      track.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        height: 1.25,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      track.artist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w500,
                                        color: scheme.onSurface.withValues(alpha: 0.70),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              PressScale(
                                scale: 0.90,
                                onTap: () async {
                                  _triggerHeartBounce();
                                  final err = await ref.read(favoritesProvider.notifier).toggle(track);
                                  if (err != null && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                                  }
                                },
                                child: Tooltip(
                                  message: isFavorite ? 'حذف از علاقه‌مندی‌ها' : 'افزودن به علاقه‌مندی‌ها',
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 240),
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isFavorite
                                          ? AppColors.danger.withValues(alpha: isDark ? 0.20 : 0.12)
                                          : scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.06),
                                      border: Border.all(
                                        color: isFavorite
                                            ? AppColors.danger.withValues(alpha: 0.56)
                                            : scheme.onSurface.withValues(alpha: 0.12),
                                      ),
                                      boxShadow: isFavorite
                                          ? [
                                              BoxShadow(
                                                color: AppColors.danger.withValues(alpha: isDark ? 0.34 : 0.18),
                                                blurRadius: 16,
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Center(
                                      child: AnimatedScale(
                                        scale: _heartPop ? 1.28 : 1.0,
                                        duration: const Duration(milliseconds: 200),
                                        curve: Curves.easeOutBack,
                                        child: AnimatedSwitcher(
                                          duration: const Duration(milliseconds: 200),
                                          child: Icon(
                                            isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                            key: ValueKey<bool>(isFavorite),
                                            color: isFavorite
                                                ? AppColors.danger
                                                : scheme.onSurface.withValues(alpha: 0.78),
                                            size: 24,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _FrostedCircleButton(
                                tooltip: 'افزودن به پلی‌لیست',
                                icon: Icons.playlist_add_rounded,
                                size: 46,
                                iconSize: 24,
                                onTap: () => showAddToPlaylistSheet(context, track),
                              ),
                            ],
                          ),
                          SizedBox(height: isCompactHeight ? 10 : 14),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Column(
                              children: [
                                SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 4.5,
                                    activeTrackColor: scheme.primary,
                                    secondaryActiveTrackColor: scheme.primary.withValues(alpha: 0.34),
                                    inactiveTrackColor: scheme.onSurface.withValues(
                                      alpha: isDark ? 0.14 : 0.12,
                                    ),
                                    thumbColor: isDark ? Colors.white : scheme.primary,
                                    overlayColor: scheme.primary.withValues(alpha: 0.22),
                                    thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 7.5,
                                      elevation: 4,
                                    ),
                                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
                                    trackShape: const RoundedRectSliderTrackShape(),
                                  ),
                                  child: Slider(
                                    value: currentSeconds,
                                    secondaryTrackValue: bufferedSeconds,
                                    min: 0,
                                    max: maxSeconds,
                                    onChanged: (value) => setState(() => _dragSeconds = value),
                                    onChangeEnd: (value) {
                                      setState(() => _dragSeconds = null);
                                      ref.read(playerProvider.notifier).seek(
                                            Duration(milliseconds: (value * 1000).round()),
                                          );
                                    },
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        formatDuration(
                                          Duration(milliseconds: (currentSeconds * 1000).round()),
                                        ),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [FontFeature.tabularFigures()],
                                          color: scheme.onSurface.withValues(alpha: 0.72),
                                        ),
                                      ),
                                      Text(
                                        formatDuration(totalDuration),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          fontFeatures: const [FontFeature.tabularFigures()],
                                          color: scheme.onSurface.withValues(alpha: 0.56),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: isCompactHeight ? 10 : 16),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _TransportModeButton(
                                  tooltip: 'پخش تصادفی',
                                  icon: Icons.shuffle_rounded,
                                  active: state.shuffleEnabled,
                                  onTap: () => ref.read(playerProvider.notifier).toggleShuffle(),
                                ),
                                _TransportSkipButton(
                                  tooltip: 'قطعه قبلی',
                                  icon: Icons.skip_previous_rounded,
                                  onTap: () => ref.read(playerProvider.notifier).previous(),
                                ),
                                AnimatedBuilder(
                                  animation: _auraController,
                                  builder: (context, child) {
                                    final pulse = state.isPlaying ? _auraController.value : 0.0;
                                    return Container(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: scheme.primary.withValues(
                                              alpha: isDark
                                                  ? (state.isPlaying ? 0.42 + pulse * 0.18 : 0.28)
                                                  : (state.isPlaying ? 0.34 + pulse * 0.14 : 0.22),
                                            ),
                                            blurRadius: 26 + pulse * 12,
                                            spreadRadius: 1 + pulse * 3,
                                            offset: const Offset(0, 6),
                                          ),
                                          BoxShadow(
                                            color: scheme.secondary.withValues(
                                              alpha: isDark ? 0.26 : 0.14,
                                            ),
                                            blurRadius: 20,
                                            offset: const Offset(0, -2),
                                          ),
                                        ],
                                      ),
                                      child: child,
                                    );
                                  },
                                  child: PressScale(
                                    scale: 0.91,
                                    onTap: () => ref.read(playerProvider.notifier).togglePlayPause(),
                                    child: Semantics(
                                      button: true,
                                      label: state.isPlaying ? 'توقف' : 'پخش',
                                      child: Container(
                                        width: 76,
                                        height: 76,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: isDark
                                                ? const [
                                                    AppColors.primaryDark,
                                                    AppColors.accentCyan,
                                                  ]
                                                : const [
                                                    AppColors.primaryLight,
                                                    AppColors.primaryDark,
                                                  ],
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withValues(alpha: isDark ? 0.35 : 0.45),
                                            width: 1.4,
                                          ),
                                        ),
                                        child: Center(
                                          child: state.isBuffering
                                              ? SizedBox(
                                                  width: 28,
                                                  height: 28,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2.8,
                                                    color: isDark ? const Color(0xFF041C14) : Colors.white,
                                                  ),
                                                )
                                              : AnimatedSwitcher(
                                                  duration: const Duration(milliseconds: 180),
                                                  transitionBuilder: (child, anim) => ScaleTransition(
                                                    scale: anim,
                                                    child: child,
                                                  ),
                                                  child: Icon(
                                                    state.isPlaying
                                                        ? Icons.pause_rounded
                                                        : Icons.play_arrow_rounded,
                                                    key: ValueKey<bool>(state.isPlaying),
                                                    size: 40,
                                                    color: isDark ? const Color(0xFF041C14) : Colors.white,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                _TransportSkipButton(
                                  tooltip: 'قطعه بعدی',
                                  icon: Icons.skip_next_rounded,
                                  onTap: state.hasNext
                                      ? () => ref.read(playerProvider.notifier).next()
                                      : null,
                                ),
                                _TransportModeButton(
                                  tooltip: 'حالت تکرار',
                                  icon: state.loopMode == LoopMode.one
                                      ? Icons.repeat_one_rounded
                                      : Icons.repeat_rounded,
                                  active: state.loopMode != LoopMode.off,
                                  onTap: () => ref.read(playerProvider.notifier).cycleLoopMode(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FrostedCircleButton extends StatelessWidget {
  const _FrostedCircleButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.iconSize = 22,
    this.badgeCount,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final int? badgeCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PressScale(
      scale: 0.91,
      onTap: onTap,
      child: Tooltip(
        message: tooltip,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.09)
                        : Colors.white.withValues(alpha: 0.78),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.16)
                          : AppColors.lightBorder.withValues(alpha: 0.9),
                    ),
                  ),
                  child: Icon(icon, size: iconSize, color: scheme.onSurface),
                ),
              ),
            ),
            if (badgeCount != null)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: scheme.primary.withValues(alpha: 0.45),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Text(
                    formatCount(badgeCount!),
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimary,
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

class _TransportSkipButton extends StatelessWidget {
  const _TransportSkipButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onTap != null;

    return PressScale(
      scale: enabled ? 0.90 : 1.0,
      onTap: onTap,
      child: Tooltip(
        message: tooltip,
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: enabled
                ? scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.06)
                : Colors.transparent,
            border: enabled
                ? Border.all(color: scheme.onSurface.withValues(alpha: 0.10))
                : null,
          ),
          child: Icon(
            icon,
            size: 32,
            color: enabled
                ? scheme.onSurface
                : scheme.onSurface.withValues(alpha: 0.28),
          ),
        ),
      ),
    );
  }
}

class _TransportModeButton extends StatelessWidget {
  const _TransportModeButton({
    required this.tooltip,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return PressScale(
      scale: 0.90,
      onTap: onTap,
      child: Tooltip(
        message: tooltip,
        child: SizedBox(
          width: 44,
          height: 48,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 24,
                color: active
                    ? scheme.primary
                    : scheme.onSurface.withValues(alpha: 0.58),
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: active ? 5 : 0,
                height: active ? 5 : 0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary,
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: scheme.primary.withValues(alpha: 0.7),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
