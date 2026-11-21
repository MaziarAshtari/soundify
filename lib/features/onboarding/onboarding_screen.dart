import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/premium_ui.dart';
import '../../widgets/soundify_logo.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _floatController;
  int _pageIndex = 0;
  double _pageOffset = 0.0;

  static const List<_SlideData> _slides = [
    _SlideData(
      icon: Icons.headphones_rounded,
      title: 'دنیای موسیقی در دستان شما',
      subtitle: 'به هزاران قطعه موسیقی با کیفیت بالا گوش دهید، جستجوی زنده انجام دهید و آهنگ‌های برگزیده را کشف کنید.',
      accent: AppColors.primaryDark,
      secondaryAccent: Color(0xFF06D6F2),
      lightAccent: AppColors.primaryLight,
      lightSecondary: Color(0xFF0891B2),
      pillIcons: [
        Icons.music_note_rounded,
        Icons.graphic_eq_rounded,
        Icons.album_rounded,
      ],
    ),
    _SlideData(
      icon: Icons.queue_music_rounded,
      title: 'پلی‌لیست‌ها و علاقه‌مندی‌ها',
      subtitle: 'پلی‌لیست‌های اختصاصی بسازید، آهنگ‌های محبوبتان را لایک کنید و کتابخانه شخصی‌تان را همیشه همراه داشته باشید.',
      accent: AppColors.secondaryDark,
      secondaryAccent: Color(0xFFFF4D79),
      lightAccent: AppColors.secondaryLight,
      lightSecondary: Color(0xFFE11D48),
      pillIcons: [
        Icons.favorite_rounded,
        Icons.library_music_rounded,
        Icons.playlist_play_rounded,
      ],
    ),
    _SlideData(
      icon: Icons.shield_rounded,
      title: 'پخش پس‌زمینه و امنیت بالا',
      subtitle: 'حتی با صفحه قفل به موسیقی گوش دهید، از کنترل نوتیفیکیشن استفاده کنید و با ورود بیومتریک از حسابتان محافظت کنید.',
      accent: Color(0xFF06D6F2),
      secondaryAccent: AppColors.primaryDark,
      lightAccent: Color(0xFF0891B2),
      lightSecondary: AppColors.primaryLight,
      pillIcons: [
        Icons.fingerprint_rounded,
        Icons.lock_rounded,
        Icons.notifications_active_rounded,
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
    _pageController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_pageController.hasClients) return;
    final next = (_pageController.page ?? _pageIndex.toDouble()).clamp(0.0, (_slides.length - 1).toDouble());
    if ((next - _pageOffset).abs() > 0.002) {
      setState(() => _pageOffset = next);
    }
  }

  @override
  void dispose() {
    _pageController.removeListener(_onScroll);
    _pageController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  void _next() {
    if (_pageIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onFinished();
    }
  }

  void _goToPage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final isLast = _pageIndex == _slides.length - 1;

    final lowerIndex = _pageOffset.floor().clamp(0, _slides.length - 1);
    final upperIndex = _pageOffset.ceil().clamp(0, _slides.length - 1);
    final frac = _pageOffset - lowerIndex;

    final activeAccent = Color.lerp(
          isDark ? _slides[lowerIndex].accent : _slides[lowerIndex].lightAccent,
          isDark ? _slides[upperIndex].accent : _slides[upperIndex].lightAccent,
          frac,
        ) ??
        scheme.primary;
    final activeSecondary = Color.lerp(
          isDark ? _slides[lowerIndex].secondaryAccent : _slides[lowerIndex].lightSecondary,
          isDark ? _slides[upperIndex].secondaryAccent : _slides[upperIndex].lightSecondary,
          frac,
        ) ??
        scheme.secondary;

    return Scaffold(
      body: AmbientBackground(
        accentColor: activeAccent,
        secondaryColor: activeSecondary,
        intensity: isDark ? 1.15 : 0.9,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Row(
                  children: [
                    const SoundifyLogo(size: 38, showGlow: true),
                    const SizedBox(width: 10),
                    const Flexible(
                      child: Text(
                        'ساندیفای',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Spacer(),
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 220),
                      opacity: isLast ? 0.0 : 1.0,
                      child: IgnorePointer(
                        ignoring: isLast,
                        child: PressScale(
                          onTap: widget.onFinished,
                          child: GlassCard(
                            borderRadius: 20,
                            blur: 10,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            child: Text(
                              'رد کردن',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurface.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) => setState(() => _pageIndex = index),
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    final slideAccent = isDark ? slide.accent : slide.lightAccent;
                    final slideSecondary = isDark ? slide.secondaryAccent : slide.lightSecondary;
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: (constraints.maxHeight - 24).clamp(0.0, double.infinity),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _HeroMedallion(
                                  animation: _floatController,
                                  icon: slide.icon,
                                  accent: slideAccent,
                                  secondary: slideSecondary,
                                  pillIcons: slide.pillIcons,
                                  isDark: isDark,
                                ),
                                const SizedBox(height: 28),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 420),
                                  child: GlassCard(
                                    borderRadius: 26,
                                    blur: 16,
                                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                                    borderColor: slideAccent.withValues(alpha: isDark ? 0.28 : 0.22),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(20),
                                            color: slideAccent.withValues(alpha: isDark ? 0.16 : 0.11),
                                            border: Border.all(
                                              color: slideAccent.withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 7,
                                                height: 7,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: slideAccent,
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: slideAccent.withValues(alpha: 0.7),
                                                      blurRadius: 6,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 7),
                                              Text(
                                                toPersianDigits('${index + 1} از ${_slides.length}'),
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: slideAccent,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          slide.title,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 21.5,
                                            fontWeight: FontWeight.w700,
                                            height: 1.45,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          slide.subtitle,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: scheme.onSurface.withValues(alpha: 0.72),
                                            height: 1.85,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_slides.length, (index) {
                          final active = index == _pageIndex;
                          return GestureDetector(
                            onTap: () => _goToPage(index),
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                                width: active ? 34 : 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  gradient: active
                                      ? LinearGradient(colors: [activeAccent, activeSecondary])
                                      : null,
                                  color: active ? null : scheme.onSurface.withValues(alpha: 0.22),
                                  boxShadow: active
                                      ? [
                                          BoxShadow(
                                            color: activeAccent.withValues(alpha: 0.55),
                                            blurRadius: 12,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 18),
                      GradientButton(
                        onPressed: _next,
                        height: 54,
                        borderRadius: 18,
                        colors: [activeAccent, activeSecondary],
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Row(
                            key: ValueKey<bool>(isLast),
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isLast ? 'شروع کنید' : 'ادامه',
                                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                isLast ? Icons.play_arrow_rounded : Icons.arrow_forward_rounded,
                                size: 21,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroMedallion extends StatelessWidget {
  const _HeroMedallion({
    required this.animation,
    required this.icon,
    required this.accent,
    required this.secondary,
    required this.pillIcons,
    required this.isDark,
  });

  final Animation<double> animation;
  final IconData icon;
  final Color accent;
  final Color secondary;
  final List<IconData> pillIcons;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final phase = animation.value * 2 * math.pi;
        final mainDy = math.sin(phase) * 5.5;
        final pill1Dy = math.sin(phase + 1.1) * 5.0;
        final pill2Dy = math.cos(phase + 0.4) * 5.5;
        final pill3Dy = math.sin(phase + 2.4) * 4.5;

        return SizedBox(
          width: 248,
          height: 224,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 214,
                height: 214,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: isDark ? 0.24 : 0.16),
                      secondary.withValues(alpha: isDark ? 0.1 : 0.06),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accent.withValues(alpha: isDark ? 0.24 : 0.2),
                    width: 1.2,
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, mainDy),
                child: Container(
                  width: 152,
                  height: 152,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        accent.withValues(alpha: isDark ? 0.22 : 0.16),
                        secondary.withValues(alpha: isDark ? 0.16 : 0.12),
                      ],
                    ),
                    border: Border.all(
                      color: (isDark ? Colors.white : accent).withValues(alpha: isDark ? 0.22 : 0.3),
                      width: 1.3,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [accent, secondary],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: isDark ? 0.48 : 0.34),
                            blurRadius: 28,
                            spreadRadius: 2,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Icon(icon, size: 52, color: Colors.white),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 16,
                right: 12,
                child: Transform.translate(
                  offset: Offset(0, pill1Dy),
                  child: _FloatingIconPill(
                    icon: pillIcons[0],
                    color: accent,
                    isDark: isDark,
                  ),
                ),
              ),
              Positioned(
                bottom: 20,
                left: 12,
                child: Transform.translate(
                  offset: Offset(0, pill2Dy),
                  child: _FloatingIconPill(
                    icon: pillIcons[1],
                    color: secondary,
                    isDark: isDark,
                  ),
                ),
              ),
              Positioned(
                top: 28,
                left: 18,
                child: Transform.translate(
                  offset: Offset(0, pill3Dy),
                  child: _FloatingIconPill(
                    icon: pillIcons[2],
                    color: accent,
                    isDark: isDark,
                    size: 36,
                    iconSize: 18,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FloatingIconPill extends StatelessWidget {
  const _FloatingIconPill({
    required this.icon,
    required this.color,
    required this.isDark,
    this.size = 42,
    this.iconSize = 20,
  });

  final IconData icon;
  final Color color;
  final bool isDark;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: isDark
            ? AppColors.darkSurfaceHigh.withValues(alpha: 0.86)
            : AppColors.lightSurface.withValues(alpha: 0.92),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.45 : 0.32),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isDark ? 0.28 : 0.16),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

class _SlideData {
  const _SlideData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.secondaryAccent,
    required this.lightAccent,
    required this.lightSecondary,
    required this.pillIcons,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final Color secondaryAccent;
  final Color lightAccent;
  final Color lightSecondary;
  final List<IconData> pillIcons;
}
