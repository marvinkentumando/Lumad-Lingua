import 'package:flutter/material.dart';

import '../../utils/constants.dart';

class LessonProgressBar extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const LessonProgressBar({
    super.key,
    required this.currentStep,
    required this.totalSteps,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalSteps > 0
        ? (currentStep / totalSteps).clamp(0.0, 1.0)
        : 0.0;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: progress),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final double fullWidth = constraints.maxWidth;
            final double progressWidth = fullWidth * animatedValue;

            return SizedBox(
              height: 12,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Background Track
                  Container(
                    width: fullWidth,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.softGray,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),

                  // Animated Progress Bar Fill with Gradient
                  Container(
                    width: progressWidth,
                    height: 10,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.forestGreen, AppColors.brightGreen],
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),

                  // Leading Edge Glowing Spark Knob
                  if (animatedValue > 0.02)
                    Positioned(
                      left: (progressWidth - 6).clamp(0.0, fullWidth - 12),
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.gold400,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold400.withValues(alpha: 0.8),
                              blurRadius: 6,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
