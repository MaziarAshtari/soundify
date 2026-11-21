import '../../core/network/api_client.dart';
import '../../core/storage/token_storage.dart';
import '../../models/auth_models.dart';

class AuthRepository {
  AuthRepository(this._api, this._tokens);

  final ApiClient _api;
  final TokenStorage _tokens;

  Future<void> register({
    required String email,
    required String username,
    required String password,
    String? displayName,
  }) async {
    await _api.post(
      '/auth/register',
      data: {
        'email': email,
        'username': username,
        'password': password,
        if (displayName != null && displayName.trim().isNotEmpty) 'display_name': displayName.trim(),
      },
      options: ApiClient.publicOptions,
    );
  }

  Future<LoginResult> login({required String email, required String password}) async {
    final data = await _api.post(
      '/auth/login',
      data: {'email': email, 'password': password},
      options: ApiClient.publicOptions,
    );
    final result = LoginResult.fromJson(Map<String, dynamic>.from(data as Map));
    await _tokens.saveTokens(access: result.access, refresh: result.refresh);
    return result;
  }

  Future<CodeDelivery> requestOtp(String email) async {
    final data = await _api.post('/auth/otp/request', data: {'email': email}, options: ApiClient.publicOptions);
    return CodeDelivery.fromJson(data);
  }

  Future<OtpVerification> verifyOtp({required String email, required String code}) async {
    final data = await _api.post(
      '/auth/otp/verify',
      data: {'email': email, 'code': code},
      options: ApiClient.publicOptions,
    );
    final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    LoginResult? login;
    if (map['access'] != null && map['refresh'] != null) {
      login = LoginResult.fromJson(map);
      await _tokens.saveTokens(access: login.access, refresh: login.refresh);
    }
    return OtpVerification(verified: map['verified'] != false, login: login);
  }

  Future<CodeDelivery> requestPasswordReset(String email) async {
    final data = await _api.post(
      '/auth/password/reset/request',
      data: {'email': email},
      options: ApiClient.publicOptions,
    );
    return CodeDelivery.fromJson(data);
  }

  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _api.post(
      '/auth/password/reset/confirm',
      data: {'email': email, 'code': code, 'new_password': newPassword},
      options: ApiClient.publicOptions,
    );
  }

  Future<bool> refreshSession() async {
    final token = await _api.authInterceptor.refreshAccessToken();
    return token != null;
  }

  Future<void> logout() async {
    final refresh = await _tokens.readRefreshToken();
    try {
      await _api.post('/auth/logout', data: {'refresh': ?refresh});
    } catch (_) {
    } finally {
      await _tokens.clearTokens();
    }
  }
}
