import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class SoundifyLogo extends StatelessWidget {
  const SoundifyLogo({super.key, this.size = 72, this.showGlow = true});

  final double size;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDark, AppColors.secondaryDark],
        ),
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.35),
                  blurRadius: size * 0.4,
                  spreadRadius: 2,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _Bar(height: size * 0.22, width: size * 0.085),
            SizedBox(width: size * 0.06),
            _Bar(height: size * 0.44, width: size * 0.085),
            SizedBox(width: size * 0.06),
            _Bar(height: size * 0.56, width: size * 0.085),
            SizedBox(width: size * 0.06),
            _Bar(height: size * 0.34, width: size * 0.085),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.height, required this.width});

  final double height;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(width),
      ),
    );
  }
}
