import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    final playerState = ref.watch(playerProvider);
    final isCurrent = playerState.currentTrack?.id == track.id;
    final isFavorite = ref.watch(favoritesProvider.select((s) => s.isFavorite(track.id)));

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap ??
          () {
            if (isCurrent) {
              ref.read(playerProvider.notifier).togglePlayPause();
            } else {
              ref.read(playerProvider.notifier).playSingle(track, contextList: queueContext);
            }
          },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isCurrent ? scheme.primary.withValues(alpha: 0.1) : Colors.transparent,
        ),
        child: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                TrackArtwork(url: track.coverUrl, size: 54, borderRadius: 12),
                if (isCurrent)
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: playerState.isBuffering
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.2, color: scheme.primary),
                            )
                          : EqualizerBars(
                              isPlaying: playerState.isPlaying,
                              barCount: 3,
                              height: 18,
                              barWidth: 3.5,
                              color: scheme.primary,
                              secondaryColor: Colors.white,
                            ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: isCurrent ? scheme.primary : scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    track.album.isNotEmpty ? '${track.artist} • ${track.album}' : track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              formatSeconds(track.duration),
              style: TextStyle(
                fontSize: 11.5,
                color: scheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: isFavorite ? 'حذف از علاقه‌مندی‌ها' : 'افزودن به علاقه‌مندی‌ها',
              icon: Icon(
                isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: isFavorite ? const Color(0xFFFF5A6E) : scheme.onSurface.withValues(alpha: 0.6),
                size: 21,
              ),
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
                icon: Icon(Icons.more_vert_rounded, size: 20, color: scheme.onSurface.withValues(alpha: 0.65)),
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
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'playlist',
                    child: Row(
                      children: [
                        Icon(Icons.playlist_add_rounded, size: 20),
                        SizedBox(width: 10),
                        Text('افزودن به پلی‌لیست'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'queue',
                    child: Row(
                      children: [
                        Icon(Icons.queue_music_rounded, size: 20),
                        SizedBox(width: 10),
                        Text('افزودن به صف پخش'),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
