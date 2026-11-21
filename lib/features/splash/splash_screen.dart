import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/equalizer_bars.dart';
import '../../widgets/premium_ui.dart';
import '../../widgets/soundify_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _auroraController;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _auroraController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat(reverse: true);

    _scale = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(parent: _introController, curve: Curves.easeOutBack),
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _introController, curve: Curves.easeOut),
    );
    _slide = Tween<Offset>(begin: const Offset(0, 0.14), end: Offset.zero).animate(
      CurvedAnimation(parent: _introController, curve: Curves.easeOutCubic),
    );
    _introController.forward();
  }

  @override
  void dispose() {
    _introController.dispose();
    _auroraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final secondary = isDark ? AppColors.secondaryDark : AppColors.secondaryLight;
    final cyan = isDark ? const Color(0xFF06D6F2) : const Color(0xFF0891B2);

    return Scaffold(
      body: AmbientBackground(
        accentColor: primary,
        secondaryColor: secondary,
        intensity: isDark ? 1.25 : 0.95,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: FadeTransition(
                opacity: _opacity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScaleTransition(
                      scale: _scale,
                      child: SizedBox(
                        width: 248,
                        height: 248,
                        child: AnimatedBuilder(
                          animation: _auroraController,
                          builder: (context, child) {
                            final t = _auroraController.value;
                            final pulse = math.sin(t * math.pi);
                            return Stack(
                              alignment: Alignment.center,
                              children: [
                                Transform.scale(
                                  scale: 0.92 + pulse * 0.12,
                                  child: Container(
                                    width: 236,
                                    height: 236,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          primary.withValues(alpha: isDark ? 0.16 : 0.11),
                                          secondary.withValues(alpha: isDark ? 0.08 : 0.05),
                                          Colors.transparent,
                                        ],
                                      ),
                                      border: Border.all(
                                        color: secondary.withValues(alpha: (isDark ? 0.24 : 0.18) + pulse * 0.1),
                                        width: 1.2,
                                      ),
                                    ),
                                  ),
                                ),
                                Transform.scale(
                                  scale: 1.04 - pulse * 0.08,
                                  child: Container(
                                    width: 186,
                                    height: 186,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          cyan.withValues(alpha: isDark ? 0.18 : 0.12),
                                          primary.withValues(alpha: 0.04),
                                          Colors.transparent,
                                        ],
                                      ),
                                      border: Border.all(
                                        color: cyan.withValues(alpha: (isDark ? 0.34 : 0.24) + pulse * 0.12),
                                        width: 1.3,
                                      ),
                                    ),
                                  ),
                                ),
                                Transform.scale(
                                  scale: 0.96 + pulse * 0.06,
                                  child: Container(
                                    width: 142,
                                    height: 142,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: primary.withValues(alpha: isDark ? 0.12 : 0.08),
                                      border: Border.all(
                                        color: primary.withValues(alpha: (isDark ? 0.5 : 0.36) + pulse * 0.16),
                                        width: 1.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: primary.withValues(alpha: (isDark ? 0.28 : 0.16) + pulse * 0.12),
                                          blurRadius: 34,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                child!,
                              ],
                            );
                          },
                          child: const SoundifyLogo(size: 98, showGlow: true),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SlideTransition(
                      position: _slide,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: (bounds) => LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: isDark
                                  ? [Colors.white, primary, cyan]
                                  : [const Color(0xFF0F172A), primary, secondary],
                            ).createShader(bounds),
                            child: const Text(
                              'ساندیفای',
                              style: TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.6,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'پخش آنلاین موسیقی بدون وقفه',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: scheme.onSurface.withValues(alpha: 0.7),
                            ),
                          ),
                          const SizedBox(height: 40),
                          GlassCard(
                            borderRadius: 28,
                            blur: 14,
                            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                            borderColor: primary.withValues(alpha: isDark ? 0.3 : 0.22),
                            child: EqualizerBars(
                              isPlaying: true,
                              barCount: 7,
                              height: 24,
                              barWidth: 3.5,
                              spacing: 4.5,
                              color: primary,
                              secondaryColor: secondary,
                            ),
                          ),
                        ],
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
