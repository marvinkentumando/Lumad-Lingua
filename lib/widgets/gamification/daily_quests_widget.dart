import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../utils/constants.dart';
import '../../utils/audio_helper.dart';
import '../../providers/theme_provider.dart';
import '../../providers/daily_quests_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../common/brand_button.dart';
import '../common/guest_lock_dialog.dart';

class DailyQuestsWidget extends ConsumerStatefulWidget {
  const DailyQuestsWidget({super.key});

  @override
  ConsumerState<DailyQuestsWidget> createState() => _DailyQuestsWidgetState();
}

class _DailyQuestsWidgetState extends ConsumerState<DailyQuestsWidget> {
  void _showQuestsModal(BuildContext context) {
    HapticFeedback.lightImpact();
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      showGuestLockDialog(
        context,
        title: 'Daily Quests Locked 🎯',
        message: 'Sign in to complete daily quests, track your challenge goals, and collect crystal rewards!',
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.modal),
        ),
      ),
      builder: (sheetContext) {
        final isDark = Theme.of(sheetContext).brightness == Brightness.dark;

        return Consumer(
          builder: (context, ref, child) {
            final quests = ref.watch(dailyQuestsProvider);

            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: EdgeInsets.only(
                    left: AppSpacing.md,
                    right: AppSpacing.md,
                    top: AppSpacing.md,
                    bottom:
                        MediaQuery.of(sheetContext).viewInsets.bottom +
                        AppSpacing.md,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Daily Quests',
                            style: AppTypography.h2.copyWith(
                              color: AppColors.textColor(sheetContext),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.close,
                              color: AppColors.subtitleColor(sheetContext),
                            ),
                            onPressed: () => Navigator.of(sheetContext).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Complete challenges daily to maintain your streak and earn bonus rewards.',
                        style: AppTypography.body.copyWith(
                          color: AppColors.subtitleColor(sheetContext),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: quests.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final quest = quests[index];
                          final target = quest.targetCount > 0
                              ? quest.targetCount
                              : 1;
                          final current = quest.currentCount.clamp(0, target);
                          final questProgress = quest.isClaimed
                              ? 1.0
                              : (current / target).clamp(0.0, 1.0);

                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.forest800
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(
                                AppRadius.card,
                              ),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.forest700
                                    : AppColors.creamBorder,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        quest.title,
                                        style: AppTypography.labelBold.copyWith(
                                          color: isDark
                                              ? Colors.white
                                              : AppColors.creamText,
                                          fontSize: 14,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.bolt,
                                            size: 14,
                                            color: AppColors.gold500,
                                          ),
                                          Text(
                                            '+${quest.xpReward} XP',
                                            style: AppTypography.xpValue.copyWith(
                                              fontSize: 12,
                                              color: AppColors.gold400,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          const Icon(
                                            Icons.diamond,
                                            size: 14,
                                            color: AppColors.gold500,
                                          ),
                                          Text(
                                            '+${quest.crystalReward}',
                                            style: AppTypography.xpValue.copyWith(
                                              fontSize: 12,
                                              color: AppColors.gold400,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${quest.description} (${quest.currentCount}/${quest.targetCount})',
                                  style: AppTypography.caption.copyWith(
                                    color: isDark
                                        ? Colors.white70
                                        : AppColors.creamText2,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: TweenAnimationBuilder<double>(
                                          tween: Tween<double>(
                                            begin: 0.0,
                                            end: questProgress,
                                          ),
                                          duration: const Duration(
                                            milliseconds: 600,
                                          ),
                                          curve: Curves.easeOutCubic,
                                          builder: (context, value, child) {
                                            return LinearProgressIndicator(
                                              value: value,
                                              backgroundColor: isDark
                                                  ? AppColors.forest700
                                                  : AppColors.creamBorder,
                                              color: quest.isClaimed
                                                  ? (isDark
                                                        ? Colors.grey
                                                        : AppColors.creamText3)
                                                  : (quest.isCompleted
                                                        ? AppColors
                                                              .semanticGreen
                                                        : AppColors.gold500),
                                              minHeight: 8,
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    SizedBox(
                                      width: 90,
                                      height: 34,
                                      child: BrandButton(
                                        text: quest.isClaimed
                                            ? 'Claimed ✓'
                                            : (quest.isCompleted
                                                  ? 'Claim'
                                                  : 'Go'),
                                        type: quest.isClaimed
                                            ? BrandButtonType.small
                                            : (quest.isCompleted
                                                  ? BrandButtonType.success
                                                  : BrandButtonType.gold),
                                        onPressed: quest.isClaimed
                                            ? null
                                            : () async {
                                                HapticFeedback.lightImpact();
                                                if (quest.isCompleted) {
                                                  final claimed = await ref
                                                      .read(
                                                        dailyQuestsProvider
                                                            .notifier,
                                                      )
                                                      .claimQuest(quest.id);
                                                  if (claimed &&
                                                      sheetContext.mounted) {
                                                    AudioHelper.playSfx(
                                                      AudioHelper.sfxSuccess,
                                                      enabled: ref.read(soundEffectsProvider),
                                                    );
                                                    ScaffoldMessenger.of(
                                                      sheetContext,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Successfully claimed +${quest.xpReward} XP and +${quest.crystalReward} Crystals!',
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                } else {
                                                  Navigator.of(sheetContext)
                                                      .pop();
                                                  context.push(quest.route);
                                                }
                                              },
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final quests = ref.watch(dailyQuestsProvider);
    final completedCount = quests
        .where((q) => q.isCompleted || q.isClaimed)
        .length;
    final progress = quests.isEmpty ? 0.0 : completedCount / quests.length;
    final isCustomActive = ref.watch(customThemeAccentProvider);

    return GestureDetector(
      onTap: () => _showQuestsModal(context),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isCustomActive
                ? [
                    const Color(0xFF7A1429),
                    const Color(0xFFA91D3A),
                    const Color(0xFF380912),
                  ]
                : [
                    const Color(0xFF2E5A36),
                    AppColors.forest500,
                    const Color(0xFF142917),
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: isCustomActive
                ? const Color(0xFF5C0E1E)
                : AppColors.forest700,
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: isCustomActive
                  ? const Color(0xFF1E0308)
                  : const Color(0xFF0A140B),
              offset: const Offset(0, 5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          children: [
            // Smooth Radial Progress Indicator (Circular Progress Gauge with animated fill)
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 50,
                  height: 50,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.0, end: progress),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) {
                      return CircularProgressIndicator(
                        value: value,
                        backgroundColor: isCustomActive
                            ? const Color(0xFF5C0E1E)
                            : AppColors.forest700,
                        color: AppColors.gold500,
                        strokeWidth: 5,
                        strokeCap: StrokeCap.round,
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppColors.gold500,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.task_alt,
                    color: AppColors.forest900,
                    size: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Daily Quests',
                        style: AppTypography.h3.copyWith(
                          color: Colors.white,
                          fontSize: 18,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (ref.watch(isOfflineProvider)) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.semanticWarning.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(AppRadius.chip),
                                border: Border.all(color: AppColors.semanticWarning),
                              ),
                              child: Text(
                                'Saved Offline',
                                style: AppTypography.labelBold.copyWith(
                                  color: AppColors.semanticWarning,
                                  fontSize: 9,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.gold500.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(AppRadius.chip),
                              border: Border.all(color: AppColors.gold500),
                            ),
                            child: Text(
                              'Daily Reset',
                              style: AppTypography.labelBold.copyWith(
                                color: AppColors.gold400,
                                fontSize: 9,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$completedCount of ${quests.length} Completed • Tap to View',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.creamBorder,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.0, end: progress),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return LinearProgressIndicator(
                          value: value,
                          backgroundColor: isCustomActive
                              ? const Color(0xFF5C0E1E)
                              : AppColors.forest700,
                          color: AppColors.gold500,
                          minHeight: 6,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: AppColors.gold500),
          ],
        ),
      ),
    );
  }
}
