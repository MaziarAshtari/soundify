import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/playlist.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlists_provider.dart';
import '../../widgets/playlist_form_dialog.dart';
import '../../widgets/premium_ui.dart';
import '../../widgets/state_views.dart';
import '../../widgets/track_tile.dart';
import 'playlist_detail_screen.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen>
    with SingleTickerProviderStateMixin {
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isFavoritesTab = _tabController.index == 1;

    return Scaffold(
      body: AmbientBackground(
        accentColor: isFavoritesTab ? const Color(0xFFFF4D79) : scheme.primary,
        secondaryColor: scheme.secondary,
        child: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'کتابخانه من',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${formatCount(playlistsState.playlists.length)} پلی‌لیست • ${formatCount(favoritesState.tracks.length)} علاقه‌مندی',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: scheme.onSurface.withValues(alpha: 0.62),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        PressScale(
                          scale: 0.92,
                          onTap: _createPlaylist,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(15),
                                  color: scheme.primary.withValues(alpha: isDark ? 0.16 : 0.12),
                                  border: Border.all(
                                    color: scheme.primary.withValues(alpha: 0.38),
                                  ),
                                ),
                                child: Icon(
                                  Icons.playlist_add_rounded,
                                  color: scheme.primary,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: _SegmentedTabSwitcher(
                      selectedIndex: _tabController.index,
                      playlistsCount: playlistsState.playlists.length,
                      favoritesCount: favoritesState.tracks.length,
                      onChanged: (index) => _tabController.animateTo(index),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildPlaylistsTab(
                          playlistsState,
                          scheme,
                          hasMiniPlayer,
                          bottomInset,
                        ),
                        _buildFavoritesTab(
                          favoritesState,
                          scheme,
                          hasMiniPlayer,
                          bottomInset,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              left: 16,
              bottom: (hasMiniPlayer ? 164.0 : 90.0) + bottomInset,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.85, end: 1.0).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: _tabController.index == 0
                    ? SizedBox(
                        key: const ValueKey('create-playlist-cta'),
                        width: 176,
                        child: GradientButton(
                          height: 48,
                          borderRadius: 24,
                          onPressed: _createPlaylist,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_rounded, size: 20, color: scheme.onPrimary),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'پلی‌لیست جدید',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: scheme.onPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(key: ValueKey('no-cta')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaylistsTab(
    PlaylistsState state,
    ColorScheme scheme,
    bool hasMiniPlayer,
    double bottomInset,
  ) {
    final bottomClearance = (hasMiniPlayer ? 236.0 : 164.0) + bottomInset;

    if (state.isLoading && state.playlists.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: TrackListSkeleton(itemCount: 5),
      );
    }
    if (state.error != null && state.playlists.isEmpty) {
      return SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomClearance),
        child: ErrorStateView(
          message: state.error!,
          onRetry: () => ref.read(playlistsProvider.notifier).load(force: true),
        ),
      );
    }
    if (state.playlists.isEmpty) {
      return SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomClearance),
        child: EmptyStateView(
          icon: Icons.queue_music_rounded,
          title: 'پلی‌لیستی ندارید',
          subtitle: 'اولین پلی‌لیست شخصی خود را بسازید و آهنگ‌های محبوبتان را دسته‌بندی کنید.',
          actionLabel: 'ساخت پلی‌لیست',
          onAction: _createPlaylist,
        ),
      );
    }

    return RefreshIndicator(
      color: scheme.primary,
      onRefresh: () => ref.read(playlistsProvider.notifier).load(force: true),
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(16, 4, 16, bottomClearance),
        itemCount: state.playlists.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final playlist = state.playlists[index];
          return _PlaylistCard(
            playlist: playlist,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PlaylistDetailScreen(
                    playlistId: playlist.id,
                    initialPlaylist: playlist,
                  ),
                ),
              );
            },
            onEdit: () => _editPlaylist(playlist),
            onDelete: () => _deletePlaylist(playlist),
          );
        },
      ),
    );
  }

  Widget _buildFavoritesTab(
    FavoritesState state,
    ColorScheme scheme,
    bool hasMiniPlayer,
    double bottomInset,
  ) {
    final bottomClearance = (hasMiniPlayer ? 178.0 : 104.0) + bottomInset;

    if (state.isLoading && state.tracks.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: TrackListSkeleton(itemCount: 6),
      );
    }
    if (state.error != null && state.tracks.isEmpty) {
      return SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomClearance),
        child: ErrorStateView(
          message: state.error!,
          onRetry: () => ref.read(favoritesProvider.notifier).load(force: true),
        ),
      );
    }
    if (state.tracks.isEmpty) {
      return SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomClearance),
        child: const EmptyStateView(
          icon: Icons.favorite_border_rounded,
          title: 'آهنگ لایک‌شده‌ای ندارید',
          subtitle: 'با لمس آیکون قلب کنار هر آهنگ، آن را سریع به لیست علاقه‌مندی‌ها اضافه کنید.',
        ),
      );
    }

    return RefreshIndicator(
      color: const Color(0xFFFF4D79),
      onRefresh: () => ref.read(favoritesProvider.notifier).load(force: true),
      child: ListView(
        padding: EdgeInsets.fromLTRB(12, 4, 12, bottomClearance),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 18),
            child: _FavoritesHeroBanner(
              count: state.tracks.length,
              onPlayAll: () {
                ref.read(playerProvider.notifier).playTracks(state.tracks, initialIndex: 0);
              },
              onShuffle: () async {
                final shuffled = List.of(state.tracks)..shuffle();
                await ref.read(playerProvider.notifier).playTracks(shuffled, initialIndex: 0);
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: SectionHeader(title: 'قطعات محبوب شما'),
          ),
          ...state.tracks.map(
            (track) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: TrackTile(
                track: track,
                queueContext: state.tracks,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedTabSwitcher extends StatelessWidget {
  const _SegmentedTabSwitcher({
    required this.selectedIndex,
    required this.playlistsCount,
    required this.favoritesCount,
    required this.onChanged,
  });

  final int selectedIndex;
  final int playlistsCount;
  final int favoritesCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: isDark
                ? const Color(0xFF10172A).withValues(alpha: 0.78)
                : Colors.white.withValues(alpha: 0.85),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : AppColors.lightBorder,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: _SegmentPill(
                  icon: Icons.queue_music_rounded,
                  label: 'پلی‌لیست‌ها',
                  count: formatCount(playlistsCount),
                  selected: selectedIndex == 0,
                  activeGradient: isDark
                      ? [scheme.primary, const Color(0xFF06D6F2)]
                      : [scheme.primary, scheme.secondary],
                  activeForeground: scheme.onPrimary,
                  glowColor: scheme.primary,
                  onTap: () => onChanged(0),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _SegmentPill(
                  icon: Icons.favorite_rounded,
                  label: 'علاقه‌مندی‌ها',
                  count: formatCount(favoritesCount),
                  selected: selectedIndex == 1,
                  activeGradient: const [Color(0xFFFF4D79), Color(0xFF8B5CF6)],
                  activeForeground: Colors.white,
                  glowColor: const Color(0xFFFF4D79),
                  onTap: () => onChanged(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.activeGradient,
    required this.activeForeground,
    required this.glowColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String count;
  final bool selected;
  final List<Color> activeGradient;
  final Color activeForeground;
  final Color glowColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inactiveColor = scheme.onSurface.withValues(alpha: 0.66);

    return PressScale(
      scale: 0.96,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: activeGradient,
                )
              : null,
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: glowColor.withValues(alpha: isDark ? 0.34 : 0.24),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? activeForeground : inactiveColor,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? activeForeground : inactiveColor,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: selected
                    ? activeForeground.withValues(alpha: 0.18)
                    : scheme.onSurface.withValues(alpha: isDark ? 0.1 : 0.08),
              ),
              child: Text(
                count,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? activeForeground : inactiveColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaylistCard extends StatelessWidget {
  const _PlaylistCard({
    required this.playlist,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Playlist playlist;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  static const List<List<Color>> _palettes = [
    [Color(0xFF10E896), Color(0xFF06B6D4)],
    [Color(0xFF8B5CF6), Color(0xFFEC4899)],
    [Color(0xFFF59E0B), Color(0xFFF43F5E)],
    [Color(0xFF38BDF8), Color(0xFF6366F1)],
    [Color(0xFF14B8A6), Color(0xFF059669)],
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = _palettes[playlist.id.abs() % _palettes.length];

    return PressScale(
      scale: 0.97,
      onTap: onTap,
      child: GlassCard(
        borderRadius: 20,
        padding: const EdgeInsets.fromLTRB(8, 13, 13, 13),
        child: Row(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: palette,
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.first.withValues(alpha: isDark ? 0.36 : 0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: -12,
                      right: -12,
                      child: Transform.rotate(
                        angle: 0.38,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.queue_music_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (playlist.description.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      playlist.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurface.withValues(alpha: 0.62),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: playlist.isPublic
                              ? scheme.primary.withValues(alpha: isDark ? 0.16 : 0.12)
                              : scheme.secondary.withValues(alpha: isDark ? 0.16 : 0.12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              playlist.isPublic
                                  ? Icons.public_rounded
                                  : Icons.lock_outline_rounded,
                              size: 12,
                              color: playlist.isPublic ? scheme.primary : scheme.secondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              playlist.isPublic ? 'عمومی' : 'خصوصی',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: playlist.isPublic ? scheme.primary : scheme.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.06),
                        ),
                        child: Text(
                          '${formatCount(playlist.trackCount)} قطعه',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface.withValues(alpha: 0.78),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_vert_rounded,
                size: 20,
                color: scheme.onSurface.withValues(alpha: 0.65),
              ),
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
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
    );
  }
}

class _FavoritesHeroBanner extends StatelessWidget {
  const _FavoritesHeroBanner({
    required this.count,
    required this.onPlayAll,
    required this.onShuffle,
  });

  final int count;
  final VoidCallback onPlayAll;
  final VoidCallback onShuffle;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFFFF4D79),
            Color(0xFF9333EA),
            Color(0xFF4F46E5),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.24),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF4D79).withValues(alpha: isDark ? 0.34 : 0.26),
            blurRadius: 22,
            spreadRadius: -4,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          children: [
            Positioned(
              left: -18,
              top: -22,
              child: Transform.rotate(
                angle: -0.25,
                child: Icon(
                  Icons.favorite_rounded,
                  size: 132,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.white.withValues(alpha: 0.2),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.32),
                          ),
                        ),
                        child: const Icon(
                          Icons.favorite_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'آهنگ‌های مورد علاقه',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 18.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: Colors.black.withValues(alpha: 0.22),
                              ),
                              child: Text(
                                '${formatCount(count)} قطعه ذخیره شده',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: GradientButton(
                          height: 46,
                          borderRadius: 14,
                          colors: const [
                            AppColors.primaryDark,
                            Color(0xFF06D6F2),
                          ],
                          onPressed: onPlayAll,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.play_arrow_rounded, size: 21, color: Color(0xFF042217)),
                              SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'پخش همه',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF042217),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PressScale(
                          scale: 0.96,
                          onTap: onShuffle,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: Container(
                                height: 46,
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: Colors.white.withValues(alpha: 0.18),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.34),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.shuffle_rounded, size: 19, color: Colors.white),
                                    SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'پخش تصادفی',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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
