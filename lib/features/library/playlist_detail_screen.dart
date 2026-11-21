import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/playlist.dart';
import '../../models/track.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlists_provider.dart';
import '../../widgets/mini_player.dart';
import '../../widgets/playlist_form_dialog.dart';
import '../../widgets/premium_ui.dart';
import '../../widgets/state_views.dart';
import '../../widgets/track_artwork.dart';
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
    final hasMiniPlayer = ref.watch(playerProvider.select((s) => s.hasTrack));
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerPlaylist = asyncDetail.valueOrNull ?? widget.initialPlaylist;
    final bottomClearance = (hasMiniPlayer ? 118.0 : 36.0) + MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: AmbientBackground(
        accentColor: scheme.primary,
        secondaryColor: scheme.secondary,
        child: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Row(
                      children: [
                        _GlassIconButton(
                          tooltip: 'بازگشت',
                          icon: Icons.arrow_back_rounded,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            headerPlaylist?.name ?? 'جزئیات پلی‌لیست',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (headerPlaylist != null) ...[
                          const SizedBox(width: 8),
                          _GlassIconButton(
                            tooltip: 'ویرایش پلی‌لیست',
                            icon: Icons.edit_outlined,
                            onTap: () => _edit(headerPlaylist),
                          ),
                          const SizedBox(width: 8),
                          _GlassIconButton(
                            tooltip: 'حذف پلی‌لیست',
                            icon: Icons.delete_outline_rounded,
                            iconColor: scheme.error,
                            tintColor: scheme.error.withValues(alpha: isDark ? 0.16 : 0.1),
                            borderColor: scheme.error.withValues(alpha: 0.35),
                            onTap: () => _delete(headerPlaylist),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: asyncDetail.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.all(16),
                        child: TrackListSkeleton(itemCount: 6),
                      ),
                      error: (err, _) => SingleChildScrollView(
                        padding: EdgeInsets.only(bottom: bottomClearance),
                        child: ErrorStateView(
                          message: errorMessageOf(err),
                          onRetry: () => ref.invalidate(playlistDetailProvider(widget.playlistId)),
                        ),
                      ),
                      data: (playlist) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) {
                            ref
                                .read(playlistsProvider.notifier)
                                .syncTrackCount(playlist.id, playlist.tracks.length);
                          }
                        });
                        final totalDuration = playlist.tracks.fold<int>(
                          0,
                          (sum, track) => sum + track.duration,
                        );

                        return RefreshIndicator(
                          color: scheme.primary,
                          onRefresh: () async {
                            ref.invalidate(playlistDetailProvider(widget.playlistId));
                            await ref.read(playlistDetailProvider(widget.playlistId).future);
                          },
                          child: ListView(
                            padding: EdgeInsets.fromLTRB(14, 6, 14, bottomClearance),
                            children: [
                              GlassCard(
                                borderRadius: 26,
                                padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                                child: Column(
                                  children: [
                                    _PlaylistArtworkCollage(tracks: playlist.tracks),
                                    const SizedBox(height: 18),
                                    Text(
                                      playlist.name,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w800,
                                        height: 1.25,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        _MetaBadge(
                                          icon: playlist.isPublic
                                              ? Icons.public_rounded
                                              : Icons.lock_outline_rounded,
                                          label: playlist.isPublic ? 'عمومی' : 'خصوصی',
                                          accent: playlist.isPublic
                                              ? scheme.primary
                                              : scheme.secondary,
                                        ),
                                        _MetaBadge(
                                          icon: Icons.music_note_rounded,
                                          label: '${formatCount(playlist.tracks.length)} قطعه',
                                        ),
                                        if (totalDuration > 0)
                                          _MetaBadge(
                                            icon: Icons.schedule_rounded,
                                            label: formatSeconds(totalDuration),
                                          ),
                                      ],
                                    ),
                                    if (playlist.description.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      Text(
                                        playlist.description,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 13,
                                          height: 1.6,
                                          color: scheme.onSurface.withValues(alpha: 0.7),
                                        ),
                                      ),
                                    ],
                                    if (playlist.tracks.isNotEmpty) ...[
                                      const SizedBox(height: 18),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: GradientButton(
                                              height: 48,
                                              borderRadius: 15,
                                              onPressed: () {
                                                ref
                                                    .read(playerProvider.notifier)
                                                    .playTracks(playlist.tracks, initialIndex: 0);
                                              },
                                              child: Row(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  Icon(
                                                    Icons.play_arrow_rounded,
                                                    size: 21,
                                                    color: scheme.onPrimary,
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Flexible(
                                                    child: Text(
                                                      'پخش همه',
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 13.5,
                                                        fontWeight: FontWeight.w800,
                                                        color: scheme.onPrimary,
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
                                              onTap: () {
                                                final shuffled = List<Track>.from(playlist.tracks)
                                                  ..shuffle();
                                                ref
                                                    .read(playerProvider.notifier)
                                                    .playTracks(shuffled, initialIndex: 0);
                                              },
                                              child: ClipRRect(
                                                borderRadius: BorderRadius.circular(15),
                                                child: BackdropFilter(
                                                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                                  child: Container(
                                                    height: 48,
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      borderRadius: BorderRadius.circular(15),
                                                      color: isDark
                                                          ? Colors.white.withValues(alpha: 0.08)
                                                          : Colors.white.withValues(alpha: 0.85),
                                                      border: Border.all(
                                                        color: isDark
                                                            ? Colors.white.withValues(alpha: 0.16)
                                                            : AppColors.lightBorder,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisAlignment: MainAxisAlignment.center,
                                                      children: [
                                                        Icon(
                                                          Icons.shuffle_rounded,
                                                          size: 19,
                                                          color: scheme.primary,
                                                        ),
                                                        const SizedBox(width: 6),
                                                        Flexible(
                                                          child: Text(
                                                            'پخش تصادفی',
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 13,
                                                              fontWeight: FontWeight.w700,
                                                              color: scheme.onSurface,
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
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              if (playlist.tracks.isEmpty)
                                const EmptyStateView(
                                  icon: Icons.music_note_outlined,
                                  title: 'این پلی‌لیست خالی است',
                                  subtitle:
                                      'از صفحه خانه یا جستجو، منوی سه‌نقطه کنار هر آهنگ را بزنید و آن را به این پلی‌لیست اضافه کنید.',
                                )
                              else ...[
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                                  child: SectionHeader(
                                    title: 'قطعات پلی‌لیست',
                                    subtitle: '${formatCount(playlist.tracks.length)} آهنگ',
                                  ),
                                ),
                                ...playlist.tracks.map(
                                  (track) => Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: TrackTile(
                                      track: track,
                                      queueContext: playlist.tracks,
                                      trailingAction: IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'حذف از پلی‌لیست',
                                        icon: Icon(
                                          Icons.remove_circle_outline_rounded,
                                          color: scheme.error,
                                          size: 21,
                                        ),
                                        onPressed: () => _removeTrack(playlist, track),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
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
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.iconColor,
    this.tintColor,
    this.borderColor,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? tintColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Tooltip(
      message: tooltip,
      child: PressScale(
        scale: 0.9,
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: tintColor ??
                    (isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.white.withValues(alpha: 0.85)),
                border: Border.all(
                  color: borderColor ??
                      (isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : AppColors.lightBorder),
                ),
              ),
              child: Icon(
                icon,
                size: 20,
                color: iconColor ?? scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({
    required this.icon,
    required this.label,
    this.accent,
  });

  final IconData icon;
  final String label;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = accent ?? scheme.onSurface.withValues(alpha: 0.78);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: accent != null
            ? accent!.withValues(alpha: isDark ? 0.18 : 0.12)
            : scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.06),
        border: Border.all(
          color: accent != null
              ? accent!.withValues(alpha: 0.34)
              : scheme.onSurface.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaylistArtworkCollage extends StatelessWidget {
  const _PlaylistArtworkCollage({required this.tracks});

  final List<Track> tracks;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (tracks.isEmpty) {
      return Container(
        width: 140,
        height: 140,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [scheme.primary, scheme.secondary],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withValues(alpha: isDark ? 0.38 : 0.28),
              blurRadius: 28,
              spreadRadius: -2,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: scheme.secondary.withValues(alpha: isDark ? 0.28 : 0.18),
              blurRadius: 24,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: -24,
                right: -24,
                child: Transform.rotate(
                  angle: 0.4,
                  child: Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                ),
              ),
              const Icon(
                Icons.queue_music_rounded,
                size: 58,
                color: Colors.white,
              ),
            ],
          ),
        ),
      );
    }

    final artwork = _buildForegroundArtwork(isDark);

    return SizedBox(
      width: 172,
      height: 162,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: isDark ? 0.48 : 0.3,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Transform.scale(
                scale: 0.94,
                child: artwork,
              ),
            ),
          ),
          artwork,
        ],
      ),
    );
  }

  Widget _buildForegroundArtwork(bool isDark) {
    final border = Border.all(
      color: isDark
          ? Colors.white.withValues(alpha: 0.2)
          : AppColors.lightBorder.withValues(alpha: 0.9),
      width: 1.4,
    );

    if (tracks.length == 1) {
      return Container(
        width: 144,
        height: 144,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: border,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.14),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22.5),
          child: TrackArtwork(
            url: tracks.first.coverUrl,
            size: 144,
            borderRadius: 0,
            iconSize: 54,
          ),
        ),
      );
    }

    final collageTracks = _pickFourTracks(tracks);

    return Container(
      width: 146,
      height: 146,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: isDark
            ? const Color(0xFF0E1526).withValues(alpha: 0.9)
            : Colors.white.withValues(alpha: 0.95),
        border: border,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: _MosaicTile(
                    url: collageTracks[0].coverUrl,
                    topStart: 18,
                  ),
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: _MosaicTile(
                    url: collageTracks[1].coverUrl,
                    topEnd: 18,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: _MosaicTile(
                    url: collageTracks[2].coverUrl,
                    bottomStart: 18,
                  ),
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: _MosaicTile(
                    url: collageTracks[3].coverUrl,
                    bottomEnd: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Track> _pickFourTracks(List<Track> source) {
    final withCovers = source.where((t) => t.hasCover).toList();
    final base = withCovers.isNotEmpty ? withCovers : source;
    if (base.length >= 4) return base.take(4).toList();
    if (base.length == 3) return [base[0], base[1], base[2], base[0]];
    if (base.length == 2) return [base[0], base[1], base[1], base[0]];
    return [base[0], base[0], base[0], base[0]];
  }
}

class _MosaicTile extends StatelessWidget {
  const _MosaicTile({
    required this.url,
    this.topStart = 6,
    this.topEnd = 6,
    this.bottomStart = 6,
    this.bottomEnd = 6,
  });

  final String url;
  final double topStart;
  final double topEnd;
  final double bottomStart;
  final double bottomEnd;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadiusDirectional.only(
        topStart: Radius.circular(topStart),
        topEnd: Radius.circular(topEnd),
        bottomStart: Radius.circular(bottomStart),
        bottomEnd: Radius.circular(bottomEnd),
      ),
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: TrackArtwork(
          url: url,
          size: 72,
          borderRadius: 0,
          iconSize: 28,
        ),
      ),
    );
  }
}
