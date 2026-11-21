import '../../core/network/api_client.dart';
import '../../models/user.dart';

class UserRepository {
  UserRepository(this._api);

  final ApiClient _api;

  Future<User> me() async {
    final data = await _api.get('/users/me');
    return User.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<User> update({String? displayName, String? avatarUrl}) async {
    final data = await _api.patch(
      '/users/me',
      data: {
        'display_name': ?displayName,
        'avatar_url': ?avatarUrl,
      },
    );
    return User.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
