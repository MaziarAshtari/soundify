import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_exception.dart';
import '../data/repositories/favorite_repository.dart';
import '../models/track.dart';
import 'core_providers.dart';

class FavoritesState {
  const FavoritesState({
    this.tracks = const [],
    this.ids = const {},
    this.pendingIds = const {},
    this.isLoading = false,
    this.error,
  });

  final List<Track> tracks;
  final Set<String> ids;
  final Set<String> pendingIds;
  final bool isLoading;
  final String? error;

  bool isFavorite(String trackId) => ids.contains(trackId);

  FavoritesState copyWith({
    List<Track>? tracks,
    Set<String>? ids,
    Set<String>? pendingIds,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return FavoritesState(
      tracks: tracks ?? this.tracks,
      ids: ids ?? this.ids,
      pendingIds: pendingIds ?? this.pendingIds,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class FavoritesNotifier extends StateNotifier<FavoritesState> {
  FavoritesNotifier(this._repo) : super(const FavoritesState());

  final FavoriteRepository _repo;

  Future<void> load({bool force = false}) async {
    if (state.isLoading) return;
    if (!force && state.tracks.isNotEmpty) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repo.getAllFavorites();
      state = state.copyWith(
        tracks: items,
        ids: items.map((e) => e.id).toSet(),
        isLoading: false,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: errorMessageOf(e));
    }
  }

  Future<String?> toggle(Track track) async {
    if (state.pendingIds.contains(track.id)) return null;
    final wasFav = state.ids.contains(track.id);
    final prevTracks = state.tracks;
    final prevIds = state.ids;

    final nextIds = Set<String>.from(prevIds);
    final nextTracks = List<Track>.from(prevTracks);
    if (wasFav) {
      nextIds.remove(track.id);
      nextTracks.removeWhere((t) => t.id == track.id);
    } else {
      nextIds.add(track.id);
      nextTracks.removeWhere((t) => t.id == track.id);
      nextTracks.insert(0, track.copyWith(isFavorite: true));
    }

    state = state.copyWith(
      ids: nextIds,
      tracks: nextTracks,
      pendingIds: {...state.pendingIds, track.id},
    );

    try {
      if (wasFav) {
        await _repo.remove(track.id);
      } else {
        await _repo.add(track.id);
      }
      final updatedPending = Set<String>.from(state.pendingIds)..remove(track.id);
      state = state.copyWith(pendingIds: updatedPending);
      return null;
    } catch (e) {
      final updatedPending = Set<String>.from(state.pendingIds)..remove(track.id);
      state = state.copyWith(tracks: prevTracks, ids: prevIds, pendingIds: updatedPending);
      return errorMessageOf(e);
    }
  }

  void reset() {
    state = const FavoritesState();
  }
}

final favoritesProvider = StateNotifierProvider<FavoritesNotifier, FavoritesState>((ref) {
  return FavoritesNotifier(ref.watch(favoriteRepositoryProvider));
});
