import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_exception.dart';
import '../core/utils/formatters.dart';
import '../models/track.dart';
import '../providers/playlists_provider.dart';
import 'playlist_form_dialog.dart';

Future<void> showAddToPlaylistSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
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

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'افزودن به پلی‌لیست',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton.icon(
                  onPressed: _createAndAdd,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('پلی‌لیست جدید'),
                ),
              ],
            ),
            Text(
              '${widget.track.title} — ${widget.track.artist}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.65)),
            ),
            const SizedBox(height: 12),
            if (state.isLoading && state.playlists.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.error != null && state.playlists.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(state.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => ref.read(playlistsProvider.notifier).load(force: true),
                      child: const Text('تلاش مجدد'),
                    ),
                  ],
                ),
              )
            else if (state.playlists.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  children: [
                    Text(
                      'هنوز پلی‌لیستی نساخته‌اید',
                      style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.7)),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _createAndAdd,
                      icon: const Icon(Icons.playlist_add_rounded),
                      label: const Text('ساخت اولین پلی‌لیست'),
                    ),
                  ],
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: state.playlists.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final playlist = state.playlists[index];
                    final busy = _addingPlaylistId == playlist.id;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.queue_music_rounded, color: scheme.primary),
                      ),
                      title: Text(playlist.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                        '${formatCount(playlist.trackCount)} قطعه',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add_circle_outline_rounded),
                      onTap: busy ? null : () => _addTo(playlist.id, playlist.name),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
