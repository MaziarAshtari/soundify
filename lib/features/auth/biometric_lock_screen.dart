import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/premium_ui.dart';
import '../../widgets/soundify_logo.dart';

class BiometricLockScreen extends ConsumerStatefulWidget {
  const BiometricLockScreen({super.key});

  @override
  ConsumerState<BiometricLockScreen> createState() => _BiometricLockScreenState();
}

class _BiometricLockScreenState extends ConsumerState<BiometricLockScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sonarController;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _sonarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
  }

  @override
  void dispose() {
    _sonarController.dispose();
    super.dispose();
  }

  Future<void> _authenticate() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      await ref.read(authProvider.notifier).unlockWithBiometric();
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final secondary = isDark ? AppColors.secondaryDark : AppColors.secondaryLight;
    final cyan = isDark ? const Color(0xFF06D6F2) : const Color(0xFF0891B2);

    return Scaffold(
      body: AmbientBackground(
        accentColor: primary,
        secondaryColor: secondary,
        intensity: isDark ? 1.2 : 0.9,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GlassCard(
                      borderRadius: 24,
                      blur: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      borderColor: primary.withValues(alpha: isDark ? 0.28 : 0.2),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SoundifyLogo(size: 30, showGlow: false),
                          SizedBox(width: 9),
                          Text(
                            'ساندیفای',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _BiometricSonarOrb(
                      animation: _sonarController,
                      checking: _checking,
                      primary: primary,
                      cyan: cyan,
                      isDark: isDark,
                      onTap: _checking ? null : _authenticate,
                    ),
                    const SizedBox(height: 26),
                    GlassCard(
                      borderRadius: 26,
                      blur: 16,
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
                      borderColor: primary.withValues(alpha: isDark ? 0.28 : 0.2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                color: primary.withValues(alpha: isDark ? 0.16 : 0.1),
                                border: Border.all(
                                  color: primary.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.verified_user_rounded, size: 14, color: primary),
                                  const SizedBox(width: 6),
                                  Text(
                                    'قفل بیومتریک فعال',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            user != null ? 'سلام، ${user.displayLabel}' : 'ورود بیومتریک',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'برای باز کردن قفل ساندیفای از حسگر اثر انگشت یا تشخیص چهره استفاده کنید.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: scheme.onSurface.withValues(alpha: 0.72),
                              height: 1.7,
                            ),
                          ),
                          const SizedBox(height: 24),
                          GradientButton(
                            onPressed: _checking ? null : _authenticate,
                            height: 54,
                            borderRadius: 16,
                            colors: [primary, cyan],
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (_checking)
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: primary,
                                    ),
                                  )
                                else
                                  const Icon(Icons.fingerprint_rounded, size: 23),
                                const SizedBox(width: 10),
                                const Flexible(
                                  child: Text(
                                    'تأیید هویت بیومتریک',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: _checking ? null : () => ref.read(authProvider.notifier).logout(),
                      icon: Icon(
                        Icons.swap_horiz_rounded,
                        size: 18,
                        color: scheme.onSurface.withValues(alpha: 0.74),
                      ),
                      label: Text(
                        'ورود با ایمیل و رمز عبور',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BiometricSonarOrb extends StatelessWidget {
  const _BiometricSonarOrb({
    required this.animation,
    required this.checking,
    required this.primary,
    required this.cyan,
    required this.isDark,
    required this.onTap,
  });

  final Animation<double> animation;
  final bool checking;
  final Color primary;
  final Color cyan;
  final bool isDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 214,
      height: 214,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                _buildSonarRing((animation.value + i / 3) % 1.0),
              if (checking)
                SizedBox(
                  width: 124,
                  height: 124,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: cyan,
                    backgroundColor: primary.withValues(alpha: 0.16),
                  ),
                ),
              child!,
            ],
          );
        },
        child: PressScale(
          onTap: onTap,
          scale: 0.94,
          child: Container(
            width: 108,
            height: 108,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [primary, cyan],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: isDark ? 0.35 : 0.55),
                width: 1.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: primary.withValues(alpha: isDark ? 0.5 : 0.32),
                  blurRadius: 30,
                  spreadRadius: 3,
                ),
                BoxShadow(
                  color: cyan.withValues(alpha: isDark ? 0.25 : 0.16),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.fingerprint_rounded,
              size: 54,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSonarRing(double phase) {
    final scale = 0.56 + phase * 0.84;
    final opacity = math.pow(1.0 - phase, 1.5).toDouble().clamp(0.0, 1.0);
    return Transform.scale(
      scale: scale,
      child: Container(
        width: 152,
        height: 152,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: primary.withValues(alpha: (isDark ? 0.1 : 0.07) * opacity),
          border: Border.all(
            color: Color.lerp(primary, cyan, phase)!
                .withValues(alpha: (isDark ? 0.65 : 0.48) * opacity),
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
