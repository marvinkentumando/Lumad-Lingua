import 'package:flutter/material.dart';

import '../../utils/constants.dart';

class StreakIndicator extends StatelessWidget {
  final int streakDays;
  final VoidCallback? onTap;

  const StreakIndicator({super.key, required this.streakDays, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.gold500.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.gold500.withValues(alpha: 0.5),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              offset: const Offset(0, 2),
              blurRadius: 4,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.local_fire_department_rounded,
              color: AppColors.gold400,
              size: 18,
            ),
            const SizedBox(width: 4),
            Text(
              '$streakDays',
              style: AppTypography.labelBold.copyWith(
                color: AppColors.gold400,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
