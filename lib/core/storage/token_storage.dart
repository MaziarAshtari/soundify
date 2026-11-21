import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BiometricCredentials {
  const BiometricCredentials({required this.email, required this.password});

  final String email;
  final String password;
}

class TokenStorage {
  TokenStorage(this._storage);

  final FlutterSecureStorage _storage;

  static const String _accessKey = 'soundify_access_token';
  static const String _refreshKey = 'soundify_refresh_token';
  static const String _bioEmailKey = 'soundify_bio_email';
  static const String _bioPasswordKey = 'soundify_bio_password';

  String? _access;
  String? _refresh;
  bool _loaded = false;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    try {
      _access = await _storage.read(key: _accessKey);
      _refresh = await _storage.read(key: _refreshKey);
    } catch (_) {
      await _storage.deleteAll();
      _access = null;
      _refresh = null;
    }
    _loaded = true;
  }

  Future<String?> readAccessToken() async {
    await _ensureLoaded();
    return _access;
  }

  Future<String?> readRefreshToken() async {
    await _ensureLoaded();
    return _refresh;
  }

  Future<bool> hasSession() async {
    await _ensureLoaded();
    final refresh = _refresh;
    return refresh != null && refresh.isNotEmpty;
  }

  Future<void> saveTokens({required String access, required String refresh}) async {
    _access = access;
    _refresh = refresh;
    _loaded = true;
    await _storage.write(key: _accessKey, value: access);
    await _storage.write(key: _refreshKey, value: refresh);
  }

  Future<void> clearTokens() async {
    _access = null;
    _refresh = null;
    _loaded = true;
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }

  Future<void> saveBiometricCredentials(BiometricCredentials credentials) async {
    await _storage.write(key: _bioEmailKey, value: credentials.email);
    await _storage.write(key: _bioPasswordKey, value: credentials.password);
  }

  Future<BiometricCredentials?> readBiometricCredentials() async {
    try {
      final email = await _storage.read(key: _bioEmailKey);
      final password = await _storage.read(key: _bioPasswordKey);
      if (email == null || password == null) return null;
      return BiometricCredentials(email: email, password: password);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearBiometricCredentials() async {
    await _storage.delete(key: _bioEmailKey);
    await _storage.delete(key: _bioPasswordKey);
  }
}
