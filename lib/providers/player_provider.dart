import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../models/track.dart';
import '../services/audio_player_service.dart';
import 'core_providers.dart';

class AudioPlayerUiState {
  const AudioPlayerUiState({
    this.currentTrack,
    this.queue = const [],
    this.currentIndex = 0,
    this.isPlaying = false,
    this.isBuffering = false,
    this.position = Duration.zero,
    this.bufferedPosition = Duration.zero,
    this.duration = Duration.zero,
    this.shuffleEnabled = false,
    this.loopMode = LoopMode.off,
    this.hasNext = false,
    this.hasPrevious = false,
    this.errorMessage,
  });

  final Track? currentTrack;
  final List<Track> queue;
  final int currentIndex;
  final bool isPlaying;
  final bool isBuffering;
  final Duration position;
  final Duration bufferedPosition;
  final Duration duration;
  final bool shuffleEnabled;
  final LoopMode loopMode;
  final bool hasNext;
  final bool hasPrevious;
  final String? errorMessage;

  bool get hasTrack => currentTrack != null;

  Duration get effectiveDuration {
    if (duration > Duration.zero) return duration;
    return currentTrack?.durationValue ?? Duration.zero;
  }

  double get progress {
    final total = effectiveDuration.inMilliseconds;
    if (total <= 0) return 0;
    return (position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  AudioPlayerUiState copyWith({
    Track? currentTrack,
    bool clearTrack = false,
    List<Track>? queue,
    int? currentIndex,
    bool? isPlaying,
    bool? isBuffering,
    Duration? position,
    Duration? bufferedPosition,
    Duration? duration,
    bool? shuffleEnabled,
    LoopMode? loopMode,
    bool? hasNext,
    bool? hasPrevious,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AudioPlayerUiState(
      currentTrack: clearTrack ? null : (currentTrack ?? this.currentTrack),
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      position: position ?? this.position,
      bufferedPosition: bufferedPosition ?? this.bufferedPosition,
      duration: duration ?? this.duration,
      shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
      loopMode: loopMode ?? this.loopMode,
      hasNext: hasNext ?? this.hasNext,
      hasPrevious: hasPrevious ?? this.hasPrevious,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class PlayerNotifier extends StateNotifier<AudioPlayerUiState> {
  PlayerNotifier(this._service) : super(const AudioPlayerUiState()) {
    _bind();
  }

  final AudioPlayerService _service;
  final List<StreamSubscription<dynamic>> _subs = [];

  void _bind() {
    final player = _service.player;

    _subs.add(
      player.playerStateStream.listen((ps) {
        final buffering = ps.processingState == ProcessingState.loading ||
            ps.processingState == ProcessingState.buffering;
        state = state.copyWith(
          isPlaying: ps.playing && ps.processingState != ProcessingState.completed,
          isBuffering: buffering,
          hasNext: player.hasNext,
          hasPrevious: player.hasPrevious,
        );
      }),
    );

    _subs.add(
      player.positionStream.listen((pos) {
        state = state.copyWith(position: pos);
      }),
    );

    _subs.add(
      player.bufferedPositionStream.listen((buf) {
        state = state.copyWith(bufferedPosition: buf);
      }),
    );

    _subs.add(
      player.durationStream.listen((dur) {
        if (dur != null) {
          state = state.copyWith(duration: dur);
        }
      }),
    );

    _subs.add(
      player.sequenceStateStream.listen((seq) {
        final currentSource = seq.currentSource;
        Track? activeTrack;
        if (currentSource?.tag is MediaItem) {
          activeTrack = Track.fromMediaItem(currentSource!.tag as MediaItem);
        }
        final tracks = seq.sequence
            .map((s) => s.tag)
            .whereType<MediaItem>()
            .map(Track.fromMediaItem)
            .toList();
        state = state.copyWith(
          currentTrack: activeTrack,
          clearTrack: activeTrack == null,
          queue: tracks.isNotEmpty ? tracks : _service.queue,
          currentIndex: seq.currentIndex ?? 0,
          hasNext: player.hasNext,
          hasPrevious: player.hasPrevious,
          shuffleEnabled: seq.shuffleModeEnabled,
          loopMode: seq.loopMode,
        );
      }),
    );

    _subs.add(
      player.shuffleModeEnabledStream.listen((enabled) {
        state = state.copyWith(
          shuffleEnabled: enabled,
          hasNext: player.hasNext,
          hasPrevious: player.hasPrevious,
        );
      }),
    );

    _subs.add(
      player.loopModeStream.listen((mode) {
        state = state.copyWith(
          loopMode: mode,
          hasNext: player.hasNext,
          hasPrevious: player.hasPrevious,
        );
      }),
    );

    _subs.add(
      player.playbackEventStream.listen(
        (_) {},
        onError: (Object error, StackTrace stack) {
          state = state.copyWith(
            isBuffering: false,
            isPlaying: false,
            errorMessage: 'خطا در پخش صوت. اتصال اینترنت را بررسی کنید.',
          );
        },
      ),
    );
  }

  Future<void> playTracks(List<Track> tracks, {int initialIndex = 0}) async {
    if (tracks.isEmpty) return;
    final safeIndex = initialIndex.clamp(0, tracks.length - 1);
    state = state.copyWith(
      currentTrack: tracks[safeIndex],
      queue: tracks,
      currentIndex: safeIndex,
      isBuffering: true,
      position: Duration.zero,
      bufferedPosition: Duration.zero,
      duration: tracks[safeIndex].durationValue,
      clearError: true,
    );
    try {
      await _service.playQueue(tracks, initialIndex: safeIndex);
    } catch (_) {
      state = state.copyWith(
        isBuffering: false,
        isPlaying: false,
        errorMessage: 'پخش این قطعه با خطا مواجه شد. دوباره تلاش کنید.',
      );
    }
  }

  Future<void> playSingle(Track track, {List<Track>? contextList}) {
    final list = (contextList != null && contextList.isNotEmpty) ? contextList : [track];
    final idx = list.indexWhere((t) => t.id == track.id);
    if (idx < 0) {
      return playTracks([track, ...list], initialIndex: 0);
    }
    return playTracks(list, initialIndex: idx);
  }

  Future<void> addToQueue(Track track) async {
    try {
      await _service.addToQueue(track);
      state = state.copyWith(queue: _service.queue, hasNext: _service.player.hasNext);
    } catch (_) {
      state = state.copyWith(errorMessage: 'افزودن به صف پخش ناموفق بود.');
    }
  }

  Future<void> togglePlayPause() async {
    try {
      state = state.copyWith(clearError: true);
      await _service.togglePlayPause();
    } catch (_) {
      state = state.copyWith(errorMessage: 'خطا در تغییر وضعیت پخش.');
    }
  }

  Future<void> seek(Duration position) async {
    state = state.copyWith(position: position);
    await _service.seek(position);
  }

  Future<void> next() => _service.next();

  Future<void> previous() => _service.previous();

  Future<void> skipToIndex(int index) => _service.skipToIndex(index);

  Future<void> toggleShuffle() => _service.toggleShuffle();

  Future<void> cycleLoopMode() => _service.cycleLoopMode();

  Future<void> stop() async {
    state = const AudioPlayerUiState();
    try {
      await _service.stop();
    } finally {
      state = const AudioPlayerUiState();
    }
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    super.dispose();
  }
}

final playerProvider = StateNotifierProvider<PlayerNotifier, AudioPlayerUiState>((ref) {
  return PlayerNotifier(ref.watch(audioPlayerServiceProvider));
});
