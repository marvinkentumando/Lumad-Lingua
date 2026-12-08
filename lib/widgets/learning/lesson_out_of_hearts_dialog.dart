import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../widgets/common/brand_button.dart';

class LessonOutOfHeartsDialog extends StatelessWidget {
  final int refillCost;
  final bool hasStreakDiscount;
  final VoidCallback onExit;
  final VoidCallback onRefillCrystals;

  const LessonOutOfHeartsDialog({
    super.key,
    required this.refillCost,
    required this.hasStreakDiscount,
    required this.onExit,
    required this.onRefillCrystals,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Out of Hearts! 💔', style: AppTypography.h3),
      content: Text(
        'You have lost all 5 hearts due to mistakes. Refill your hearts with $refillCost crystals${hasStreakDiscount ? " (⚡ 50% 7-Day Streak Discount!)" : ""} or exit the lesson.',
        style: AppTypography.body,
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: BrandButton(
                text: 'Exit Lesson',
                type: BrandButtonType.secondary,
                onPressed: onExit,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: BrandButton(
                text: 'Refill (-$refillCost 💎)',
                type: BrandButtonType.gold,
                onPressed: onRefillCrystals,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
