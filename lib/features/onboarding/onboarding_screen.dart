import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/soundify_logo.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  static const List<_SlideData> _slides = [
    _SlideData(
      icon: Icons.headphones_rounded,
      title: 'دنیای موسیقی در دستان شما',
      subtitle: 'به هزاران قطعه موسیقی با کیفیت بالا گوش دهید، جستجوی زنده انجام دهید و آهنگ‌های برگزیده را کشف کنید.',
      accent: AppColors.primaryDark,
    ),
    _SlideData(
      icon: Icons.queue_music_rounded,
      title: 'پلی‌لیست‌ها و علاقه‌مندی‌ها',
      subtitle: 'پلی‌لیست‌های اختصاصی بسازید، آهنگ‌های محبوبتان را لایک کنید و کتابخانه شخصی‌تان را همیشه همراه داشته باشید.',
      accent: AppColors.secondaryDark,
    ),
    _SlideData(
      icon: Icons.shield_rounded,
      title: 'پخش پس‌زمینه و امنیت بالا',
      subtitle: 'حتی با صفحه قفل به موسیقی گوش دهید، از کنترل نوتیفیکیشن استفاده کنید و با ورود بیومتریک از حسابتان محافظت کنید.',
      accent: Color(0xFF06B6D4),
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_pageIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onFinished();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLast = _pageIndex == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const SoundifyLogo(size: 38, showGlow: false),
                  const SizedBox(width: 10),
                  const Text('ساندیفای', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  if (!isLast)
                    TextButton(
                      onPressed: widget.onFinished,
                      child: const Text('رد کردن'),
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
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 170,
                          height: 170,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                slide.accent.withValues(alpha: 0.28),
                                slide.accent.withValues(alpha: 0.04),
                              ],
                            ),
                            border: Border.all(color: slide.accent.withValues(alpha: 0.45), width: 1.5),
                          ),
                          child: Icon(slide.icon, size: 78, color: slide.accent),
                        ),
                        const SizedBox(height: 40),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700, height: 1.4),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          slide.subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5,
                            color: scheme.onSurface.withValues(alpha: 0.7),
                            height: 1.8,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (index) {
                      final active = index == _pageIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? scheme.primary : scheme.onSurface.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: _next,
                    child: Text(isLast ? 'شروع کنید' : 'ادامه'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideData {
  const _SlideData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
}
