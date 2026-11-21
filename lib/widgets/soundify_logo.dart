import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class SoundifyLogo extends StatefulWidget {
  const SoundifyLogo({super.key, this.size = 72, this.showGlow = true});

  final double size;
  final bool showGlow;

  @override
  State<SoundifyLogo> createState() => _SoundifyLogoState();
}

class _SoundifyLogoState extends State<SoundifyLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _pulse = CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine);
    if (widget.showGlow) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant SoundifyLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showGlow && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.showGlow && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final radius = BorderRadius.circular(size * 0.28);

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final t = widget.showGlow ? _pulse.value : 0.0;
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primaryDark,
                AppColors.accentCyan,
                AppColors.secondaryDark,
              ],
              stops: [0.0, 0.52, 1.0],
            ),
            boxShadow: widget.showGlow
                ? [
                    BoxShadow(
                      color: AppColors.primaryDark.withValues(alpha: 0.28 + t * 0.18),
                      blurRadius: size * (0.34 + t * 0.16),
                      spreadRadius: 1 + t * 2.5,
                      offset: const Offset(0, 6),
                    ),
                    BoxShadow(
                      color: AppColors.secondaryDark.withValues(alpha: 0.22 + t * 0.14),
                      blurRadius: size * (0.42 + t * 0.14),
                      spreadRadius: 0,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: size * 0.18,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: child,
        );
      },
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.34),
                    Colors.white.withValues(alpha: 0.04),
                    Colors.black.withValues(alpha: 0.16),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.32),
                  width: size >= 48 ? 1.3 : 1.0,
                ),
              ),
            ),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _LogoBar(height: size * 0.22, width: size * 0.085),
                  SizedBox(width: size * 0.058),
                  _LogoBar(height: size * 0.44, width: size * 0.085),
                  SizedBox(width: size * 0.058),
                  _LogoBar(height: size * 0.56, width: size * 0.085),
                  SizedBox(width: size * 0.058),
                  _LogoBar(height: size * 0.34, width: size * 0.085),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoBar extends StatelessWidget {
  const _LogoBar({required this.height, required this.width});

  final double height;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white,
            Colors.white.withValues(alpha: 0.88),
          ],
        ),
        borderRadius: BorderRadius.circular(width),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }
}
