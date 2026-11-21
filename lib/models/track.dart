import 'package:just_audio_background/just_audio_background.dart';

import '../core/config/api_config.dart';

class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.coverUrl,
    required this.duration,
    required this.streamUrl,
    this.isFavorite = false,
    this.position,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final String coverUrl;
  final int duration;
  final String streamUrl;
  final bool isFavorite;
  final int? position;

  Duration get durationValue => Duration(seconds: duration);

  bool get hasCover => coverUrl.isNotEmpty;

  factory Track.fromJson(Map<String, dynamic> json) {
    final id = json['id'].toString();
    final stream = json['stream_url']?.toString();
    return Track(
      id: id,
      title: (json['title'] ?? 'بدون عنوان').toString(),
      artist: (json['artist'] ?? 'ناشناس').toString(),
      album: (json['album'] ?? '').toString(),
      coverUrl: (json['cover_url'] ?? '').toString(),
      duration: (json['duration'] as num?)?.toInt() ?? 0,
      streamUrl: stream == null || stream.isEmpty ? '${ApiConfig.baseUrl}/tracks/$id/stream/' : stream,
      isFavorite: json['is_favorite'] == true,
      position: (json['position'] as num?)?.toInt(),
    );
  }

  MediaItem toMediaItem() {
    return MediaItem(
      id: id,
      title: title,
      artist: artist,
      album: album.isEmpty ? null : album,
      artUri: hasCover ? Uri.tryParse(coverUrl) : null,
      duration: duration > 0 ? durationValue : null,
      extras: {
        'stream_url': streamUrl,
        'cover_url': coverUrl,
        'duration': duration,
      },
    );
  }

  factory Track.fromMediaItem(MediaItem item) {
    final extras = item.extras ?? const {};
    return Track(
      id: item.id,
      title: item.title,
      artist: item.artist ?? 'ناشناس',
      album: item.album ?? '',
      coverUrl: (extras['cover_url'] ?? item.artUri?.toString() ?? '').toString(),
      duration: (extras['duration'] as num?)?.toInt() ?? item.duration?.inSeconds ?? 0,
      streamUrl: (extras['stream_url'] ?? '${ApiConfig.baseUrl}/tracks/${item.id}/stream/').toString(),
    );
  }

  Track copyWith({bool? isFavorite}) {
    return Track(
      id: id,
      title: title,
      artist: artist,
      album: album,
      coverUrl: coverUrl,
      duration: duration,
      streamUrl: streamUrl,
      isFavorite: isFavorite ?? this.isFavorite,
      position: position,
    );
  }

  @override
  bool operator ==(Object other) => other is Track && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
