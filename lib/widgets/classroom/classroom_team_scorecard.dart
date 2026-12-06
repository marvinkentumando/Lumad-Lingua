import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../utils/constants.dart';
import '../../utils/app_localizations.dart';
import '../../providers/localization_provider.dart';
import '../common/brand_card.dart';

class ClassroomTeamScorecard extends ConsumerWidget {
  final int totalClassXp;
  final double avgStreak;
  final int targetXp;
  final double milestoneProgress;
  final VoidCallback onOpenMilestoneChest;

  const ClassroomTeamScorecard({
    super.key,
    required this.totalClassXp,
    required this.avgStreak,
    required this.targetXp,
    required this.milestoneProgress,
    required this.onOpenMilestoneChest,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final langCode = ref.watch(localizationProvider);
    final isUnlocked = milestoneProgress >= 1.0;

    return BrandCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.analytics_rounded,
                color: AppColors.gold500,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                RegionalStrings.get(langCode, 'classTeamScorecard'),
                style: AppTypography.h3.copyWith(
                  color: Colors.white,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      RegionalStrings.get(langCode, 'teamClassXp'),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$totalClassXp XP',
                      style: AppTypography.labelBold.copyWith(
                        color: AppColors.gold400,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 32, color: AppColors.forest700),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        RegionalStrings.get(langCode, 'classAverageStreak'),
                        style: AppTypography.caption.copyWith(
                          color: AppColors.creamBorder,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${avgStreak.toStringAsFixed(1)} ${RegionalStrings.get(langCode, 'days')}',
                        style: AppTypography.labelBold.copyWith(
                          color: AppColors.gold400,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${RegionalStrings.get(langCode, 'communityGoal')} ($targetXp XP)',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.creamBorder,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(milestoneProgress * 100).toInt()}%',
                        style: AppTypography.labelBold.copyWith(
                          color: AppColors.gold400,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: onOpenMilestoneChest,
                        child:
                            Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isUnlocked
                                        ? AppColors.gold500
                                        : AppColors.gold500.withValues(
                                            alpha: 0.2,
                                          ),
                                    border: Border.all(
                                      color: AppColors.gold500,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Text(
                                    isUnlocked ? '👑' : '🎁',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                )
                                .animate(onPlay: (c) => c.repeat(reverse: true))
                                .scale(
                                  begin: const Offset(0.9, 0.9),
                                  end: const Offset(1.18, 1.18),
                                  duration: 700.ms,
                                ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: milestoneProgress,
                  minHeight: 10,
                  backgroundColor: AppColors.forest900,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.gold500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
