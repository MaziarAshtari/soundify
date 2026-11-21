import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const String _onboardingKey = 'onboarding_seen';
  static const String _themeKey = 'theme_mode';
  static const String _biometricKey = 'biometric_enabled';
  static const String _lastEmailKey = 'last_email';

  bool get onboardingSeen => _prefs.getBool(_onboardingKey) ?? false;

  Future<void> setOnboardingSeen() => _prefs.setBool(_onboardingKey, true);

  ThemeMode get themeMode {
    switch (_prefs.getString(_themeKey)) {
      case 'light':
        return ThemeMode.light;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.dark;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) => _prefs.setString(_themeKey, mode.name);

  bool get biometricEnabled => _prefs.getBool(_biometricKey) ?? false;

  Future<void> setBiometricEnabled(bool value) => _prefs.setBool(_biometricKey, value);

  String? get lastEmail => _prefs.getString(_lastEmailKey);

  Future<void> setLastEmail(String email) => _prefs.setString(_lastEmailKey, email);
}
