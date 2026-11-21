import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class AmbientBackground extends StatelessWidget {
  const AmbientBackground({
    super.key,
    required this.child,
    this.accentColor,
    this.secondaryColor,
    this.intensity = 1.0,
  });

  final Widget child;
  final Color? accentColor;
  final Color? secondaryColor;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clamped = intensity.clamp(0.0, 1.8);
    final primary = accentColor ?? (isDark ? AppColors.primaryDark : AppColors.primaryLight);
    final secondary = secondaryColor ?? (isDark ? AppColors.secondaryDark : AppColors.secondaryLight);
    final tertiary = isDark ? AppColors.accentCyan : const Color(0xFF38BDF8);

    final primaryAlpha = (isDark ? 0.24 : 0.13) * clamped;
    final secondaryAlpha = (isDark ? 0.22 : 0.11) * clamped;
    final tertiaryAlpha = (isDark ? 0.13 : 0.08) * clamped;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: constraints.hasBoundedWidth ? constraints.maxWidth : null,
          height: constraints.hasBoundedHeight ? constraints.maxHeight : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? const [
                        Color(0xFF070A13),
                        AppColors.darkBg,
                        Color(0xFF04060B),
                      ]
                    : const [
                        Color(0xFFF8FAFE),
                        AppColors.lightBg,
                        Color(0xFFEEF3FA),
                      ],
              ),
            ),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        Positioned(
                          top: -110,
                          right: -90,
                          child: _AuroraOrb(
                            size: 320,
                            color: primary,
                            opacity: primaryAlpha.clamp(0.0, 0.55),
                          ),
                        ),
                        Positioned(
                          top: 140,
                          left: -120,
                          child: _AuroraOrb(
                            size: 300,
                            color: secondary,
                            opacity: secondaryAlpha.clamp(0.0, 0.5),
                          ),
                        ),
                        Positioned(
                          bottom: -120,
                          right: -60,
                          child: _AuroraOrb(
                            size: 280,
                            color: tertiary,
                            opacity: tertiaryAlpha.clamp(0.0, 0.4),
                          ),
                        ),
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(alpha: isDark ? 0.025 : 0.35),
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: isDark ? 0.18 : 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                child,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AuroraOrb extends StatelessWidget {
  const _AuroraOrb({
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: opacity * 0.42),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.48, 1.0],
        ),
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 20,
    this.blur = 14,
    this.color,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double blur;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final baseFill = color ??
        (isDark ? AppColors.darkGlass : AppColors.lightGlass);
    final topFill = color != null
        ? Color.lerp(color!, Colors.white, isDark ? 0.06 : 0.14)!
        : (isDark
            ? const Color(0xCC161E34)
            : Colors.white.withValues(alpha: 0.92));
    final bottomFill = color != null
        ? baseFill
        : (isDark
            ? const Color(0xB30D1220)
            : const Color(0xCCF4F7FC));

    final resolvedBorder = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.11)
            : AppColors.lightBorder.withValues(alpha: 0.92));

    Widget content = Padding(
      padding: padding ?? EdgeInsets.zero,
      child: child,
    );

    if (onTap != null) {
      final primary = Theme.of(context).colorScheme.primary;
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          splashColor: primary.withValues(alpha: 0.12),
          highlightColor: primary.withValues(alpha: 0.06),
          child: content,
        ),
      );
    }

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topFill, bottomFill],
        ),
        border: Border.all(color: resolvedBorder, width: 1),
      ),
      child: content,
    );

    if (blur > 0) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: surface,
      );
    }

    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.34)
                : const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: isDark ? 24 : 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: surface,
      ),
    );

    if (margin != null) {
      return Padding(padding: margin!, child: card);
    }
    return card;
  }
}

class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.height = 54,
    this.borderRadius = 16,
    this.colors,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final double height;
  final double borderRadius;
  final List<Color>? colors;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(borderRadius);

    final activeColors = colors != null && colors!.length >= 2
        ? colors!
        : (isDark
            ? const [AppColors.primaryDark, AppColors.accentCyan]
            : const [AppColors.primaryLight, Color(0xFF0891B2)]);

    final avgLuminance = activeColors
            .map((c) => c.computeLuminance())
            .reduce((a, b) => a + b) /
        activeColors.length;
    final foreground = enabled
        ? (avgLuminance > 0.44 ? const Color(0xFF041C13) : Colors.white)
        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38);

    final disabledBg = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : const Color(0xFFE2E8F0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final expandWidth = constraints.hasBoundedWidth;
        return PressScale(
          scale: enabled ? 0.97 : 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: expandWidth ? constraints.maxWidth : null,
            height: height,
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: enabled
                  ? LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: activeColors,
                    )
                  : null,
              color: enabled ? null : disabledBg,
              border: Border.all(
                color: enabled
                    ? Colors.white.withValues(alpha: isDark ? 0.28 : 0.22)
                    : Colors.white.withValues(alpha: isDark ? 0.06 : 0.3),
                width: 1,
              ),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: activeColors.first.withValues(alpha: isDark ? 0.36 : 0.26),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                fit: expandWidth ? StackFit.expand : StackFit.passthrough,
                children: [
                  if (enabled)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withValues(alpha: 0.22),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.52],
                            ),
                          ),
                        ),
                      ),
                    ),
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: onPressed,
                      borderRadius: radius,
                      splashColor: Colors.white.withValues(alpha: 0.22),
                      highlightColor: Colors.white.withValues(alpha: 0.1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Center(
                          widthFactor: expandWidth ? null : 1.0,
                          child: IconTheme(
                            data: IconThemeData(color: foreground, size: 20),
                            child: DefaultTextStyle.merge(
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: foreground,
                              ),
                              child: child,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.96,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final animated = AnimatedScale(
      scale: _pressed ? widget.scale : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: widget.child,
    );

    if (widget.onTap == null) {
      return Listener(
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: animated,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap,
      child: animated,
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 4,
          height: hasSubtitle ? 34 : 22,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const [AppColors.primaryDark, AppColors.accentCyan]
                  : const [AppColors.primaryLight, AppColors.secondaryLight],
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(alpha: isDark ? 0.5 : 0.28),
                blurRadius: 10,
                spreadRadius: 0.5,
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                  height: 1.25,
                ),
              ),
              if (hasSubtitle) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurface.withValues(alpha: 0.62),
                    height: 1.3,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}
