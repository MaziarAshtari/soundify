import 'package:dio/dio.dart';

import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../../models/paginated.dart';
import '../../models/track.dart';

enum TrackOrdering {
  newest('-created_at', 'جدیدترین'),
  oldest('created_at', 'قدیمی‌ترین'),
  titleAsc('title', 'عنوان (الف تا ی)'),
  titleDesc('-title', 'عنوان (ی تا الف)'),
  shortest('duration', 'کوتاه‌ترین'),
  longest('-duration', 'طولانی‌ترین');

  const TrackOrdering(this.value, this.label);

  final String value;
  final String label;
}

class TrackRepository {
  TrackRepository(this._api);

  final ApiClient _api;

  Future<Paginated<Track>> getTracks({
    String? query,
    String? artist,
    TrackOrdering ordering = TrackOrdering.newest,
    int page = 1,
    int pageSize = ApiConfig.defaultPageSize,
    CancelToken? cancelToken,
  }) async {
    final data = await _api.get(
      '/tracks',
      query: {
        'q': query,
        'artist': artist,
        'ordering': ordering.value,
        'page': page,
        'page_size': pageSize,
      },
      cancelToken: cancelToken,
    );
    return Paginated.fromJson(data, Track.fromJson);
  }

  Future<Paginated<Track>> getFeatured({int page = 1, int pageSize = ApiConfig.defaultPageSize}) async {
    final data = await _api.get('/tracks/featured', query: {'page': page, 'page_size': pageSize});
    return Paginated.fromJson(data, Track.fromJson);
  }

  Future<Track> getTrack(String id) async {
    final data = await _api.get('/tracks/$id');
    return Track.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
