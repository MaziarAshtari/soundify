import 'dart:io';

import 'package:dio/dio.dart';

enum ApiErrorType {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  validation,
  rateLimited,
  server,
  cancelled,
  unknown,
}

class ApiException implements Exception {
  const ApiException({
    required this.type,
    required this.message,
    this.code,
    this.statusCode,
    this.details = const {},
  });

  final ApiErrorType type;
  final String message;
  final String? code;
  final int? statusCode;
  final Map<String, dynamic> details;

  bool get isConnectionError => type == ApiErrorType.network || type == ApiErrorType.timeout;

  factory ApiException.fromDio(DioException error) {
    final inner = error.error;
    if (inner is ApiException) return inner;
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          type: ApiErrorType.timeout,
          message: 'زمان پاسخ‌گویی سرور به پایان رسید. دوباره تلاش کنید.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          type: ApiErrorType.network,
          message: 'اتصال به اینترنت برقرار نیست. اتصال خود را بررسی کنید.',
        );
      case DioExceptionType.badCertificate:
        return const ApiException(
          type: ApiErrorType.network,
          message: 'برقراری ارتباط امن با سرور ممکن نشد.',
        );
      case DioExceptionType.cancel:
        return const ApiException(type: ApiErrorType.cancelled, message: 'درخواست لغو شد.');
      case DioExceptionType.badResponse:
        return _fromResponse(error.response);
      case DioExceptionType.unknown:
        if (inner is SocketException || inner is HttpException) {
          return const ApiException(
            type: ApiErrorType.network,
            message: 'اتصال به اینترنت برقرار نیست. اتصال خود را بررسی کنید.',
          );
        }
        return const ApiException(type: ApiErrorType.unknown, message: 'خطای غیرمنتظره‌ای رخ داد.');
    }
  }

  static ApiException _fromResponse(Response<dynamic>? response) {
    final status = response?.statusCode;
    String? code;
    String? serverMessage;
    var details = <String, dynamic>{};
    final data = response?.data;
    if (data is Map && data['error'] is Map) {
      final err = data['error'] as Map;
      code = err['code']?.toString();
      serverMessage = err['message']?.toString();
      final rawDetails = err['details'];
      if (rawDetails is Map) details = Map<String, dynamic>.from(rawDetails);
    }
    final message = _codeMessages[code] ?? _statusMessage(status) ?? serverMessage ?? 'خطای غیرمنتظره‌ای رخ داد.';
    return ApiException(
      type: _typeForStatus(status),
      message: message,
      code: code,
      statusCode: status,
      details: details,
    );
  }

  static ApiErrorType _typeForStatus(int? status) {
    if (status == null) return ApiErrorType.unknown;
    if (status == 400 || status == 422) return ApiErrorType.validation;
    if (status == 401) return ApiErrorType.unauthorized;
    if (status == 403) return ApiErrorType.forbidden;
    if (status == 404) return ApiErrorType.notFound;
    if (status == 409) return ApiErrorType.conflict;
    if (status == 429) return ApiErrorType.rateLimited;
    if (status >= 500) return ApiErrorType.server;
    return ApiErrorType.unknown;
  }

  static String? _statusMessage(int? status) {
    if (status == null) return null;
    if (status == 401) return 'نشست شما منقضی شده است. دوباره وارد شوید.';
    if (status == 403) return 'شما اجازه دسترسی به این بخش را ندارید.';
    if (status == 404) return 'مورد درخواستی یافت نشد.';
    if (status == 429) return 'تعداد درخواست‌ها زیاد است. کمی صبر کنید و دوباره تلاش کنید.';
    if (status >= 500) return 'سرور در دسترس نیست. کمی بعد دوباره تلاش کنید.';
    return null;
  }

  static const Map<String, String> _codeMessages = {
    'invalid_credentials': 'ایمیل یا رمز عبور اشتباه است.',
    'account_not_verified': 'حساب کاربری شما هنوز تأیید نشده است.',
    'account_disabled': 'حساب کاربری شما غیرفعال شده است.',
    'email_already_exists': 'این ایمیل قبلاً ثبت شده است.',
    'username_already_exists': 'این نام کاربری قبلاً انتخاب شده است.',
    'invalid_email': 'ایمیل وارد شده معتبر نیست.',
    'weak_password': 'رمز عبور باید حداقل ۸ کاراکتر باشد.',
    'missing_fields': 'لطفاً همه فیلدهای الزامی را تکمیل کنید.',
    'invalid_json': 'اطلاعات ارسالی نامعتبر است.',
    'invalid_otp': 'کد وارد شده نادرست است.',
    'otp_expired': 'کد منقضی شده است. کد جدید دریافت کنید.',
    'otp_attempts_exceeded': 'تعداد تلاش‌ها بیش از حد مجاز است. کد جدید دریافت کنید.',
    'user_not_found': 'حسابی با این ایمیل یافت نشد.',
    'already_favorited': 'این آهنگ قبلاً به علاقه‌مندی‌ها اضافه شده است.',
    'already_in_playlist': 'این آهنگ از قبل در پلی‌لیست وجود دارد.',
    'track_not_found': 'آهنگ مورد نظر یافت نشد.',
    'playlist_not_found': 'پلی‌لیست مورد نظر یافت نشد.',
    'authentication_required': 'برای ادامه وارد حساب کاربری خود شوید.',
    'token_expired': 'نشست شما منقضی شده است. دوباره وارد شوید.',
    'invalid_token': 'نشست شما نامعتبر است. دوباره وارد شوید.',
  };

  @override
  String toString() => message;
}

String errorMessageOf(Object error) {
  if (error is ApiException) return error.message;
  if (error is DioException) return ApiException.fromDio(error).message;
  return 'خطای غیرمنتظره‌ای رخ داد.';
}
