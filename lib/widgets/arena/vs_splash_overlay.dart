import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../config/theme/app_radius.dart';

class DuelVsSplashOverlay extends StatefulWidget {
  final String player1Name;
  final String player2Name;
  final VoidCallback onDismissed;

  const DuelVsSplashOverlay({
    super.key,
    required this.player1Name,
    required this.player2Name,
    required this.onDismissed,
  });

  @override
  State<DuelVsSplashOverlay> createState() => _DuelVsSplashOverlayState();
}

class _DuelVsSplashOverlayState extends State<DuelVsSplashOverlay> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2400), () {
      if (mounted) {
        widget.onDismissed();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onDismissed,
      child: Material(
        color: Colors.black.withValues(alpha: 0.85),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Background angled energy beam lines
            Positioned.fill(
              child: CustomPaint(painter: _VsBackgroundPainter()),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Player 1 Card (Left -> Center)
                    Align(
                      alignment: Alignment.centerLeft,
                      child:
                          Container(
                            width: MediaQuery.of(context).size.width * 0.7,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.forest800,
                                  AppColors.forest900,
                                ],
                              ),
                              borderRadius: const BorderRadius.only(
                                topRight: Radius.circular(AppRadius.card),
                                bottomRight: Radius.circular(AppRadius.card),
                                topLeft: Radius.circular(AppRadius.chip),
                                bottomLeft: Radius.circular(AppRadius.chip),
                              ),
                              border: Border.all(
                                color: AppColors.semanticGreen,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.semanticGreen.withValues(
                                    alpha: 0.4,
                                  ),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: AppColors.semanticGreen,
                                  child: const Icon(
                                    Icons.person,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'YOU',
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.semanticGreen,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                      Text(
                                        widget.player1Name,
                                        style: AppTypography.h3.copyWith(
                                          color: Colors.white,
                                          fontSize: 18,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ).animate().slideX(
                            begin: -1.5,
                            end: 0,
                            duration: 400.ms,
                            curve: Curves.easeOutBack,
                          ),
                    ),

                    const SizedBox(height: 30),

                    // Dramatic Glowing VS Emblem
                    Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(
                              colors: [AppColors.coralRed, AppColors.gold500],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.gold500.withValues(alpha: 0.8),
                                blurRadius: 30,
                                spreadRadius: 8,
                              ),
                            ],
                          ),
                          child: Text(
                            'VS',
                            style: AppTypography.h1ExtraBold.copyWith(
                              color: Colors.white,
                              fontSize: 42,
                              fontStyle: FontStyle.italic,
                              letterSpacing: 2,
                              shadows: [
                                Shadow(
                                  color: Colors.black54,
                                  blurRadius: 10,
                                  offset: Offset(3, 3),
                                ),
                              ],
                            ),
                          ),
                        )
                        .animate()
                        .scale(
                          begin: const Offset(0, 0),
                          end: const Offset(1.2, 1.2),
                          duration: 500.ms,
                          delay: 200.ms,
                          curve: Curves.elasticOut,
                        )
                        .then()
                        .shake(
                          hz: 5,
                          offset: const Offset(4, 4),
                          duration: 300.ms,
                        ),

                    const SizedBox(height: 30),

                    // Player 2 Card (Right -> Center)
                    Align(
                      alignment: Alignment.centerRight,
                      child:
                          Container(
                            width: MediaQuery.of(context).size.width * 0.7,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.forest900,
                                  AppColors.forest800,
                                ],
                              ),
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(AppRadius.card),
                                bottomLeft: Radius.circular(AppRadius.card),
                                topRight: Radius.circular(AppRadius.chip),
                                bottomRight: Radius.circular(AppRadius.chip),
                              ),
                              border: Border.all(
                                color: AppColors.coralRed,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.coralRed.withValues(
                                    alpha: 0.4,
                                  ),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'OPPONENT',
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.coralRed,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                      Text(
                                        widget.player2Name,
                                        style: AppTypography.h3.copyWith(
                                          color: Colors.white,
                                          fontSize: 18,
                                        ),
                                        textAlign: TextAlign.end,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 14),
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: AppColors.coralRed,
                                  child: const Icon(
                                    Icons.smart_toy,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                              ],
                            ),
                          ).animate().slideX(
                            begin: 1.5,
                            end: 0,
                            duration: 400.ms,
                            curve: Curves.easeOutBack,
                          ),
                    ),
                    const SizedBox(height: 40),

                    Text(
                          'BATTLE STARTING...',
                          style: AppTypography.labelBold.copyWith(
                            color: AppColors.gold400,
                            letterSpacing: 3,
                            fontSize: 16,
                          ),
                        )
                        .animate(onComplete: (c) => c.repeat(reverse: true))
                        .fadeIn(delay: 600.ms)
                        .scale(
                          begin: const Offset(0.95, 0.95),
                          end: const Offset(1.05, 1.05),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 200.ms),
    );
  }
}

class _VsBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final slashPaint1 = Paint()
      ..color = AppColors.gold500.withValues(alpha: 0.15)
      ..strokeWidth = 35
      ..style = PaintingStyle.stroke;

    final slashPaint2 = Paint()
      ..color = AppColors.coralRed.withValues(alpha: 0.15)
      ..strokeWidth = 25
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(-50, size.height * 0.2),
      Offset(size.width + 50, size.height * 0.6),
      slashPaint1,
    );
    canvas.drawLine(
      Offset(-50, size.height * 0.4),
      Offset(size.width + 50, size.height * 0.8),
      slashPaint2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
