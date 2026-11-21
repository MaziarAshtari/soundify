import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../../models/paginated.dart';
import '../../models/playlist.dart';

class PlaylistRepository {
  PlaylistRepository(this._api);

  final ApiClient _api;

  Future<Paginated<Playlist>> getPlaylists({int page = 1, int pageSize = ApiConfig.maxPageSize}) async {
    final data = await _api.get('/playlists', query: {'page': page, 'page_size': pageSize});
    return Paginated.fromJson(data, Playlist.fromJson);
  }

  Future<List<Playlist>> getAllPlaylists() async {
    final all = <Playlist>[];
    var page = 1;
    while (true) {
      final result = await getPlaylists(page: page);
      all.addAll(result.results);
      if (!result.hasMore || result.results.isEmpty || page >= 20) break;
      page++;
    }
    return all;
  }

  Future<Playlist> getPlaylist(int id) async {
    final data = await _api.get('/playlists/$id');
    return Playlist.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Playlist> create({required String name, String description = '', bool isPublic = false}) async {
    final data = await _api.post(
      '/playlists',
      data: {'name': name, 'description': description, 'is_public': isPublic},
    );
    return Playlist.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Playlist> update(int id, {String? name, String? description, bool? isPublic}) async {
    final data = await _api.patch(
      '/playlists/$id',
      data: {
        'name': ?name,
        'description': ?description,
        'is_public': ?isPublic,
      },
    );
    return Playlist.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> delete(int id) async {
    await _api.delete('/playlists/$id');
  }

  Future<void> addTrack(int playlistId, String trackId) async {
    await _api.post('/playlists/$playlistId/tracks', data: {'track_id': trackId});
  }

  Future<void> removeTrack(int playlistId, String trackId) async {
    await _api.delete('/playlists/$playlistId/tracks/$trackId');
  }
}
