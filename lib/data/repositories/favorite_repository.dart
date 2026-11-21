import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../models/paginated.dart';
import '../../models/track.dart';

class FavoriteRepository {
  FavoriteRepository(this._api);

  final ApiClient _api;

  Future<Paginated<Track>> getFavorites({int page = 1, int pageSize = ApiConfig.maxPageSize}) async {
    final data = await _api.get('/favorites', query: {'page': page, 'page_size': pageSize});
    return Paginated.fromJson(data, (json) => Track.fromJson(json).copyWith(isFavorite: true));
  }

  Future<List<Track>> getAllFavorites() async {
    final all = <Track>[];
    var page = 1;
    while (true) {
      final result = await getFavorites(page: page);
      all.addAll(result.results);
      if (!result.hasMore || result.results.isEmpty || page >= 20) break;
      page++;
    }
    return all;
  }

  Future<void> add(String trackId) async {
    try {
      await _api.post('/favorites', data: {'track_id': trackId});
    } on ApiException catch (e) {
      if (e.code == 'already_favorited' || e.statusCode == 409) return;
      rethrow;
    }
  }

  Future<void> remove(String trackId) async {
    try {
      await _api.delete('/favorites/$trackId');
    } on ApiException catch (e) {
      if (e.statusCode == 404) return;
      rethrow;
    }
  }
}
