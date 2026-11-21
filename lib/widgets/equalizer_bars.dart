import 'dart:math' as math;

import 'package:flutter/material.dart';

class EqualizerBars extends StatefulWidget {
  const EqualizerBars({
    super.key,
    required this.isPlaying,
    this.barCount = 4,
    this.height = 18,
    this.barWidth = 3,
    this.spacing = 2.5,
    this.color,
    this.secondaryColor,
    this.presetFactor = 1.0,
  });

  final bool isPlaying;
  final int barCount;
  final double height;
  final double barWidth;
  final double spacing;
  final Color? color;
  final Color? secondaryColor;
  final double presetFactor;

  @override
  State<EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<EqualizerBars> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
    if (widget.isPlaying) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant EqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final primary = widget.color ?? scheme.primary;
    final secondary = widget.secondaryColor ?? scheme.secondary;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final phase = _controller.value * 2 * math.pi;
        return SizedBox(
          height: widget.height,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(widget.barCount, (index) {
              final wave1 = math.sin(phase * (1 + (index % 3)) + index * 0.88);
              final wave2 = math.cos(phase * 2.0 + index * 1.35);
              final wave3 = math.sin(phase * 3.0 - index * 0.65);
              final combined = wave1 * 0.5 + wave2 * 0.34 + wave3 * 0.16;
              final normalized = widget.isPlaying
                  ? ((combined + 1) / 2).clamp(0.16, 1.0)
                  : (0.18 + (index % 3) * 0.08);
              final barHeight = (widget.height * normalized * widget.presetFactor).clamp(
                widget.height * 0.15,
                widget.height,
              );
              final t = widget.barCount > 1 ? index / (widget.barCount - 1) : 0.0;
              final baseColor = Color.lerp(primary, secondary, t) ?? primary;
              final peakColor = Color.lerp(baseColor, Colors.white, 0.28) ?? baseColor;

              return Padding(
                padding: EdgeInsets.symmetric(horizontal: widget.spacing / 2),
                child: AnimatedContainer(
                  duration: Duration(milliseconds: widget.isPlaying ? 85 : 200),
                  curve: Curves.easeOutCubic,
                  width: widget.barWidth,
                  height: barHeight,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [baseColor, peakColor],
                    ),
                    borderRadius: BorderRadius.circular(widget.barWidth),
                    boxShadow: widget.isPlaying
                        ? [
                            BoxShadow(
                              color: baseColor.withValues(alpha: 0.48),
                              blurRadius: 6,
                              spreadRadius: 0.2,
                            ),
                          ]
                        : null,
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
