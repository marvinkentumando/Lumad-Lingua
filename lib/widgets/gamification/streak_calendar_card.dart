import 'package:flutter/material.dart';
import '../../utils/constants.dart';

class StreakCalendarCard extends StatelessWidget {
  final int streakDays;
  final List<DateTime> activeDays;

  const StreakCalendarCard({
    super.key,
    required this.streakDays,
    required this.activeDays,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardColor(context),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Activity Streak',
                style: AppTypography.h3.copyWith(
                  color: AppColors.textColor(context),
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.local_fire_department, color: AppColors.terracotta, size: 22),
                  const SizedBox(width: 4),
                  Text(
                    '$streakDays Days',
                    style: AppTypography.streak,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Keep your learning momentum going by practicing daily!',
            style: AppTypography.body.copyWith(
              color: AppColors.subtitleColor(context),
            ),
          ),
        ],
      ),
    );
  }
}
