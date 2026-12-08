import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../utils/constants.dart';
import '../../utils/level_helper.dart';
import '../../utils/audio_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/gamification/xp_badge.dart';

class XpDashboardScreen extends ConsumerWidget {
  final ScrollController? scrollController;

  const XpDashboardScreen({super.key, this.scrollController});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: AppColors.cardColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.modal),
        ),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) => ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.modal),
          ),
          child: XpDashboardScreen(scrollController: scrollController),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;

    final xp = user?.totalXp ?? 0;
    final inventory = user?.inventory ?? [];

    final hasThemePass =
        user != null && user.inventory.contains('custom_theme_pass');
    final isCustomActive = hasThemePass && ref.watch(customThemeAccentProvider);

    final cardGradient = LinearGradient(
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
    );
    final cardBorder = Border.all(
      color: isCustomActive ? const Color(0xFF5C0E1E) : AppColors.forest700,
      width: 1.0,
    );
    final cardShadow = BoxShadow(
      color: isCustomActive ? const Color(0xFF1E0308) : const Color(0xFF0A140B),
      offset: const Offset(0, 5),
      blurRadius: 0,
    );

    // Progressive level calculation using LevelHelper
    final levelProgress = LevelHelper.getLevelProgress(xp);
    final level = levelProgress['level'] ?? 1;
    final xpInCurrentLevel = levelProgress['currentLevelXp'] ?? 0;
    final xpNeededForNextLevel = levelProgress['xpNeededForNextLevel'] ?? 100;
    final progress =
        (xpInCurrentLevel /
                (xpNeededForNextLevel > 0 ? xpNeededForNextLevel : 1))
            .clamp(0.0, 1.0);

    // Student-centered rank titles
    String studentRank = 'Beginning Learner';
    if (level >= 26) {
      studentRank = 'Lumad Elder';
    } else if (level >= 21) {
      studentRank = 'Agong Guardian';
    } else if (level >= 16) {
      studentRank = 'Bangkaw Warrior';
    } else if (level >= 12) {
      studentRank = 'Lumad Master Scholar';
    } else if (level >= 9) {
      studentRank = 'Mansaka Scholar';
    } else if (level >= 6) {
      studentRank = 'Fluent Achiever';
    } else if (level >= 4) {
      studentRank = 'Confident Communicator';
    } else if (level >= 2) {
      studentRank = 'Growing Speaker';
    }

    final milestones = [
      {
        'target': 3,
        'title': 'Growing Speaker',
        'icon': '🌱',
        'crystals': 50,
        'desc': 'Unlocks community badge and basic speaker privileges.',
      },
      {
        'target': 5,
        'title': 'Lingua Duels Arena',
        'icon': '⚔️',
        'crystals': 100,
        'desc': 'Unlocks PvP Trivia Battles and multiplayer practice.',
      },
      {
        'target': 10,
        'title': 'Mansaka Scholar',
        'icon': '🌟',
        'crystals': 250,
        'desc': 'Unlocks golden profile emblem and advanced vocabulary.',
      },
      {
        'target': 20,
        'title': 'Bangkaw Warrior',
        'icon': '🛡️',
        'crystals': 500,
        'desc': 'Unlocks sacred warrior shield avatar frame & battle insignia.',
      },
      {
        'target': 30,
        'title': 'Agong Guardian',
        'icon': '🛎️',
        'crystals': 1000,
        'desc': 'Unlocks ancestral bronze ceremonial gong sound effects & frame.',
      },
      {
        'target': 40,
        'title': 'Lumad Master',
        'icon': '🔥',
        'crystals': 1500,
        'desc': 'Ultimate mastery of Lumad lingua and heritage.',
      },
      {
        'target': 50,
        'title': 'Lumad Elder',
        'icon': '☀️',
        'crystals': 3000,
        'desc': 'Ultimate grand elder title representing supreme preservation of Mansaka culture.',
      },
    ];

    return Scaffold(
      body: LumadBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.subtitleColor(context).withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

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
                                  style: AppTypography.h2.copyWith(
                                    color: Colors.white,
                                    fontSize: 22,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  studentRank,
                                  style: AppTypography.labelBold.copyWith(
                                    color: AppColors.gold400,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.mediumImpact();
                              try {
                                AudioHelper.playAudio(
                                  'https://cdn.pixabay.com/download/audio/2022/03/15/audio_c352a926dc.mp3',
                                );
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
                          Text(
                            'Level Progress',
                            style: AppTypography.body.copyWith(
                              color: AppColors.creamBorder,
                            ),
                          ),
                          Text(
                            '$xpInCurrentLevel / $xpNeededForNextLevel XP',
                            style: AppTypography.xpValue.copyWith(
                              color: AppColors.gold400,
                            ),
                          ),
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
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Level Milestone Skill Tree Roadmap (No background BrandCard)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Level Milestone Tree',
                      style: AppTypography.h3.copyWith(
                        color: AppColors.textColor(context),
                      ),
                    ),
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
                        final isClaimed = inventory.contains(
                          'level_milestone_claimed_$targetLevel',
                        );
                        final isLast = index == milestones.length - 1;

                        return IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Left Column: Connected Visual Node Path Line
                                  SizedBox(
                                    width: 50,
                                    child: Stack(
                                      alignment: Alignment.topCenter,
                                      children: [
                                        if (!isLast)
                                          Positioned(
                                            top: 24,
                                            bottom: 0,
                                            child: Container(
                                              width: 3,
                                              decoration: BoxDecoration(
                                                color: isUnlocked
                                                    ? null
                                                    : AppColors.forest700,
                                                gradient: isUnlocked
                                                    ? AppColors.greenGradient
                                                    : null,
                                              ),
                                            ),
                                          ),
                                        GestureDetector(
                                              onTap: () {
                                                HapticFeedback.lightImpact();
                                                _showMilestoneDetails(
                                                  context,
                                                  ref,
                                                  targetLevel,
                                                  title,
                                                  crystals,
                                                  desc,
                                                  icon,
                                                  isUnlocked,
                                                  inventory,
                                                );
                                              },
                                              child: Container(
                                                width: 48,
                                                height: 48,
                                                decoration: BoxDecoration(
                                                  gradient: isUnlocked
                                                      ? AppColors.greenGradient
                                                      : null,
                                                  color: isUnlocked
                                                      ? null
                                                      : const Color(
                                                          0xFF263238,
                                                        ),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: isClaimed
                                                        ? AppColors
                                                              .semanticGreen
                                                        : (isUnlocked
                                                              ? AppColors
                                                                    .forest200
                                                              : const Color(
                                                                  0xFF37474F,
                                                                )),
                                                    width: 2.5,
                                                  ),
                                                  boxShadow: [
                                                    if (isUnlocked)
                                                      BoxShadow(
                                                        color: AppColors
                                                            .forest200
                                                            .withValues(
                                                              alpha: 0.4,
                                                            ),
                                                        blurRadius: 8,
                                                        spreadRadius: 1,
                                                      ),
                                                  ],
                                                ),
                                                child: Center(
                                                  child: Text(
                                                    icon,
                                                    style: TextStyle(
                                                      fontSize: isUnlocked
                                                          ? 24
                                                          : 20,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            )
                                            .animate(
                                              target: isUnlocked ? 1 : 0,
                                            )
                                            .shimmer(
                                              duration: 1800.ms,
                                              color: Colors.white70,
                                            ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: AppSpacing.md,
                                      ),
                                      child: GestureDetector(
                                        onTap: () {
                                          HapticFeedback.lightImpact();
                                          _showMilestoneDetails(
                                            context,
                                            ref,
                                            targetLevel,
                                            title,
                                            crystals,
                                            desc,
                                            icon,
                                            isUnlocked,
                                            inventory,
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: cardGradient,
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.card,
                                            ),
                                            border: cardBorder,
                                            boxShadow: [cardShadow],
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'Level $targetLevel: $title',
                                                      style: AppTypography.labelBold.copyWith(
                                                        color: Colors.white,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      isClaimed
                                                          ? 'Claimed Reward'
                                                          : '+$crystals Crystals Bonus 💎',
                                                      style: AppTypography.caption.copyWith(
                                                        color: isClaimed
                                                            ? AppColors.semanticGreen
                                                            : AppColors.gold400,
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      (isClaimed
                                                              ? AppColors.semanticGreen
                                                              : (isUnlocked
                                                                    ? AppColors.gold500
                                                                    : AppColors.forest700))
                                                          .withValues(alpha: 0.3),
                                                  borderRadius: BorderRadius.circular(
                                                    AppRadius.chip,
                                                  ),
                                                  border: Border.all(
                                                    color: isClaimed
                                                        ? AppColors.semanticGreen
                                                        : (isUnlocked
                                                              ? AppColors.gold500
                                                              : AppColors.forest500),
                                                    width: 1,
                                                  ),
                                                ),
                                                child: Text(
                                                  isClaimed
                                                      ? 'CLAIMED'
                                                      : (isUnlocked
                                                            ? 'CLAIM 💎'
                                                            : 'Level $targetLevel'),
                                                  style: AppTypography.labelBold.copyWith(
                                                    color: isClaimed
                                                        ? AppColors.semanticGreen
                                                        : (isUnlocked
                                                              ? AppColors.gold400
                                                              : AppColors.creamText3),
                                                    fontSize: 9,
                                                  ),
                                                ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMilestoneDetails(
    BuildContext context,
    WidgetRef ref,
    int level,
    String title,
    int crystals,
    String desc,
    String icon,
    bool isUnlocked,
    List<String> inventory,
  ) {
    final isClaimed = inventory.contains('level_milestone_claimed_$level');
    final user = ref.read(authStateProvider).value;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.forest800,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        title: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Level $level Milestone',
                style: AppTypography.h3.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTypography.labelBold.copyWith(
                color: AppColors.gold400,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              desc,
              style: AppTypography.body.copyWith(color: AppColors.creamBorder),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isClaimed
                    ? AppColors.semanticGreen.withValues(alpha: 0.2)
                    : AppColors.gold500.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppRadius.chip),
                border: Border.all(
                  color: isClaimed
                      ? AppColors.semanticGreen
                      : AppColors.gold500,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isClaimed ? Icons.check_circle : Icons.card_giftcard,
                    color: isClaimed
                        ? AppColors.semanticGreen
                        : AppColors.gold400,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isClaimed
                        ? 'Reward Claimed'
                        : 'Reward: +$crystals Crystals 💎',
                    style: AppTypography.labelBold.copyWith(
                      color: isClaimed
                          ? AppColors.semanticGreen
                          : AppColors.gold400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Close',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          if (isUnlocked && !isClaimed)
            BrandButton(
              text: 'Claim +$crystals Crystals 💎',
              type: BrandButtonType.gold,
              onPressed: () async {
                Navigator.of(ctx).pop();
                if (user != null) {
                  final updatedInventory = List<String>.from(user.inventory)
                    ..add('level_milestone_claimed_$level');
                  final updatedUser = user.copyWith(
                    crystals: user.crystals + crystals,
                    inventory: updatedInventory,
                  );
                  await ref
                      .read(authStateProvider.notifier)
                      .updateUser(updatedUser);
                  AudioHelper.playSfx(
                    AudioHelper.sfxSuccess,
                    enabled: ref.read(soundEffectsProvider),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '🎉 Claimed +$crystals Crystals for Level $level!',
                        ),
                        backgroundColor: AppColors.semanticGreen,
                      ),
                    );
                  }
                }
              },
            ),
        ],
      ),
    );
  }
}
