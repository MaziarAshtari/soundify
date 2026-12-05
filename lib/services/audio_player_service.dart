import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../models/track.dart';

class AudioPlayerService {
  AudioPlayerService() : player = AudioPlayer();

  final AudioPlayer player;
  bool _sessionConfigured = false;
  List<Track> _queue = const [];

  List<Track> get queue => _queue;

  Future<void> _ensureSession() async {
    if (_sessionConfigured) return;
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    _sessionConfigured = true;
  }

  Future<void> playQueue(List<Track> tracks, {int initialIndex = 0}) async {
    if (tracks.isEmpty) return;
    await _ensureSession();
    _queue = List<Track>.unmodifiable(tracks);
    final safeIndex = initialIndex.clamp(0, tracks.length - 1);
    final sources = tracks
        .map(
          (track) => AudioSource.uri(
            Uri.parse(track.streamUrl),
            tag: track.toMediaItem(),
          ),
        )
        .toList();
    await player.setAudioSources(
      sources,
      initialIndex: safeIndex,
      initialPosition: Duration.zero,
    );
    await player.play();
  }

  Future<void> addToQueue(Track track) async {
    if (_queue.isEmpty) {
      await playQueue([track]);
      return;
    }
    if (_queue.any((item) => item.id == track.id)) return;
    _queue = List<Track>.unmodifiable([..._queue, track]);
    await player.addAudioSource(
      AudioSource.uri(Uri.parse(track.streamUrl), tag: track.toMediaItem()),
    );
  }

  Future<void> play() => player.play();

  Future<void> pause() => player.pause();

  Future<void> togglePlayPause() async {
    if (player.playing) {
      await player.pause();
    } else {
      if (player.processingState == ProcessingState.completed) {
        await player.seek(Duration.zero, index: 0);
      }
      await player.play();
    }
  }

  Future<void> seek(Duration position) => player.seek(position);

  Future<void> skipToIndex(int index) async {
    if (index < 0 || index >= _queue.length) return;
    await player.seek(Duration.zero, index: index);
    if (!player.playing) await player.play();
  }

  Future<void> next() async {
    if (player.hasNext) {
      await player.seekToNext();
      if (!player.playing) await player.play();
    }
  }

  Future<void> previous() async {
    if (player.position.inSeconds > 3) {
      await player.seek(Duration.zero);
      return;
    }
    if (player.hasPrevious) {
      await player.seekToPrevious();
      if (!player.playing) await player.play();
    } else {
      await player.seek(Duration.zero);
    }
  }

  Future<void> toggleShuffle() async {
    final nextValue = !player.shuffleModeEnabled;
    if (nextValue) {
      await player.shuffle();
    }
    await player.setShuffleModeEnabled(nextValue);
  }

  Future<void> cycleLoopMode() async {
    final nextMode = switch (player.loopMode) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    await player.setLoopMode(nextMode);
  }

  Future<void> stop() async {
    _queue = const [];
    await player.stop();
    await player.clearAudioSources();
  }

  Future<void> dispose() => player.dispose();
}
