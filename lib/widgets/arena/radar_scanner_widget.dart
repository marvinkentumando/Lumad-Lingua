import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';

class RadarScannerWidget extends StatefulWidget {
  final int searchTimeLeft;
  final VoidCallback? onCancel;

  const RadarScannerWidget({
    super.key,
    required this.searchTimeLeft,
    this.onCancel,
  });

  @override
  State<RadarScannerWidget> createState() => _RadarScannerWidgetState();
}

class _RadarScannerWidgetState extends State<RadarScannerWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 240,
          height: 240,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Radar sweep and rings
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return CustomPaint(
                    size: const Size(240, 240),
                    painter: _RadarPainter(progress: _controller.value),
                  );
                },
              ),
              // Center avatar / search emblem
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.forest900,
                  border: Border.all(color: AppColors.gold500, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold500.withValues(alpha: 0.5),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.sports_kabaddi,
                  color: AppColors.gold400,
                  size: 32,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Searching for a rival learner...',
          style: AppTypography.h3.copyWith(color: AppColors.creamText),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.gold500.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.gold500.withValues(alpha: 0.6)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.timer, color: AppColors.gold400, size: 18),
              const SizedBox(width: 8),
              Text(
                'Searching: 00:${widget.searchTimeLeft.toString().padLeft(2, '0')}',
                style: AppTypography.labelBold.copyWith(
                  color: AppColors.gold400,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RadarPainter extends CustomPainter {
  final double progress;

  _RadarPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    // Background circle
    final bgPaint = Paint()
      ..color = AppColors.forest800.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, maxRadius, bgPaint);

    // Concentric Radar Rings
    final ringPaint = Paint()
      ..color = AppColors.gold500.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawCircle(center, maxRadius * 0.33, ringPaint);
    canvas.drawCircle(center, maxRadius * 0.66, ringPaint);
    canvas.drawCircle(center, maxRadius * 0.98, ringPaint);

    // Crosshairs
    final axisPaint = Paint()
      ..color = AppColors.gold500.withValues(alpha: 0.2)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx, center.dy - maxRadius),
      Offset(center.dx, center.dy + maxRadius),
      axisPaint,
    );
    canvas.drawLine(
      Offset(center.dx - maxRadius, center.dy),
      Offset(center.dx + maxRadius, center.dy),
      axisPaint,
    );

    // Pulsing expanding wave
    final waveRadius = (progress * maxRadius);
    final waveAlpha = (1.0 - progress).clamp(0.0, 1.0);
    final wavePaint = Paint()
      ..color = AppColors.gold400.withValues(alpha: waveAlpha * 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, waveRadius, wavePaint);

    // Rotating Sweep Beam
    final angle = progress * 2 * math.pi;
    final sweepGradient = SweepGradient(
      center: Alignment.center,
      startAngle: 0.0,
      endAngle: math.pi / 2,
      colors: [
        AppColors.gold400.withValues(alpha: 0.5),
        AppColors.gold500.withValues(alpha: 0.0),
      ],
      transform: GradientRotation(angle - math.pi / 2),
    );

    final sweepPaint = Paint()
      ..shader = sweepGradient.createShader(
        Rect.fromCircle(center: center, radius: maxRadius),
      )
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, maxRadius, sweepPaint);

    // Sweep Line
    final lineEnd = Offset(
      center.dx + maxRadius * math.cos(angle),
      center.dy + maxRadius * math.sin(angle),
    );
    final linePaint = Paint()
      ..color = AppColors.gold300
      ..strokeWidth = 2.0;
    canvas.drawLine(center, lineEnd, linePaint);

    // Simulated learner ping dots in Mindanao region radar space
    final pings = [
      Offset(
        center.dx + maxRadius * 0.45 * math.cos(0.8),
        center.dy + maxRadius * 0.45 * math.sin(0.8),
      ),
      Offset(
        center.dx + maxRadius * 0.65 * math.cos(2.4),
        center.dy + maxRadius * 0.65 * math.sin(2.4),
      ),
      Offset(
        center.dx + maxRadius * 0.30 * math.cos(4.2),
        center.dy + maxRadius * 0.30 * math.sin(4.2),
      ),
    ];

    final pingDotPaint = Paint()
      ..color = AppColors.gold400
      ..style = PaintingStyle.fill;

    final pingGlowPaint = Paint()
      ..color = AppColors.gold500.withValues(
        alpha: (math.sin(progress * 2 * math.pi).abs() * 0.6),
      )
      ..style = PaintingStyle.fill;

    for (final dot in pings) {
      canvas.drawCircle(dot, 7.0, pingGlowPaint);
      canvas.drawCircle(dot, 3.5, pingDotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
