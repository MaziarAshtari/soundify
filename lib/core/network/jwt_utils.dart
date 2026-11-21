import 'dart:convert';

class JwtUtils {
  const JwtUtils._();

  static DateTime? expiry(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final map = jsonDecode(payload);
      final exp = map is Map ? map['exp'] : null;
      if (exp is num) {
        return DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000, isUtc: true);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static bool isExpiringSoon(String token, {Duration threshold = const Duration(seconds: 30)}) {
    final exp = expiry(token);
    if (exp == null) return false;
    return DateTime.now().toUtc().add(threshold).isAfter(exp);
  }
}
