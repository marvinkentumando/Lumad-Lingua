import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../utils/constants.dart';
import '../../utils/level_helper.dart';
import '../../utils/audio_helper.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/lumad_top_navbar.dart';
import '../../widgets/common/screen_header.dart';
import '../../widgets/gamification/xp_badge.dart';

class XpDashboardScreen extends ConsumerWidget {
  const XpDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;

    final xp = user?.totalXp ?? 0;
    final crystals = user?.crystals ?? 0;
    final inventory = user?.inventory ?? [];

    // Progressive level calculation using LevelHelper
    final levelProgress = LevelHelper.getLevelProgress(xp);
    final level = levelProgress['level'] ?? 1;
    final xpInCurrentLevel = levelProgress['currentLevelXp'] ?? 0;
    final xpNeededForNextLevel = levelProgress['xpNeededForNextLevel'] ?? 100;
    final progress = (xpInCurrentLevel / (xpNeededForNextLevel > 0 ? xpNeededForNextLevel : 1)).clamp(0.0, 1.0);

    // Student-centered rank titles
    String studentRank = 'Beginning Learner';
    if (level >= 15) {
      studentRank = 'Lumad Master Scholar';
    } else if (level >= 11) {
      studentRank = 'Mansaka Scholar';
    } else if (level >= 8) {
      studentRank = 'Fluent Achiever';
    } else if (level >= 5) {
      studentRank = 'Confident Communicator';
    } else if (level >= 3) {
      studentRank = 'Growing Speaker';
    }

    final milestones = [
      {'target': 3, 'title': 'Growing Speaker', 'icon': '🌱', 'crystals': 50, 'desc': 'Unlocks community badge and basic speaker privileges.'},
      {'target': 5, 'title': 'Lingua Duels Arena', 'icon': '⚔️', 'crystals': 100, 'desc': 'Unlocks PvP Trivia Battles and multiplayer practice.'},
      {'target': 8, 'title': 'Fluent Achiever', 'icon': '🌟', 'crystals': 250, 'desc': 'Unlocks golden profile emblem and advanced vocabulary.'},
      {'target': 11, 'title': 'Mansaka Scholar Regalia', 'icon': '👑', 'crystals': 500, 'desc': 'Unlocks ancestral scholar crown and exclusive lore.'},
      {'target': 15, 'title': 'Lumad Master', 'icon': '🔥', 'crystals': 1000, 'desc': 'Ultimate mastery of Lumad lingua and heritage.'},
    ];

    return Scaffold(
      appBar: const LumadTopNavbar(),
      body: LumadBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ScreenHeader(
                  title: 'XP & Level',
                ),
                const SizedBox(height: AppSpacing.xs),

                // XP & Level Hero Card
                BrandCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Level $level Learner',
                                  style: AppTypography.h2.copyWith(color: Colors.white, fontSize: 22),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  studentRank,
                                  style: AppTypography.labelBold.copyWith(color: AppColors.gold400, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.mediumImpact();
                              try {
                                AudioHelper.playAudio('https://cdn.pixabay.com/download/audio/2022/03/15/audio_c352a926dc.mp3');
                              } catch (_) {}
                            },
                            child: XPBadge(xp: xp),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Level Progress', style: AppTypography.body.copyWith(color: AppColors.creamBorder)),
                          Text('$xpInCurrentLevel / $xpNeededForNextLevel XP', style: AppTypography.xpValue.copyWith(color: AppColors.gold400)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0.0, end: progress),
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          builder: (context, animatedProgress, child) {
                            return LinearProgressIndicator(
                              value: animatedProgress,
                              backgroundColor: AppColors.forest700,
                              color: AppColors.gold500,
                              minHeight: 14,
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Earn ${xpNeededForNextLevel - xpInCurrentLevel} more XP to reach Level ${level + 1}!',
                        style: AppTypography.caption.copyWith(color: AppColors.gold300, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Crystal Currency & XP Boosters Side-by-Side Row
                Row(
                  children: [
                    Expanded(
                      child: BrandCard(
                        backgroundColor: AppColors.gold500,
                        border: Border.all(color: AppColors.gold700, width: 1.5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.diamond, color: AppColors.forest900, size: 26),
                                const SizedBox(width: 6),
                                Text('$crystals Crystals', style: AppTypography.h3.copyWith(color: AppColors.forest900, fontSize: 15)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text('Use in shop for items & boosts.', style: AppTypography.caption.copyWith(color: AppColors.forest800, fontSize: 11)),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: BrandButton(
                                text: 'Shop',
                                type: BrandButtonType.primary,
                                onPressed: () => context.push('/shop'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: BrandCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.bolt, color: AppColors.gold500, size: 26),
                                const SizedBox(width: 6),
                                Text('2x XP Boost', style: AppTypography.h3.copyWith(color: Colors.white, fontSize: 15)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text('Double XP during practice.', style: AppTypography.caption.copyWith(color: AppColors.creamBorder, fontSize: 11)),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: BrandButton(
                                text: 'Boost',
                                type: BrandButtonType.gold,
                                onPressed: () => context.push('/shop'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // Level Milestone Skill Tree Roadmap
                BrandCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Level Milestone Tree', style: AppTypography.h3.copyWith(color: Colors.white)),
                      const SizedBox(height: 4),
                      Text('Progress through levels to unlock rewards & features.', style: AppTypography.caption.copyWith(color: AppColors.creamBorder)),
                      const SizedBox(height: AppSpacing.md),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: milestones.length,
                        itemBuilder: (context, index) {
                          final m = milestones[index];
                          final targetLevel = m['target'] as int;
                          final title = m['title'] as String;
                          final icon = m['icon'] as String;
                          final crystals = m['crystals'] as int;
                          final desc = m['desc'] as String;

                          final isUnlocked = level >= targetLevel;
                          final isClaimed = inventory.contains('level_milestone_claimed_$targetLevel');
                          final isLast = index == milestones.length - 1;

                          return IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Connected Visual Node Path Line
                                SizedBox(
                                  width: 44,
                                  child: Stack(
                                    alignment: Alignment.topCenter,
                                    children: [
                                      if (!isLast)
                                        Positioned(
                                          top: 22,
                                          bottom: 0,
                                          child: Container(
                                            width: 3,
                                            decoration: BoxDecoration(
                                              color: isUnlocked ? AppColors.gold500 : AppColors.forest700,
                                            ),
                                          ),
                                        ),
                                      GestureDetector(
                                        onTap: () {
                                          HapticFeedback.lightImpact();
                                          _showMilestoneDetails(context, targetLevel, title, crystals, desc, isUnlocked);
                                        },
                                        child: Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: isUnlocked ? AppColors.gold500 : AppColors.forest800,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isClaimed ? AppColors.semanticGreen : (isUnlocked ? AppColors.gold700 : AppColors.forest500),
                                              width: 2,
                                            ),
                                            boxShadow: [
                                              if (isUnlocked)
                                                BoxShadow(
                                                  color: AppColors.gold500.withValues(alpha: 0.4),
                                                  blurRadius: 8,
                                                  spreadRadius: 1,
                                                ),
                                            ],
                                          ),
                                          child: Center(
                                            child: Text(
                                              isUnlocked ? icon : '🔒',
                                              style: TextStyle(fontSize: isUnlocked ? 20 : 16),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                                    child: GestureDetector(
                                      onTap: () {
                                        HapticFeedback.lightImpact();
                                        _showMilestoneDetails(context, targetLevel, title, crystals, desc, isUnlocked);
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: isUnlocked ? AppColors.forest700.withValues(alpha: 0.6) : AppColors.forest900.withValues(alpha: 0.4),
                                          borderRadius: BorderRadius.circular(AppRadius.card),
                                          border: Border.all(
                                            color: isUnlocked ? AppColors.gold500.withValues(alpha: 0.5) : AppColors.forest700,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  'Level $targetLevel: $title',
                                                  style: AppTypography.labelBold.copyWith(
                                                    color: isUnlocked ? Colors.white : AppColors.creamText3,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.gold500.withValues(alpha: 0.2),
                                                    borderRadius: BorderRadius.circular(10),
                                                  ),
                                                  child: Text(
                                                    '+$crystals 💎',
                                                    style: AppTypography.caption.copyWith(color: AppColors.gold400, fontWeight: FontWeight.bold),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              desc,
                                              style: AppTypography.caption.copyWith(color: AppColors.creamBorder, fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMilestoneDetails(BuildContext context, int level, String title, int crystals, String desc, bool isUnlocked) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.forest800,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
        title: Text('Level $level Milestone', style: AppTypography.h3.copyWith(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTypography.labelBold.copyWith(color: AppColors.gold400, fontSize: 16)),
            const SizedBox(height: 8),
            Text(desc, style: AppTypography.body.copyWith(color: AppColors.creamBorder)),
            const SizedBox(height: 12),
            Text('Reward: +$crystals Crystals 💎', style: AppTypography.labelBold.copyWith(color: AppColors.gold500)),
            const SizedBox(height: 8),
            Text(
              isUnlocked ? 'Status: Unlocked! ✨' : 'Status: Locked. Reach Level $level to unlock.',
              style: AppTypography.caption.copyWith(
                color: isUnlocked ? AppColors.semanticGreen : AppColors.creamText3,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close', style: TextStyle(color: AppColors.gold400)),
          ),
        ],
      ),
    );
  }
}
