import 'formatters.dart';

class Validators {
  const Validators._();

  static final RegExp _emailPattern = RegExp(r'^[\w.+\-]+@([\w\-]+\.)+[A-Za-z]{2,}$');
  static final RegExp _usernamePattern = RegExp(r'^[A-Za-z0-9_.]+$');
  static final RegExp _otpPattern = RegExp(r'^\d{6}$');

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'ایمیل را وارد کنید';
    if (!_emailPattern.hasMatch(text)) return 'فرمت ایمیل معتبر نیست';
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'رمز عبور را وارد کنید';
    if (text.length < 8) return 'رمز عبور باید حداقل ۸ کاراکتر باشد';
    if (!RegExp(r'[A-Za-z]').hasMatch(text) || !RegExp(r'\d').hasMatch(text)) {
      return 'رمز عبور باید شامل حروف انگلیسی و عدد باشد';
    }
    return null;
  }

  static String? loginPassword(String? value) {
    if ((value ?? '').isEmpty) return 'رمز عبور را وارد کنید';
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (value) {
      if ((value ?? '').isEmpty) return 'تکرار رمز عبور را وارد کنید';
      if (value != original()) return 'رمز عبور و تکرار آن یکسان نیستند';
      return null;
    };
  }

  static String? username(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'نام کاربری را وارد کنید';
    if (text.length < 3) return 'نام کاربری باید حداقل ۳ کاراکتر باشد';
    if (!_usernamePattern.hasMatch(text)) return 'فقط حروف انگلیسی، عدد، نقطه و _ مجاز است';
    return null;
  }

  static String? otp(String? value) {
    final text = normalizeDigits(value?.trim() ?? '');
    if (text.isEmpty) return 'کد تأیید را وارد کنید';
    if (!_otpPattern.hasMatch(text)) return 'کد تأیید باید ۶ رقم باشد';
    return null;
  }

  static String? requiredField(String? value, String label) {
    if ((value?.trim() ?? '').isEmpty) return '$label را وارد کنید';
    return null;
  }
}
