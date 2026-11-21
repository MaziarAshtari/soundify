import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/player_provider.dart';
import '../../widgets/add_to_playlist_sheet.dart';
import '../../widgets/equalizer_bars.dart';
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

class _FullscreenPlayerScreenState extends ConsumerState<FullscreenPlayerScreen> {
  double? _dragSeconds;
  _EqPreset _preset = _EqPreset.balanced;

  void _showQueueSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final state = ref.watch(playerProvider);
          final scheme = Theme.of(context).colorScheme;
          return SafeArea(
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.6,
              maxChildSize: 0.9,
              minChildSize: 0.35,
              builder: (context, scrollController) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'صف پخش',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '${formatCount(state.queue.length)} قطعه',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: state.queue.length,
                      itemBuilder: (context, index) {
                        final item = state.queue[index];
                        final active = index == state.currentIndex;
                        return ListTile(
                          leading: TrackArtwork(url: item.coverUrl, size: 46, borderRadius: 10),
                          title: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                              color: active ? scheme.primary : null,
                            ),
                          ),
                          subtitle: Text(
                            item.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: active
                              ? EqualizerBars(
                                  isPlaying: state.isPlaying,
                                  barCount: 3,
                                  height: 16,
                                  barWidth: 3,
                                )
                              : Text(
                                  formatSeconds(item.duration),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.onSurface.withValues(alpha: 0.55),
                                  ),
                                ),
                          onTap: () {
                            ref.read(playerProvider.notifier).skipToIndex(index);
                            Navigator.of(context).pop();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerProvider);
    final track = state.currentTrack;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (track == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('پخش‌کننده')),
        body: const Center(child: Text('آهنگی برای پخش انتخاب نشده است')),
      );
    }

    final isFavorite = ref.watch(favoritesProvider.select((s) => s.isFavorite(track.id)));
    final totalDuration = state.effectiveDuration;
    final maxSeconds = totalDuration.inMilliseconds > 0 ? totalDuration.inMilliseconds / 1000.0 : 1.0;
    final currentSeconds = (_dragSeconds ?? (state.position.inMilliseconds / 1000.0)).clamp(0.0, maxSeconds);
    final bufferedSeconds = (state.bufferedPosition.inMilliseconds / 1000.0).clamp(0.0, maxSeconds);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [
                    AppColors.secondaryDark.withValues(alpha: 0.28),
                    AppColors.primaryDark.withValues(alpha: 0.12),
                    AppColors.darkBg,
                  ]
                : [
                    AppColors.primaryLight.withValues(alpha: 0.16),
                    AppColors.lightBg,
                    AppColors.lightBg,
                  ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            'در حال پخش',
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurface.withValues(alpha: 0.62),
                            ),
                          ),
                          if (track.album.isNotEmpty)
                            Text(
                              track.album,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'صف پخش',
                      icon: const Icon(Icons.queue_music_rounded),
                      onPressed: () => _showQueueSheet(context),
                    ),
                  ],
                ),
              ),
              if (state.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: scheme.error.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: scheme.error.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded, size: 18, color: scheme.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(state.errorMessage!, style: const TextStyle(fontSize: 12)),
                        ),
                        TextButton(
                          onPressed: () => ref.read(playerProvider.notifier).togglePlayPause(),
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final artSize = constraints.maxWidth.clamp(210.0, 300.0);
                          return Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: scheme.primary.withValues(alpha: isDark ? 0.24 : 0.16),
                                  blurRadius: 34,
                                  spreadRadius: 2,
                                  offset: const Offset(0, 14),
                                ),
                              ],
                            ),
                            child: TrackArtwork(
                              url: track.coverUrl,
                              size: artSize,
                              borderRadius: 28,
                              iconSize: 84,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                        decoration: BoxDecoration(
                          color: scheme.surface.withValues(alpha: isDark ? 0.72 : 0.9),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: scheme.onSurface.withValues(alpha: 0.08)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(Icons.graphic_eq_rounded, size: 18, color: scheme.primary),
                                const SizedBox(width: 6),
                                const Text(
                                  'اکولایزر صوتی',
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                                ),
                                const Spacer(),
                                Text(
                                  state.isPlaying ? 'فعال' : 'متوقف',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: state.isPlaying
                                        ? scheme.primary
                                        : scheme.onSurface.withValues(alpha: 0.55),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            EqualizerBars(
                              isPlaying: state.isPlaying,
                              barCount: 22,
                              height: 36,
                              barWidth: 5,
                              spacing: 4,
                              presetFactor: _preset.factor,
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              children: _EqPreset.values.map((preset) {
                                final selected = preset == _preset;
                                return ChoiceChip(
                                  label: Text(preset.label, style: const TextStyle(fontSize: 11)),
                                  selected: selected,
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) => setState(() => _preset = preset),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    color: scheme.onSurface.withValues(alpha: 0.68),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: isFavorite ? 'حذف از علاقه‌مندی‌ها' : 'افزودن به علاقه‌مندی‌ها',
                            icon: Icon(
                              isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              color: isFavorite ? AppColors.danger : scheme.onSurface.withValues(alpha: 0.72),
                              size: 27,
                            ),
                            onPressed: () async {
                              final err = await ref.read(favoritesProvider.notifier).toggle(track);
                              if (err != null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                              }
                            },
                          ),
                          IconButton(
                            tooltip: 'افزودن به پلی‌لیست',
                            icon: const Icon(Icons.playlist_add_rounded, size: 27),
                            onPressed: () => showAddToPlaylistSheet(context, track),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Column(
                          children: [
                            Slider(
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
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    formatDuration(Duration(milliseconds: (currentSeconds * 1000).round())),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurface.withValues(alpha: 0.65),
                                    ),
                                  ),
                                  Text(
                                    formatDuration(totalDuration),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurface.withValues(alpha: 0.65),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              tooltip: 'پخش تصادفی',
                              icon: Icon(
                                Icons.shuffle_rounded,
                                color: state.shuffleEnabled
                                    ? scheme.primary
                                    : scheme.onSurface.withValues(alpha: 0.6),
                              ),
                              onPressed: () => ref.read(playerProvider.notifier).toggleShuffle(),
                            ),
                            IconButton(
                              tooltip: 'قطعه قبلی',
                              iconSize: 36,
                              icon: const Icon(Icons.skip_previous_rounded),
                              onPressed: () => ref.read(playerProvider.notifier).previous(),
                            ),
                            SizedBox(
                              width: 72,
                              height: 72,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  shape: const CircleBorder(),
                                  padding: EdgeInsets.zero,
                                ),
                                onPressed: () => ref.read(playerProvider.notifier).togglePlayPause(),
                                child: state.isBuffering
                                    ? SizedBox(
                                        width: 28,
                                        height: 28,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.8,
                                          color: scheme.onPrimary,
                                        ),
                                      )
                                    : Icon(
                                        state.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                        size: 38,
                                      ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'قطعه بعدی',
                              iconSize: 36,
                              icon: const Icon(Icons.skip_next_rounded),
                              onPressed: state.hasNext
                                  ? () => ref.read(playerProvider.notifier).next()
                                  : null,
                            ),
                            IconButton(
                              tooltip: 'حالت تکرار',
                              icon: Icon(
                                state.loopMode == LoopMode.one
                                    ? Icons.repeat_one_rounded
                                    : Icons.repeat_rounded,
                                color: state.loopMode != LoopMode.off
                                    ? scheme.primary
                                    : scheme.onSurface.withValues(alpha: 0.6),
                              ),
                              onPressed: () => ref.read(playerProvider.notifier).cycleLoopMode(),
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
      ),
    );
  }
}
