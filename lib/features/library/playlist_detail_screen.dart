import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/formatters.dart';
import '../../models/playlist.dart';
import '../../models/track.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlists_provider.dart';
import '../../widgets/mini_player.dart';
import '../../widgets/playlist_form_dialog.dart';
import '../../widgets/state_views.dart';
import '../../widgets/track_tile.dart';

class PlaylistDetailScreen extends ConsumerStatefulWidget {
  const PlaylistDetailScreen({
    super.key,
    required this.playlistId,
    this.initialPlaylist,
  });

  final int playlistId;
  final Playlist? initialPlaylist;

  @override
  ConsumerState<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<PlaylistDetailScreen> {
  Future<void> _edit(Playlist playlist) async {
    final result = await showPlaylistFormDialog(context, initial: playlist);
    if (result == null || !mounted) return;
    try {
      await ref.read(playlistsProvider.notifier).update(
            playlist.id,
            name: result.name,
            description: result.description,
            isPublic: result.isPublic,
          );
      ref.invalidate(playlistDetailProvider(widget.playlistId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('پلی‌لیست با موفقیت ویرایش شد')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    }
  }

  Future<void> _delete(Playlist playlist) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف پلی‌لیست'),
        content: Text('آیا از حذف پلی‌لیست «${playlist.name}» اطمینان دارید؟'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('انصراف')),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(96, 42),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(playlistsProvider.notifier).delete(playlist.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('پلی‌لیست «${playlist.name}» حذف شد')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    }
  }

  Future<void> _removeTrack(Playlist playlist, Track track) async {
    try {
      await ref.read(playlistsProvider.notifier).removeTrack(playlist.id, track.id);
      ref.invalidate(playlistDetailProvider(widget.playlistId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('«${track.title}» از پلی‌لیست حذف شد')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncDetail = ref.watch(playlistDetailProvider(widget.playlistId));
    final scheme = Theme.of(context).colorScheme;
    final headerPlaylist = asyncDetail.valueOrNull ?? widget.initialPlaylist;

    return Scaffold(
      appBar: AppBar(
        title: Text(headerPlaylist?.name ?? 'جزئیات پلی‌لیست'),
        actions: [
          if (headerPlaylist != null) ...[
            IconButton(
              tooltip: 'ویرایش پلی‌لیست',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _edit(headerPlaylist),
            ),
            IconButton(
              tooltip: 'حذف پلی‌لیست',
              icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
              onPressed: () => _delete(headerPlaylist),
            ),
          ],
        ],
      ),
      body: Stack(
        children: [
          asyncDetail.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: TrackListSkeleton(itemCount: 6),
            ),
            error: (err, _) => ErrorStateView(
              message: errorMessageOf(err),
              onRetry: () => ref.invalidate(playlistDetailProvider(widget.playlistId)),
            ),
            data: (playlist) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  ref.read(playlistsProvider.notifier).syncTrackCount(playlist.id, playlist.tracks.length);
                }
              });
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(playlistDetailProvider(widget.playlistId));
                  await ref.read(playlistDetailProvider(widget.playlistId).future);
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 120),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    gradient: LinearGradient(
                                      colors: [scheme.primary, scheme.secondary],
                                    ),
                                  ),
                                  child: const Icon(Icons.queue_music_rounded, size: 36, color: Colors.white),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        playlist.name,
                                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            playlist.isPublic ? Icons.public_rounded : Icons.lock_outline_rounded,
                                            size: 14,
                                            color: scheme.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${playlist.isPublic ? 'عمومی' : 'خصوصی'} • ${formatCount(playlist.tracks.length)} قطعه',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: scheme.onSurface.withValues(alpha: 0.68),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (playlist.description.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                playlist.description,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: scheme.onSurface.withValues(alpha: 0.72),
                                  height: 1.6,
                                ),
                              ),
                            ],
                            if (playlist.tracks.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: () {
                                        ref.read(playerProvider.notifier).playTracks(playlist.tracks, initialIndex: 0);
                                      },
                                      icon: const Icon(Icons.play_arrow_rounded),
                                      label: const Text('پخش همه'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        final shuffled = List<Track>.from(playlist.tracks)..shuffle();
                                        ref.read(playerProvider.notifier).playTracks(shuffled, initialIndex: 0);
                                      },
                                      icon: const Icon(Icons.shuffle_rounded),
                                      label: const Text('پخش تصادفی'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (playlist.tracks.isEmpty)
                      const EmptyStateView(
                        icon: Icons.music_note_outlined,
                        title: 'این پلی‌لیست خالی است',
                        subtitle: 'از صفحه خانه یا جستجو، منوی سه‌نقطه کنار هر آهنگ را بزنید و آن را به این پلی‌لیست اضافه کنید.',
                      )
                    else
                      ...playlist.tracks.map(
                        (track) => TrackTile(
                          track: track,
                          queueContext: playlist.tracks,
                          trailingAction: IconButton(
                            tooltip: 'حذف از پلی‌لیست',
                            icon: Icon(Icons.remove_circle_outline_rounded, color: scheme.error, size: 21),
                            onPressed: () => _removeTrack(playlist, track),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: MiniPlayer(),
            ),
          ),
        ],
      ),
    );
  }
}
