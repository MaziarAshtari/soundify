import 'user.dart';

class LoginResult {
  const LoginResult({required this.access, required this.refresh, required this.user});

  final String access;
  final String refresh;
  final User? user;

  factory LoginResult.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    return LoginResult(
      access: json['access'].toString(),
      refresh: json['refresh'].toString(),
      user: user is Map ? User.fromJson(Map<String, dynamic>.from(user)) : null,
    );
  }
}

class CodeDelivery {
  const CodeDelivery({required this.message, this.expiresIn = 300, this.resendAfter = 60});

  final String message;
  final int expiresIn;
  final int resendAfter;

  factory CodeDelivery.fromJson(dynamic json) {
    final map = json is Map ? json : const {};
    return CodeDelivery(
      message: (map['message'] ?? '').toString(),
      expiresIn: (map['expires_in'] as num?)?.toInt() ?? 300,
      resendAfter: (map['resend_after'] as num?)?.toInt() ?? 60,
    );
  }
}

class OtpVerification {
  const OtpVerification({required this.verified, this.login});

  final bool verified;
  final LoginResult? login;
}
