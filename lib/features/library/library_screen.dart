import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/formatters.dart';
import '../../models/playlist.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlists_provider.dart';
import '../../widgets/playlist_form_dialog.dart';
import '../../widgets/state_views.dart';
import '../../widgets/track_tile.dart';
import 'playlist_detail_screen.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    Future.microtask(() {
      ref.read(playlistsProvider.notifier).load();
      ref.read(favoritesProvider.notifier).load();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _createPlaylist() async {
    final result = await showPlaylistFormDialog(context);
    if (result == null || !mounted) return;
    try {
      await ref.read(playlistsProvider.notifier).create(
            name: result.name,
            description: result.description,
            isPublic: result.isPublic,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('پلی‌لیست «${result.name}» ساخته شد')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    }
  }

  Future<void> _editPlaylist(Playlist playlist) async {
    final result = await showPlaylistFormDialog(context, initial: playlist);
    if (result == null || !mounted) return;
    try {
      await ref.read(playlistsProvider.notifier).update(
            playlist.id,
            name: result.name,
            description: result.description,
            isPublic: result.isPublic,
          );
      ref.invalidate(playlistDetailProvider(playlist.id));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تغییرات پلی‌لیست ذخیره شد')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    }
  }

  Future<void> _deletePlaylist(Playlist playlist) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف پلی‌لیست'),
        content: Text('آیا از حذف پلی‌لیست «${playlist.name}» مطمئن هستید؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('انصراف'),
          ),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('پلی‌لیست «${playlist.name}» حذف شد')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final playlistsState = ref.watch(playlistsProvider);
    final favoritesState = ref.watch(favoritesProvider);
    final hasMiniPlayer = ref.watch(playerProvider.select((s) => s.hasTrack));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('کتابخانه من'),
        actions: [
          if (_tabController.index == 0)
            IconButton(
              tooltip: 'ساخت پلی‌لیست جدید',
              icon: const Icon(Icons.playlist_add_rounded),
              onPressed: _createPlaylist,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: scheme.primary,
          labelColor: scheme.primary,
          unselectedLabelColor: scheme.onSurface.withValues(alpha: 0.65),
          tabs: [
            Tab(
              text: 'پلی‌لیست‌ها (${formatCount(playlistsState.playlists.length)})',
              icon: const Icon(Icons.queue_music_rounded, size: 20),
            ),
            Tab(
              text: 'علاقه‌مندی‌ها (${formatCount(favoritesState.tracks.length)})',
              icon: const Icon(Icons.favorite_rounded, size: 20),
            ),
          ],
        ),
      ),
      floatingActionButton: _tabController.index == 0
          ? Padding(
              padding: EdgeInsets.only(bottom: hasMiniPlayer ? 74 : 4),
              child: FloatingActionButton.extended(
                onPressed: _createPlaylist,
                icon: const Icon(Icons.add_rounded),
                label: const Text('پلی‌لیست جدید'),
              ),
            )
          : null,
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPlaylistsTab(playlistsState, scheme),
          _buildFavoritesTab(favoritesState, scheme),
        ],
      ),
    );
  }

  Widget _buildPlaylistsTab(PlaylistsState state, ColorScheme scheme) {
    if (state.isLoading && state.playlists.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: TrackListSkeleton(itemCount: 5),
      );
    }
    if (state.error != null && state.playlists.isEmpty) {
      return ErrorStateView(
        message: state.error!,
        onRetry: () => ref.read(playlistsProvider.notifier).load(force: true),
      );
    }
    if (state.playlists.isEmpty) {
      return EmptyStateView(
        icon: Icons.queue_music_rounded,
        title: 'پلی‌لیستی ندارید',
        subtitle: 'اولین پلی‌لیست شخصی خود را بسازید و آهنگ‌های محبوبتان را دسته‌بندی کنید.',
        actionLabel: 'ساخت پلی‌لیست',
        onAction: _createPlaylist,
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(playlistsProvider.notifier).load(force: true),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 150),
        itemCount: state.playlists.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final playlist = state.playlists[index];
          return Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PlaylistDetailScreen(playlistId: playlist.id, initialPlaylist: playlist),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            scheme.primary.withValues(alpha: 0.25),
                            scheme.secondary.withValues(alpha: 0.28),
                          ],
                        ),
                      ),
                      child: Icon(Icons.queue_music_rounded, color: scheme.primary, size: 30),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  playlist.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                playlist.isPublic ? Icons.public_rounded : Icons.lock_outline_rounded,
                                size: 15,
                                color: scheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ],
                          ),
                          if (playlist.description.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              playlist.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurface.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            '${formatCount(playlist.trackCount)} قطعه',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') _editPlaylist(playlist);
                        if (value == 'delete') _deletePlaylist(playlist);
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 19),
                              SizedBox(width: 10),
                              Text('ویرایش'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline_rounded, size: 19, color: scheme.error),
                              const SizedBox(width: 10),
                              Text('حذف', style: TextStyle(color: scheme.error)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFavoritesTab(FavoritesState state, ColorScheme scheme) {
    if (state.isLoading && state.tracks.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: TrackListSkeleton(itemCount: 6),
      );
    }
    if (state.error != null && state.tracks.isEmpty) {
      return ErrorStateView(
        message: state.error!,
        onRetry: () => ref.read(favoritesProvider.notifier).load(force: true),
      );
    }
    if (state.tracks.isEmpty) {
      return const EmptyStateView(
        icon: Icons.favorite_border_rounded,
        title: 'آهنگ لایک‌شده‌ای ندارید',
        subtitle: 'با لمس آیکون قلب کنار هر آهنگ، آن را سریع به لیست علاقه‌مندی‌ها اضافه کنید.',
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(favoritesProvider.notifier).load(force: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 120),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      ref.read(playerProvider.notifier).playTracks(state.tracks, initialIndex: 0);
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('پخش همه'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final shuffled = List.of(state.tracks)..shuffle();
                      await ref.read(playerProvider.notifier).playTracks(shuffled, initialIndex: 0);
                    },
                    icon: const Icon(Icons.shuffle_rounded),
                    label: const Text('پخش تصادفی'),
                  ),
                ),
              ],
            ),
          ),
          ...state.tracks.map(
            (track) => TrackTile(
              track: track,
              queueContext: state.tracks,
            ),
          ),
        ],
      ),
    );
  }
}
