import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../storage/token_storage.dart';
import 'jwt_utils.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required Dio dio,
    required TokenStorage tokenStorage,
    required void Function() onSessionExpired,
  })  : _dio = dio,
        _tokenStorage = tokenStorage,
        _onSessionExpired = onSessionExpired;

  static const String skipAuthKey = 'skip_auth';
  static const String _retriedKey = 'auth_retried';

  final Dio _dio;
  final TokenStorage _tokenStorage;
  final void Function() _onSessionExpired;

  Future<String?>? _refreshing;

  late final Dio _refreshDio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      sendTimeout: ApiConfig.sendTimeout,
      contentType: Headers.jsonContentType,
      headers: const {'Accept': 'application/json'},
    ),
  );

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (options.extra[skipAuthKey] == true) {
      handler.next(options);
      return;
    }
    var access = await _tokenStorage.readAccessToken();
    if (access != null && JwtUtils.isExpiringSoon(access)) {
      final refreshed = await refreshAccessToken();
      access = refreshed ?? await _tokenStorage.readAccessToken();
    }
    if (access != null && access.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $access';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    final unauthorized = err.response?.statusCode == 401;
    if (!unauthorized || options.extra[skipAuthKey] == true || options.extra[_retriedKey] == true) {
      handler.next(err);
      return;
    }
    final refresh = await _tokenStorage.readRefreshToken();
    if (refresh == null) {
      handler.next(err);
      return;
    }
    final usedHeader = options.headers['Authorization'];
    final currentAccess = await _tokenStorage.readAccessToken();
    String? newAccess;
    if (currentAccess != null && usedHeader != 'Bearer $currentAccess') {
      newAccess = currentAccess;
    } else {
      newAccess = await refreshAccessToken();
    }
    if (newAccess == null) {
      handler.next(err);
      return;
    }
    try {
      options.extra[_retriedKey] = true;
      options.headers['Authorization'] = 'Bearer $newAccess';
      final response = await _dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<String?> refreshAccessToken() {
    final pending = _refreshing;
    if (pending != null) return pending;
    final future = _performRefresh().whenComplete(() => _refreshing = null);
    _refreshing = future;
    return future;
  }

  Future<String?> _performRefresh() async {
    final refresh = await _tokenStorage.readRefreshToken();
    if (refresh == null || refresh.isEmpty) return null;
    try {
      final response = await _refreshDio.post<dynamic>('/auth/token/refresh', data: {'refresh': refresh});
      final data = response.data;
      if (data is! Map) return null;
      final access = data['access']?.toString();
      final newRefresh = data['refresh']?.toString() ?? refresh;
      if (access == null || access.isEmpty) return null;
      await _tokenStorage.saveTokens(access: access, refresh: newRefresh);
      return access;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 400 || status == 401 || status == 403) {
        await _tokenStorage.clearTokens();
        _onSessionExpired();
      }
      return null;
    }
  }
}
