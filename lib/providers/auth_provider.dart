import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/storage/preferences_service.dart';
import '../core/storage/token_storage.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/user_repository.dart';
import '../models/auth_models.dart';
import '../models/user.dart';
import '../services/biometric_service.dart';
import '../services/device_security_service.dart';
import 'core_providers.dart';

enum AuthStatus {
  initial,
  authenticated,
  biometricLocked,
  unauthenticated,
}

class AuthState {
  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.biometricEnabled = false,
    this.biometricAvailable = false,
    this.hasBiometricCredentials = false,
    this.sessionExpiredMessage,
  });

  final AuthStatus status;
  final User? user;
  final bool biometricEnabled;
  final bool biometricAvailable;
  final bool hasBiometricCredentials;
  final String? sessionExpiredMessage;

  bool get canUseBiometricLogin => biometricEnabled && biometricAvailable && hasBiometricCredentials;

  AuthState copyWith({
    AuthStatus? status,
    User? user,
    bool clearUser = false,
    bool? biometricEnabled,
    bool? biometricAvailable,
    bool? hasBiometricCredentials,
    String? sessionExpiredMessage,
    bool clearSessionMessage = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      biometricAvailable: biometricAvailable ?? this.biometricAvailable,
      hasBiometricCredentials: hasBiometricCredentials ?? this.hasBiometricCredentials,
      sessionExpiredMessage: clearSessionMessage ? null : (sessionExpiredMessage ?? this.sessionExpiredMessage),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier({
    required AuthRepository authRepo,
    required UserRepository userRepo,
    required TokenStorage tokens,
    required PreferencesService prefs,
    required BiometricService biometric,
    required Stream<void> onSessionExpired,
  })  : _authRepo = authRepo,
        _userRepo = userRepo,
        _tokens = tokens,
        _prefs = prefs,
        _biometric = biometric,
        super(AuthState(biometricEnabled: prefs.biometricEnabled)) {
    _expiredSub = onSessionExpired.listen((_) {
      if (state.status == AuthStatus.authenticated || state.status == AuthStatus.biometricLocked) {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          clearUser: true,
          sessionExpiredMessage: 'نشست شما منقضی شد. لطفاً دوباره وارد شوید.',
        );
      }
    });
  }

  final AuthRepository _authRepo;
  final UserRepository _userRepo;
  final TokenStorage _tokens;
  final PreferencesService _prefs;
  final BiometricService _biometric;
  StreamSubscription<void>? _expiredSub;

  String? _cachedEmail;
  String? _cachedPassword;

  bool get hasCachedPassword => _cachedPassword != null && _cachedEmail != null;

  Future<void> bootstrap() async {
    final bioAvailable = await _biometric.isAvailable();
    final bioCreds = await _tokens.readBiometricCredentials();
    final bioEnabled = _prefs.biometricEnabled;

    state = state.copyWith(
      biometricAvailable: bioAvailable,
      biometricEnabled: bioEnabled,
      hasBiometricCredentials: bioCreds != null,
    );

    final hasSession = await _tokens.hasSession();
    if (!hasSession) {
      state = state.copyWith(status: AuthStatus.unauthenticated, clearUser: true);
      return;
    }

    try {
      final user = await _userRepo.me();
      if (bioEnabled && bioAvailable) {
        state = state.copyWith(status: AuthStatus.biometricLocked, user: user);
      } else {
        state = state.copyWith(status: AuthStatus.authenticated, user: user);
      }
    } catch (_) {
      final stillHasSession = await _tokens.hasSession();
      if (!stillHasSession) {
        state = state.copyWith(status: AuthStatus.unauthenticated, clearUser: true);
      } else {
        state = state.copyWith(
          status: bioEnabled && bioAvailable ? AuthStatus.biometricLocked : AuthStatus.authenticated,
        );
      }
    }
  }

  Future<bool> unlockWithBiometric() async {
    final ok = await _biometric.authenticate(reason: 'برای ورود به ساندیفای هویت خود را تأیید کنید');
    if (ok) {
      state = state.copyWith(status: AuthStatus.authenticated, clearSessionMessage: true);
    }
    return ok;
  }

  Future<void> login({required String email, required String password}) async {
    final normalizedEmail = email.trim();
    final result = await _authRepo.login(email: normalizedEmail, password: password);
    User user;
    try {
      user = await _userRepo.me();
    } catch (_) {
      user = result.user ?? User(id: 0, username: normalizedEmail.split('@').first, email: normalizedEmail);
    }
    _cachedEmail = normalizedEmail;
    _cachedPassword = password;
    await _prefs.setLastEmail(normalizedEmail);
    if (state.biometricEnabled) {
      await _tokens.saveBiometricCredentials(BiometricCredentials(email: normalizedEmail, password: password));
    }
    final bioCreds = await _tokens.readBiometricCredentials();
    state = state.copyWith(
      status: AuthStatus.authenticated,
      user: user,
      hasBiometricCredentials: bioCreds != null,
      clearSessionMessage: true,
    );
  }

  Future<bool> loginWithBiometric() async {
    final creds = await _tokens.readBiometricCredentials();
    if (creds == null) return false;
    final verified = await _biometric.authenticate(reason: 'برای ورود به حساب کاربری اثر انگشت یا چهره را تأیید کنید');
    if (!verified) return false;
    await login(email: creds.email, password: creds.password);
    return true;
  }

  Future<void> register({
    required String email,
    required String username,
    required String password,
    String? displayName,
  }) async {
    final normalizedEmail = email.trim();
    await _authRepo.register(
      email: normalizedEmail,
      username: username.trim(),
      password: password,
      displayName: displayName,
    );
    _cachedEmail = normalizedEmail;
    _cachedPassword = password;
    await _prefs.setLastEmail(normalizedEmail);
  }

  Future<CodeDelivery> requestOtp(String email) {
    return _authRepo.requestOtp(email.trim());
  }

  Future<bool> verifyOtp({required String email, required String code, String? password}) async {
    final normalizedEmail = email.trim();
    final verification = await _authRepo.verifyOtp(email: normalizedEmail, code: code.trim());
    if (verification.login != null) {
      User user;
      try {
        user = await _userRepo.me();
      } catch (_) {
        user = verification.login!.user ??
            User(id: 0, username: normalizedEmail.split('@').first, email: normalizedEmail);
      }
      await _prefs.setLastEmail(normalizedEmail);
      state = state.copyWith(status: AuthStatus.authenticated, user: user, clearSessionMessage: true);
      return true;
    }
    final loginPassword = password ?? (_cachedEmail == normalizedEmail ? _cachedPassword : null);
    if (loginPassword != null && loginPassword.isNotEmpty) {
      await login(email: normalizedEmail, password: loginPassword);
      return true;
    }
    return false;
  }

  Future<CodeDelivery> requestPasswordReset(String email) {
    return _authRepo.requestPasswordReset(email.trim());
  }

  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _authRepo.confirmPasswordReset(
      email: email.trim(),
      code: code.trim(),
      newPassword: newPassword,
    );
    await _prefs.setBiometricEnabled(false);
    await _tokens.clearBiometricCredentials();
    state = state.copyWith(biometricEnabled: false, hasBiometricCredentials: false);
  }

  Future<bool> setBiometricEnabled(bool enable, {String? password}) async {
    if (!enable) {
      await _prefs.setBiometricEnabled(false);
      await _tokens.clearBiometricCredentials();
      state = state.copyWith(biometricEnabled: false, hasBiometricCredentials: false);
      return true;
    }
    final available = await _biometric.isAvailable();
    if (!available) return false;
    final authenticated = await _biometric.authenticate(reason: 'برای فعال‌سازی ورود بیومتریک هویت خود را تأیید کنید');
    if (!authenticated) return false;

    final email = state.user?.email ?? _cachedEmail;
    final secret = password ?? _cachedPassword;
    if (email != null && secret != null && secret.isNotEmpty) {
      await _tokens.saveBiometricCredentials(BiometricCredentials(email: email, password: secret));
    }
    await _prefs.setBiometricEnabled(true);
    final bioCreds = await _tokens.readBiometricCredentials();
    state = state.copyWith(
      biometricAvailable: true,
      biometricEnabled: true,
      hasBiometricCredentials: bioCreds != null,
    );
    return true;
  }

  Future<void> updateProfile({String? displayName, String? avatarUrl}) async {
    final updated = await _userRepo.update(displayName: displayName, avatarUrl: avatarUrl);
    state = state.copyWith(user: updated);
  }

  Future<void> refreshProfile() async {
    final updated = await _userRepo.me();
    state = state.copyWith(user: updated);
  }

  void clearSessionExpiredMessage() {
    if (state.sessionExpiredMessage != null) {
      state = state.copyWith(clearSessionMessage: true);
    }
  }

  Future<void> logout() async {
    await _authRepo.logout();
    _cachedPassword = null;
    final bioCreds = await _tokens.readBiometricCredentials();
    state = state.copyWith(
      status: AuthStatus.unauthenticated,
      clearUser: true,
      hasBiometricCredentials: bioCreds != null,
      clearSessionMessage: true,
    );
  }

  @override
  void dispose() {
    _expiredSub?.cancel();
    super.dispose();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    authRepo: ref.watch(authRepositoryProvider),
    userRepo: ref.watch(userRepositoryProvider),
    tokens: ref.watch(tokenStorageProvider),
    prefs: ref.watch(preferencesServiceProvider),
    biometric: ref.watch(biometricServiceProvider),
    onSessionExpired: ref.watch(sessionEventsProvider).onExpired,
  );
});

final deviceSecurityProvider = FutureProvider<DeviceSecurityReport>((ref) {
  return ref.watch(deviceSecurityServiceProvider).check();
});
