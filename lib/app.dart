import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/biometric_lock_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/main_shell.dart';
import 'features/splash/splash_screen.dart';
import 'providers/auth_provider.dart';
import 'providers/core_providers.dart';
import 'providers/theme_provider.dart';

class SoundifyApp extends ConsumerStatefulWidget {
  const SoundifyApp({super.key});

  @override
  ConsumerState<SoundifyApp> createState() => _SoundifyAppState();
}

class _SoundifyAppState extends ConsumerState<SoundifyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  bool _splashReady = false;
  late bool _onboardingSeen;

  @override
  void initState() {
    super.initState();
    _onboardingSeen = ref.read(preferencesServiceProvider).onboardingSeen;
    _initApp();
  }

  Future<void> _initApp() async {
    await Future.wait([
      ref.read(authProvider.notifier).bootstrap(),
      Future<void>.delayed(const Duration(milliseconds: 1200)),
    ]);
    if (mounted) {
      setState(() => _splashReady = true);
    }
  }

  Future<void> _completeOnboarding() async {
    await ref.read(preferencesServiceProvider).setOnboardingSeen();
    if (mounted) {
      setState(() => _onboardingSeen = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final authState = ref.watch(authProvider);

    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.status != next.status &&
          (next.status == AuthStatus.authenticated || next.status == AuthStatus.unauthenticated)) {
        _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      }
    });

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Soundify',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: _buildRoot(authState),
    );
  }

  Widget _buildRoot(AuthState authState) {
    if (!_splashReady || authState.status == AuthStatus.initial) {
      return const SplashScreen();
    }
    if (!_onboardingSeen) {
      return OnboardingScreen(onFinished: _completeOnboarding);
    }
    return switch (authState.status) {
      AuthStatus.authenticated => const MainShell(),
      AuthStatus.biometricLocked => const BiometricLockScreen(),
      AuthStatus.unauthenticated || AuthStatus.initial => const LoginScreen(),
    };
  }
}
