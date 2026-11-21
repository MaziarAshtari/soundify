class ApiConfig {
  const ApiConfig._();

  static const String host = 'https://soundify.easyfound.ir';
  static const String baseUrl = '$host/api/v1';
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 25);
  static const Duration sendTimeout = Duration(seconds: 15);
  static const int defaultPageSize = 20;
  static const int maxPageSize = 50;
}
