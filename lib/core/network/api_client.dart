import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/api_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'auth_interceptor.dart';

class ApiClient {
  ApiClient({required TokenStorage tokenStorage, required void Function() onSessionExpired})
      : dio = Dio(
          BaseOptions(
            baseUrl: ApiConfig.baseUrl,
            connectTimeout: ApiConfig.connectTimeout,
            receiveTimeout: ApiConfig.receiveTimeout,
            sendTimeout: ApiConfig.sendTimeout,
            contentType: Headers.jsonContentType,
            responseType: ResponseType.json,
            headers: const {'Accept': 'application/json'},
          ),
        ) {
    authInterceptor = AuthInterceptor(
      dio: dio,
      tokenStorage: tokenStorage,
      onSessionExpired: onSessionExpired,
    );
    dio.interceptors.add(authInterceptor);
    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          requestBody: true,
          responseBody: false,
          logPrint: (object) => debugPrint(object.toString()),
        ),
      );
    }
  }

  final Dio dio;
  late final AuthInterceptor authInterceptor;

  static Options get publicOptions => Options(extra: {AuthInterceptor.skipAuthKey: true});

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? query,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _guard(() => dio.get<dynamic>(path, queryParameters: _clean(query), options: options, cancelToken: cancelToken));
  }

  Future<dynamic> post(String path, {Object? data, Options? options, CancelToken? cancelToken}) {
    return _guard(() => dio.post<dynamic>(path, data: data, options: options, cancelToken: cancelToken));
  }

  Future<dynamic> patch(String path, {Object? data, Options? options}) {
    return _guard(() => dio.patch<dynamic>(path, data: data, options: options));
  }

  Future<dynamic> delete(String path, {Object? data, Options? options}) {
    return _guard(() => dio.delete<dynamic>(path, data: data, options: options));
  }

  Map<String, dynamic>? _clean(Map<String, dynamic>? query) {
    if (query == null) return null;
    final result = <String, dynamic>{};
    query.forEach((key, value) {
      if (value == null) return;
      if (value is String && value.trim().isEmpty) return;
      result[key] = value;
    });
    return result;
  }

  Future<dynamic> _guard(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
