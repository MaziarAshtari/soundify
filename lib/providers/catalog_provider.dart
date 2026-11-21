import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/api_config.dart';
import '../core/network/api_exception.dart';
import '../data/repositories/track_repository.dart';
import '../models/track.dart';
import 'core_providers.dart';

class FeaturedState {
  const FeaturedState({
    this.tracks = const [],
    this.isLoading = false,
    this.error,
  });

  final List<Track> tracks;
  final bool isLoading;
  final String? error;

  FeaturedState copyWith({
    List<Track>? tracks,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return FeaturedState(
      tracks: tracks ?? this.tracks,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class FeaturedNotifier extends StateNotifier<FeaturedState> {
  FeaturedNotifier(this._repo) : super(const FeaturedState());

  final TrackRepository _repo;

  Future<void> load({bool force = false}) async {
    if (state.isLoading) return;
    if (!force && state.tracks.isNotEmpty) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _repo.getFeatured(page: 1, pageSize: ApiConfig.defaultPageSize);
      state = state.copyWith(tracks: result.results, isLoading: false, clearError: true);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: errorMessageOf(e));
    }
  }
}

class TracksState {
  const TracksState({
    this.tracks = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.page = 1,
    this.totalCount = 0,
    this.ordering = TrackOrdering.newest,
    this.selectedArtist,
    this.error,
  });

  final List<Track> tracks;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int page;
  final int totalCount;
  final TrackOrdering ordering;
  final String? selectedArtist;
  final String? error;

  TracksState copyWith({
    List<Track>? tracks,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    int? page,
    int? totalCount,
    TrackOrdering? ordering,
    String? selectedArtist,
    bool clearArtist = false,
    String? error,
    bool clearError = false,
  }) {
    return TracksState(
      tracks: tracks ?? this.tracks,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      page: page ?? this.page,
      totalCount: totalCount ?? this.totalCount,
      ordering: ordering ?? this.ordering,
      selectedArtist: clearArtist ? null : (selectedArtist ?? this.selectedArtist),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class TracksNotifier extends StateNotifier<TracksState> {
  TracksNotifier(this._repo) : super(const TracksState());

  final TrackRepository _repo;

  Future<void> load({bool force = false}) async {
    if (state.isLoading) return;
    if (!force && state.tracks.isNotEmpty) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _repo.getTracks(
        ordering: state.ordering,
        artist: state.selectedArtist,
        page: 1,
        pageSize: ApiConfig.defaultPageSize,
      );
      state = state.copyWith(
        tracks: result.results,
        isLoading: false,
        hasMore: result.hasMore,
        page: 1,
        totalCount: result.count,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: errorMessageOf(e));
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      final nextPage = state.page + 1;
      final result = await _repo.getTracks(
        ordering: state.ordering,
        artist: state.selectedArtist,
        page: nextPage,
        pageSize: ApiConfig.defaultPageSize,
      );
      final existing = state.tracks.map((e) => e.id).toSet();
      final merged = [
        ...state.tracks,
        ...result.results.where((t) => !existing.contains(t.id)),
      ];
      state = state.copyWith(
        tracks: merged,
        isLoadingMore: false,
        hasMore: result.hasMore,
        page: nextPage,
        totalCount: result.count,
      );
    } catch (_) {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> setOrdering(TrackOrdering ordering) async {
    if (state.ordering == ordering) return;
    state = state.copyWith(ordering: ordering, tracks: const [], hasMore: false);
    await load(force: true);
  }

  Future<void> setArtist(String? artist) async {
    if (state.selectedArtist == artist) return;
    state = state.copyWith(
      selectedArtist: artist,
      clearArtist: artist == null,
      tracks: const [],
      hasMore: false,
    );
    await load(force: true);
  }
}

class SearchState {
  const SearchState({
    this.query = '',
    this.results = const [],
    this.isLoading = false,
    this.hasSearched = false,
    this.error,
    this.recentQueries = const [],
  });

  final String query;
  final List<Track> results;
  final bool isLoading;
  final bool hasSearched;
  final String? error;
  final List<String> recentQueries;

  SearchState copyWith({
    String? query,
    List<Track>? results,
    bool? isLoading,
    bool? hasSearched,
    String? error,
    bool clearError = false,
    List<String>? recentQueries,
  }) {
    return SearchState(
      query: query ?? this.query,
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
      hasSearched: hasSearched ?? this.hasSearched,
      error: clearError ? null : (error ?? this.error),
      recentQueries: recentQueries ?? this.recentQueries,
    );
  }
}

class SearchNotifier extends StateNotifier<SearchState> {
  SearchNotifier(this._repo) : super(const SearchState());

  final TrackRepository _repo;
  Timer? _debounce;
  CancelToken? _cancelToken;

  void onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _cancelToken?.cancel();
      state = state.copyWith(
        query: '',
        results: const [],
        isLoading: false,
        hasSearched: false,
        clearError: true,
      );
      return;
    }
    state = state.copyWith(query: trimmed, isLoading: true, clearError: true);
    _debounce = Timer(const Duration(milliseconds: 450), () => _execute(trimmed));
  }

  Future<void> searchNow(String value) async {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      onQueryChanged('');
      return;
    }
    state = state.copyWith(query: trimmed, isLoading: true, clearError: true);
    await _execute(trimmed);
  }

  Future<void> retry() async {
    if (state.query.isNotEmpty) {
      await searchNow(state.query);
    }
  }

  void clear() => onQueryChanged('');

  void removeRecent(String item) {
    state = state.copyWith(
      recentQueries: state.recentQueries.where((q) => q != item).toList(),
    );
  }

  Future<void> _execute(String query) async {
    _cancelToken?.cancel();
    final token = CancelToken();
    _cancelToken = token;
    try {
      final result = await _repo.getTracks(
        query: query,
        page: 1,
        pageSize: 30,
        cancelToken: token,
      );
      if (token.isCancelled || state.query != query) return;
      final updatedRecent = [
        query,
        ...state.recentQueries.where((q) => q.toLowerCase() != query.toLowerCase()),
      ].take(8).toList();
      state = state.copyWith(
        results: result.results,
        isLoading: false,
        hasSearched: true,
        clearError: true,
        recentQueries: updatedRecent,
      );
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.cancelled) return;
      state = state.copyWith(isLoading: false, hasSearched: true, error: e.message);
    } catch (e) {
      if (token.isCancelled) return;
      state = state.copyWith(isLoading: false, hasSearched: true, error: errorMessageOf(e));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _cancelToken?.cancel();
    super.dispose();
  }
}

final featuredTracksProvider = StateNotifierProvider<FeaturedNotifier, FeaturedState>((ref) {
  return FeaturedNotifier(ref.watch(trackRepositoryProvider));
});

final tracksProvider = StateNotifierProvider<TracksNotifier, TracksState>((ref) {
  return TracksNotifier(ref.watch(trackRepositoryProvider));
});

final searchProvider = StateNotifierProvider<SearchNotifier, SearchState>((ref) {
  return SearchNotifier(ref.watch(trackRepositoryProvider));
});
