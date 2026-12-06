import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../models/achievement_model.dart';
import '../../utils/constants.dart';
import '../../utils/audio_helper.dart';
import '../../providers/theme_provider.dart';
import '../common/brand_card.dart';
import '../common/brand_button.dart';

class AchievementBadgeWidget extends ConsumerWidget {
  final AchievementModel achievement;

  const AchievementBadgeWidget({super.key, required this.achievement});

  void _showBadgeDetailsDialog(
    BuildContext context,
    bool isUnlocked,
    double progress,
    String remainingText,
    WidgetRef ref,
  ) {
    AudioHelper.playSfx(
      isUnlocked ? AudioHelper.sfxSuccess : AudioHelper.sfxClick,
      enabled: ref.read(soundEffectsProvider),
    );
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (isUnlocked ? AppColors.gold500 : Colors.grey)
                    .withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Text(
                achievement.resolvedEmoji,
                style: const TextStyle(fontSize: 32),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(achievement.title, style: AppTypography.h3),
                  Text(
                    isUnlocked ? 'Unlocked Milestone' : 'Locked Milestone',
                    style: AppTypography.caption.copyWith(
                      color: isUnlocked
                          ? AppColors.semanticGreen
                          : AppColors.terracotta,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(achievement.description, style: AppTypography.bodyLarge),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.cardColor(context),
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.creamBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        achievement.criteriaType == 'xp'
                            ? 'XP Requirement'
                            : 'Milestone Target',
                        style: AppTypography.labelBold,
                      ),
                      Text(
                        achievement.criteriaType == 'classroom' ||
                                achievement.criteriaType == 'night'
                            ? (isUnlocked ? 'Completed' : 'Pending')
                            : '${achievement.targetValue} ${_getCriteriaUnit(achievement.criteriaType)}',
                        style: AppTypography.xpValue,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (isUnlocked) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Status', style: AppTypography.labelBold),
                        Text(
                          achievement.unlockedAt != null
                              ? 'Unlocked on ${achievement.unlockedAt!.toLocal().toString().split(' ')[0]}'
                              : 'Successfully Unlocked',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.semanticGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Progress', style: AppTypography.caption),
                        Text(
                          '${(progress * 100).toInt()}% ($remainingText)',
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: AppColors.creamBorder,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.gold500,
                        ),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        actions: [
          BrandButton(
            text: 'Close',
            type: BrandButtonType.primary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  static String _getCriteriaUnit(String criteriaType) {
    switch (criteriaType) {
      case 'streak':
        return 'Days';
      case 'pronunciation':
        return 'Recordings';
      case 'dictionary':
        return 'Words';
      case 'crystal':
        return 'Crystals';
      case 'lesson':
        return 'Lessons';
      case 'duel':
        return 'Wins';
      case 'classroom':
        return 'Class';
      case 'night':
        return 'Session';
      case 'xp':
      default:
        return 'XP';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUnlocked = achievement.isUnlocked;
    final progress = achievement.progressRatio;
    final target = achievement.targetValue;
    final unitName = _getCriteriaUnit(achievement.criteriaType);
    final remaining = (target * (1.0 - progress)).round();
    final remainingText =
        achievement.criteriaType == 'classroom' ||
            achievement.criteriaType == 'night'
        ? (isUnlocked ? 'Completed' : 'Pending')
        : '$remaining $unitName needed';

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lockedBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    final lockedBorderColor = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFCBD5E1);

    return BrandCard(
      onTap: () =>
          _showBadgeDetailsDialog(context, isUnlocked, progress, remainingText, ref),
      backgroundColor: isUnlocked ? AppColors.gold500 : lockedBg,
      border: Border.all(
        color: isUnlocked ? AppColors.gold700 : lockedBorderColor,
        width: isUnlocked ? 2.0 : 1.0,
      ),
      child: Opacity(
        opacity: isUnlocked ? 1.0 : 0.88,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Emoji Medallion Container
            Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: isUnlocked
                        ? AppColors.forest900.withValues(alpha: 0.12)
                        : (isDark ? Colors.white12 : Colors.grey.shade300),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isUnlocked
                          ? AppColors.forest900
                          : lockedBorderColor,
                      width: 2.2,
                    ),
                    boxShadow: [
                      if (isUnlocked)
                        BoxShadow(
                          color: AppColors.gold700.withValues(alpha: 0.4),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        achievement.resolvedEmoji,
                        style: const TextStyle(fontSize: 28),
                      ),
                      if (!isUnlocked)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: AppColors.forest700,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.lock,
                              color: Colors.white,
                              size: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                )
                .animate(target: isUnlocked ? 1.0 : 0.0)
                .shimmer(
                  duration: 1800.ms,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              achievement.title,
              style: AppTypography.lessonTitle.copyWith(
                color: isUnlocked ? AppColors.forest900 : AppColors.creamText2,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Expanded(
              child: Text(
                achievement.description,
                style: AppTypography.caption.copyWith(
                  color: isUnlocked
                      ? AppColors.forest800
                      : AppColors.creamText2,
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 6),
            if (isUnlocked)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.forest900,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                ),
                child: Text(
                  'UNLOCKED',
                  style: AppTypography.labelBold.copyWith(
                    color: AppColors.gold500,
                    fontSize: 9,
                  ),
                ),
              )
            else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    remainingText,
                    style: AppTypography.xpValue.copyWith(
                      fontSize: 10,
                      color: AppColors.gold800,
                    ),
                  ),
                  Text(
                    '${(progress * 100).toInt()}%',
                    style: AppTypography.caption.copyWith(fontSize: 10),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: AppColors.creamBorder,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.gold500,
                  ),
                  minHeight: 6,
                ),
              ),
            ],
          ],
        ),
      ),
    ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack);
  }
}
