import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../utils/constants.dart';
import '../common/app_button.dart';

class RewardDialog extends StatelessWidget {
  final int earnedXp;
  final int stars;
  final VoidCallback onContinue;

  const RewardDialog({
    super.key,
    required this.earnedXp,
    required this.stars,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.borderRadiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Glowing star icon with entrance scale bounce
            const Icon(
                  Icons.stars_rounded,
                  size: 72,
                  color: AppColors.warmYellow,
                )
                .animate()
                .scale(
                  begin: const Offset(0.5, 0.5),
                  end: const Offset(1.0, 1.0),
                  duration: 500.ms,
                  curve: Curves.elasticOut,
                )
                .shimmer(duration: 1500.ms, color: Colors.white),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Lesson Completed!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.darkCharcoal,
              ),
            ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (index) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    index < stars ? Icons.star : Icons.star_border,
                    size: 36,
                    color: AppColors.warmYellow,
                  ),
                ),
              ),
            ).animate().scale(
              delay: 200.ms,
              duration: 400.ms,
              curve: Curves.elasticOut,
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightGreenBackground,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.bolt, color: AppColors.forestGreen),
                      const SizedBox(width: 8),
                      Text(
                        '+$earnedXp XP Earned',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.forestGreen,
                        ),
                      ),
                    ],
                  ),
                )
                .animate()
                .fadeIn(delay: 400.ms, duration: 400.ms)
                .slideY(begin: 0.3, end: 0),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              text: 'Continue',
              onPressed: () {
                Navigator.of(context).pop();
                onContinue();
              },
            ).animate().fadeIn(delay: 600.ms, duration: 300.ms),
          ],
        ),
      ),
    );
  }
}
