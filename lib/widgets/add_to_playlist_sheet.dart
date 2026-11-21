import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_exception.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/track.dart';
import '../providers/playlists_provider.dart';
import 'playlist_form_dialog.dart';
import 'premium_ui.dart';
import 'track_artwork.dart';

Future<void> showAddToPlaylistSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.62),
    builder: (context) => _AddToPlaylistSheet(track: track),
  );
}

class _AddToPlaylistSheet extends ConsumerStatefulWidget {
  const _AddToPlaylistSheet({required this.track});

  final Track track;

  @override
  ConsumerState<_AddToPlaylistSheet> createState() => _AddToPlaylistSheetState();
}

class _AddToPlaylistSheetState extends ConsumerState<_AddToPlaylistSheet> {
  int? _addingPlaylistId;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(playlistsProvider.notifier).load());
  }

  Future<void> _addTo(int playlistId, String playlistName) async {
    setState(() => _addingPlaylistId = playlistId);
    try {
      await ref.read(playlistsProvider.notifier).addTrack(playlistId, widget.track.id);
      ref.invalidate(playlistDetailProvider(playlistId));
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('به پلی‌لیست «$playlistName» اضافه شد')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _addingPlaylistId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessageOf(e))),
      );
    }
  }

  Future<void> _createAndAdd() async {
    final result = await showPlaylistFormDialog(context);
    if (result == null || !mounted) return;
    try {
      final created = await ref.read(playlistsProvider.notifier).create(
            name: result.name,
            description: result.description,
            isPublic: result.isPublic,
          );
      await _addTo(created.id, created.name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playlistsProvider);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const sheetRadius = BorderRadius.vertical(top: Radius.circular(28));

    return ClipRRect(
      borderRadius: sheetRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: sheetRadius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const [
                      Color(0xEB151D32),
                      Color(0xF50B0F1C),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.96),
                      const Color(0xF5F3F7FD),
                    ],
            ),
            border: Border(
              top: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : AppColors.lightBorder,
                width: 1,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.24)
                            : AppColors.lightBorder,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'افزودن به پلی‌لیست',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _createAndAdd,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: scheme.primary.withValues(alpha: isDark ? 0.16 : 0.11),
                              border: Border.all(
                                color: scheme.primary.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_rounded, size: 17, color: scheme.primary),
                                const SizedBox(width: 4),
                                Text(
                                  'پلی‌لیست جدید',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : AppColors.lightSurfaceHigh.withValues(alpha: 0.8),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : AppColors.lightBorder.withValues(alpha: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        TrackArtwork(
                          url: widget.track.coverUrl,
                          size: 42,
                          borderRadius: 10,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.track.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurface.withValues(alpha: 0.62),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (state.isLoading && state.playlists.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state.error != null && state.playlists.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            state.error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.8)),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: 170,
                            child: GradientButton(
                              height: 44,
                              borderRadius: 14,
                              onPressed: () =>
                                  ref.read(playlistsProvider.notifier).load(force: true),
                              child: const Text('تلاش مجدد'),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (state.playlists.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 22),
                      child: Column(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: scheme.primary.withValues(alpha: 0.14),
                              border: Border.all(
                                color: scheme.primary.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Icon(
                              Icons.queue_music_rounded,
                              size: 28,
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'هنوز پلی‌لیستی نساخته‌اید',
                            style: TextStyle(
                              fontSize: 14,
                              color: scheme.onSurface.withValues(alpha: 0.72),
                            ),
                          ),
                          const SizedBox(height: 16),
                          GradientButton(
                            height: 48,
                            borderRadius: 14,
                            onPressed: _createAndAdd,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.playlist_add_rounded, size: 20),
                                SizedBox(width: 8),
                                Text('ساخت اولین پلی‌لیست'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 330),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: state.playlists.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final playlist = state.playlists[index];
                          final busy = _addingPlaylistId == playlist.id;
                          final accents = [
                            [AppColors.primaryDark, AppColors.accentCyan],
                            [AppColors.secondaryDark, AppColors.accentPink],
                            [AppColors.accentCyan, AppColors.secondaryDark],
                          ];
                          final badgeColors = accents[index % accents.length];

                          return Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: busy ? null : () => _addTo(playlist.id, playlist.name),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.045)
                                      : Colors.white.withValues(alpha: 0.85),
                                  border: Border.all(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : AppColors.lightBorder.withValues(alpha: 0.8),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            badgeColors.first.withValues(alpha: 0.28),
                                            badgeColors.last.withValues(alpha: 0.24),
                                          ],
                                        ),
                                        border: Border.all(
                                          color: badgeColors.first.withValues(alpha: 0.4),
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.queue_music_rounded,
                                        color: badgeColors.first,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            playlist.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              color: scheme.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${formatCount(playlist.trackCount)} قطعه',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: scheme.onSurface.withValues(alpha: 0.6),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (busy)
                                      SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: scheme.primary,
                                        ),
                                      )
                                    else
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: scheme.primary.withValues(
                                            alpha: isDark ? 0.14 : 0.1,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.add_rounded,
                                          color: scheme.primary,
                                          size: 20,
                                        ),
                                      ),
                                  ],
                                ),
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
  }
}
