import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_exception.dart';
import '../data/repositories/playlist_repository.dart';
import '../models/playlist.dart';
import 'core_providers.dart';

class PlaylistsState {
  const PlaylistsState({
    this.playlists = const [],
    this.isLoading = false,
    this.error,
  });

  final List<Playlist> playlists;
  final bool isLoading;
  final String? error;

  PlaylistsState copyWith({
    List<Playlist>? playlists,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return PlaylistsState(
      playlists: playlists ?? this.playlists,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class PlaylistsNotifier extends StateNotifier<PlaylistsState> {
  PlaylistsNotifier(this._repo) : super(const PlaylistsState());

  final PlaylistRepository _repo;

  Future<void> load({bool force = false}) async {
    if (state.isLoading) return;
    if (!force && state.playlists.isNotEmpty) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repo.getAllPlaylists();
      state = state.copyWith(playlists: items, isLoading: false, clearError: true);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: errorMessageOf(e));
    }
  }

  Future<Playlist> create({
    required String name,
    String description = '',
    bool isPublic = false,
  }) async {
    final created = await _repo.create(
      name: name.trim(),
      description: description.trim(),
      isPublic: isPublic,
    );
    state = state.copyWith(playlists: [created, ...state.playlists]);
    return created;
  }

  Future<Playlist> update(
    int id, {
    required String name,
    required String description,
    bool? isPublic,
  }) async {
    final updated = await _repo.update(
      id,
      name: name.trim(),
      description: description.trim(),
      isPublic: isPublic,
    );
    state = state.copyWith(
      playlists: state.playlists.map((p) => p.id == id ? updated : p).toList(),
    );
    return updated;
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    state = state.copyWith(
      playlists: state.playlists.where((p) => p.id != id).toList(),
    );
  }

  Future<void> addTrack(int playlistId, String trackId) async {
    await _repo.addTrack(playlistId, trackId);
    state = state.copyWith(
      playlists: state.playlists
          .map((p) => p.id == playlistId ? p.copyWith(trackCount: p.trackCount + 1) : p)
          .toList(),
    );
  }

  Future<void> removeTrack(int playlistId, String trackId) async {
    await _repo.removeTrack(playlistId, trackId);
    state = state.copyWith(
      playlists: state.playlists
          .map(
            (p) => p.id == playlistId
                ? p.copyWith(trackCount: (p.trackCount - 1).clamp(0, 100000))
                : p,
          )
          .toList(),
    );
  }

  void syncTrackCount(int playlistId, int count) {
    state = state.copyWith(
      playlists: state.playlists
          .map((p) => p.id == playlistId ? p.copyWith(trackCount: count) : p)
          .toList(),
    );
  }

  void reset() {
    state = const PlaylistsState();
  }
}

final playlistsProvider = StateNotifierProvider<PlaylistsNotifier, PlaylistsState>((ref) {
  return PlaylistsNotifier(ref.watch(playlistRepositoryProvider));
});

final playlistDetailProvider = FutureProvider.autoDispose.family<Playlist, int>((ref, id) {
  return ref.watch(playlistRepositoryProvider).getPlaylist(id);
});
