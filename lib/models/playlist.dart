import 'track.dart';

class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    this.description = '',
    this.isPublic = false,
    this.trackCount = 0,
    this.tracks = const [],
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String description;
  final bool isPublic;
  final int trackCount;
  final List<Track> tracks;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Playlist.fromJson(Map<String, dynamic> json) {
    final rawTracks = json['tracks'];
    final tracks = rawTracks is List
        ? rawTracks.whereType<Map>().map((e) => Track.fromJson(Map<String, dynamic>.from(e))).toList()
        : <Track>[];
    tracks.sort((a, b) => (a.position ?? 0).compareTo(b.position ?? 0));
    return Playlist(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      isPublic: json['is_public'] == true,
      trackCount: (json['track_count'] as num?)?.toInt() ?? tracks.length,
      tracks: tracks,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString().replaceFirst(' ', 'T'));
  }

  Playlist copyWith({String? name, String? description, bool? isPublic, int? trackCount, List<Track>? tracks}) {
    return Playlist(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      isPublic: isPublic ?? this.isPublic,
      trackCount: trackCount ?? this.trackCount,
      tracks: tracks ?? this.tracks,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
