import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../common/brand_button.dart';

void showStreakMilestoneDialog(
  BuildContext context,
  WidgetRef ref,
  int streakDays,
) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) =>
        _StreakMilestoneDialogContent(ref: ref, streakDays: streakDays),
  );
}

class _StreakMilestoneDialogContent extends ConsumerStatefulWidget {
  final WidgetRef ref;
  final int streakDays;

  const _StreakMilestoneDialogContent({
    required this.ref,
    required this.streakDays,
  });

  @override
  ConsumerState<_StreakMilestoneDialogContent> createState() =>
      _StreakMilestoneDialogContentState();
}

class _StreakMilestoneDialogContentState
    extends ConsumerState<_StreakMilestoneDialogContent>
    with SingleTickerProviderStateMixin {
  late ConfettiController _confettiController;
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 4),
    )..play();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final streakDays = widget.streakDays;
    final is100Day = streakDays >= 100;
    final is30Day = streakDays >= 30;

    final title = is100Day
        ? '100-DAY ANCESTRAL LEGEND'
        : (is30Day
              ? '30-DAY ANCESTRAL TORCH'
              : '$streakDays-DAY STREAK MILESTONE');

    final crystalsReward = is100Day ? 1000 : (is30Day ? 300 : 200);
    final freezeReward = is100Day ? 5 : (is30Day ? 2 : 1);

    final badgeTitle = is100Day
        ? 'Ancestral Legend Crown'
        : (is30Day ? 'Ancestral Torch Elite Badge' : 'Blaze Guardian Badge');

    final emoji = is100Day ? '👑' : (is30Day ? '🌋' : '🔥');
    final claimKey = 'streak_${streakDays}_chest_claimed';

    return Stack(
      alignment: Alignment.center,
      children: [
        AlertDialog(
          backgroundColor: AppColors.cardColor(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.modal),
          ),
          title: Column(
            children: [
              // Rotating Tribal Aura Rings behind Milestone Emoji
              Stack(
                alignment: Alignment.center,
                children: [
                  RotationTransition(
                    turns: _rotationController,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.gold500.withValues(alpha: 0.6),
                          width: 2.5,
                          style: BorderStyle.solid,
                        ),
                        gradient: SweepGradient(
                          colors: [
                            AppColors.gold500.withValues(alpha: 0.0),
                            AppColors.gold500.withValues(alpha: 0.8),
                            AppColors.gold500.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.gold500.withValues(alpha: 0.25),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.gold500,
                            width: 2.5,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.gold700,
                              blurRadius: 16,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 54),
                        ),
                      )
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .scale(
                        begin: const Offset(0.95, 0.95),
                        end: const Offset(1.1, 1.1),
                        duration: 800.ms,
                      ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: AppTypography.h1ExtraBold.copyWith(
                  color: AppColors.gold400,
                  fontSize: 20,
                  letterSpacing: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Amazing dedication! You have maintained a $streakDays-day streak preserving Mansaka culture and ancestral wisdom.',
                style: AppTypography.body.copyWith(
                  color: AppColors.subtitleColor(context),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.forest800,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.gold500, width: 1.5),
                ),
                child: Column(
                  children: [
                    _buildRewardItem(
                      Icons.diamond,
                      '+$crystalsReward Crystals 💎',
                      AppColors.gold400,
                    ),
                    const Divider(color: AppColors.forest700),
                    _buildRewardItem(
                      Icons.ac_unit,
                      '+$freezeReward Free Streak Freezes 🧊',
                      AppColors.gold400,
                    ),
                    const Divider(color: AppColors.forest700),
                    _buildRewardItem(
                      Icons.military_tech,
                      badgeTitle,
                      AppColors.gold400,
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            BrandButton(
              text: 'Claim Milestone Rewards 🎁',
              type: BrandButtonType.gold,
              onPressed: () async {
                _confettiController.dispose();
                Navigator.of(context).pop();

                final authNotifier = widget.ref.read(
                  authStateProvider.notifier,
                );
                final user = widget.ref.read(authStateProvider).value;
                if (user != null) {
                  final newInventory = List<String>.from(user.inventory);
                  if (!newInventory.contains(claimKey)) {
                    newInventory.add(claimKey);
                  }

                  final updated = user.copyWith(
                    crystals: user.crystals + crystalsReward,
                    streakFreezes: user.streakFreezes + freezeReward,
                    inventory: newInventory,
                  );

                  await authNotifier.updateUser(updated);

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Milestone Claimed! +$crystalsReward Crystals & +$freezeReward Freezes added!',
                        ),
                      ),
                    );
                  }
                }
              },
            ),
          ],
        ),
        ConfettiWidget(
          confettiController: _confettiController,
          blastDirectionality: BlastDirectionality.explosive,
          shouldLoop: false,
          colors: const [
            AppColors.gold500,
            AppColors.forestGreen,
            Colors.amber,
            Colors.orange,
            Colors.greenAccent,
          ],
        ),
      ],
    );
  }
}

Widget _buildRewardItem(IconData icon, String text, Color color) {
  return Row(
    children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: AppTypography.labelBold.copyWith(
            color: Colors.white,
            fontSize: 13,
          ),
        ),
      ),
    ],
  );
}
