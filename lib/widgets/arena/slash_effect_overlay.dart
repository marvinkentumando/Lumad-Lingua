import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';

class SlashEffectOverlay extends StatefulWidget {
  final String title;
  final String subtitle;
  final VoidCallback onFinished;

  const SlashEffectOverlay({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onFinished,
  });

  @override
  State<SlashEffectOverlay> createState() => _SlashEffectOverlayState();
}

class _SlashEffectOverlayState extends State<SlashEffectOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _controller.forward().then((_) {
      if (mounted) {
        widget.onFinished();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Slash lines animation
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                size: Size.infinite,
                painter: _SlashPainter(progress: _controller.value),
              );
            },
          ),
          // Floating Speed Streak Crit Text
          Center(
            child:
                Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.gold500, AppColors.coralRed],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold500.withValues(alpha: 0.8),
                            blurRadius: 20,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.flash_on,
                                color: Colors.white,
                                size: 28,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                widget.title,
                                style: AppTypography.h2ExtraBold.copyWith(
                                  color: Colors.white,
                                  fontSize: 22,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            widget.subtitle,
                            style: AppTypography.labelBold.copyWith(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    )
                    .animate()
                    .scale(
                      begin: const Offset(0.3, 0.3),
                      end: const Offset(1.1, 1.1),
                      duration: 250.ms,
                      curve: Curves.elasticOut,
                    )
                    .then()
                    .shake(hz: 6, offset: const Offset(6, 0), duration: 250.ms)
                    .fadeOut(delay: 300.ms, duration: 300.ms),
          ),
        ],
      ),
    );
  }
}

class _SlashPainter extends CustomPainter {
  final double progress;

  _SlashPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1.0) return;

    final width = size.width;
    final height = size.height;

    // Primary diagonal slash line
    final p1Start = Offset(width * 0.1, height * 0.35);
    final p1End = Offset(width * 0.9, height * 0.65);

    // Secondary cross slash line
    final p2Start = Offset(width * 0.85, height * 0.30);
    final p2End = Offset(width * 0.15, height * 0.70);

    final lineProgress = (progress * 2.0).clamp(0.0, 1.0);
    final fadeOut = (1.0 - progress).clamp(0.0, 1.0);

    final currentP1End = Offset(
      p1Start.dx + (p1End.dx - p1Start.dx) * lineProgress,
      p1Start.dy + (p1End.dy - p1Start.dy) * lineProgress,
    );

    final currentP2End = Offset(
      p2Start.dx + (p2End.dx - p2Start.dx) * lineProgress,
      p2Start.dy + (p2End.dy - p2Start.dy) * lineProgress,
    );

    // Glowing Slash Paint
    final slashGlowPaint = Paint()
      ..color = AppColors.gold400.withValues(alpha: fadeOut * 0.8)
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    final slashCorePaint = Paint()
      ..color = Colors.white.withValues(alpha: fadeOut)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    final slashRedPaint = Paint()
      ..color = AppColors.coralRed.withValues(alpha: fadeOut * 0.7)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    // Draw main slash
    canvas.drawLine(p1Start, currentP1End, slashGlowPaint);
    canvas.drawLine(p1Start, currentP1End, slashCorePaint);

    // Draw secondary cross slash
    if (progress > 0.15) {
      canvas.drawLine(p2Start, currentP2End, slashRedPaint);
      canvas.drawLine(p2Start, currentP2End, slashCorePaint);
    }

    // Sparkle particles burst at intersection
    final center = Offset(width / 2, height / 2);
    final rng = math.Random(42);

    for (int i = 0; i < 12; i++) {
      final angle = (i / 12) * 2 * math.pi;
      final dist = (progress * 80) + (rng.nextDouble() * 20);
      final sparkPos = Offset(
        center.dx + dist * math.cos(angle),
        center.dy + dist * math.sin(angle),
      );

      final sparkPaint = Paint()
        ..color = (i % 2 == 0 ? AppColors.gold400 : AppColors.coralRed)
            .withValues(alpha: fadeOut)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(sparkPos, (4.0 * fadeOut).clamp(1.0, 6.0), sparkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SlashPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
