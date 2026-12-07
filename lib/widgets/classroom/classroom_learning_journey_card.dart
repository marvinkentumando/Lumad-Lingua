import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../models/progress_model.dart';
import '../../utils/app_localizations.dart';

class ClassroomLearningJourneyCard extends StatelessWidget {
  final UserProgressModel progress;
  final String langCode;

  const ClassroomLearningJourneyCard({
    super.key,
    required this.progress,
    required this.langCode,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 16,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFFD54F),
            AppColors.gold500,
            Color(0xFFFFA000),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.gold700, width: 2.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFFC78C00),
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: AppColors.forest900),
        child: Row(
          children: [
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: AppColors.forest900,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${progress.totalLessonsCompleted}',
                        style: AppTypography.displayNumber.copyWith(
                          color: AppColors.forest900,
                          fontSize: 22,
                        ),
                      ),
                      Text(
                        RegionalStrings.get(
                          langCode,
                          'lessonsFinished',
                        ),
                        style: AppTypography.caption.copyWith(
                          color: AppColors.forest800,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              width: 1,
              height: 36,
              color: AppColors.forest900.withValues(alpha: 0.3),
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.star_outline,
                    color: AppColors.forest900,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${progress.overallMasteryPercentage.toInt()}%',
                        style: AppTypography.displayNumber.copyWith(
                          color: AppColors.forest900,
                          fontSize: 22,
                        ),
                      ),
                      Text(
                        RegionalStrings.get(
                          langCode,
                          'skillsMastered',
                        ),
                        style: AppTypography.caption.copyWith(
                          color: AppColors.forest800,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
