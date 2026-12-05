import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../utils/constants.dart';
import '../../utils/level_helper.dart';
import '../../utils/audio_helper.dart';
import '../common/brand_button.dart';

void showLevelUpDialog(BuildContext context, {required int newLevel}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => _LevelUpDialogContent(newLevel: newLevel),
  );
}

class _LevelUpDialogContent extends StatefulWidget {
  final int newLevel;

  const _LevelUpDialogContent({required this.newLevel});

  @override
  State<_LevelUpDialogContent> createState() => _LevelUpDialogContentState();
}

class _LevelUpDialogContentState extends State<_LevelUpDialogContent>
    with SingleTickerProviderStateMixin {
  late ConfettiController _confettiController;
  late AnimationController _starburstController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    )..play();
    _starburstController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    AudioHelper.playSfx(AudioHelper.sfxSuccess);
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _starburstController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final newLevel = widget.newLevel;
    final levelTitle = LevelHelper.getLevelTitle(newLevel);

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
              // Rotating Starburst Aura & Badge Elastic Scale-up
              Stack(
                alignment: Alignment.center,
                children: [
                  RotationTransition(
                    turns: _starburstController,
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          colors: [
                            AppColors.gold500.withValues(alpha: 0.0),
                            AppColors.gold500.withValues(alpha: 0.8),
                            AppColors.gold500.withValues(alpha: 0.0),
                            AppColors.gold500.withValues(alpha: 0.8),
                            AppColors.gold500.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: AppColors.gold500.withValues(alpha: 0.22),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.gold500,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold700.withValues(alpha: 0.8),
                              blurRadius: 20,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.emoji_events,
                          size: 60,
                          color: AppColors.gold500,
                        ),
                      )
                      .animate()
                      .scale(duration: 650.ms, curve: Curves.elasticOut)
                      .then()
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .scale(
                        begin: const Offset(1.0, 1.0),
                        end: const Offset(1.08, 1.08),
                        duration: 800.ms,
                      )
                      .shimmer(duration: 1500.ms, color: AppColors.gold300),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                    'LEVEL UP!',
                    style: AppTypography.h1ExtraBold.copyWith(
                      color: AppColors.gold400,
                      fontSize: 28,
                      letterSpacing: 1.3,
                    ),
                    textAlign: TextAlign.center,
                  )
                  .animate()
                  .fadeIn(duration: 300.ms, delay: 200.ms)
                  .slideY(begin: 0.2, end: 0.0),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'You are now a',
                style: AppTypography.body.copyWith(
                  color: AppColors.subtitleColor(context),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Level $newLevel: $levelTitle',
                style: AppTypography.h2.copyWith(
                  color: AppColors.textColor(context),
                  fontSize: 20,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.gold500.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.gold500),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold500.withValues(alpha: 0.25),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.diamond,
                      color: AppColors.gold500,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '+50 Bonus Crystals Awarded!',
                      style: AppTypography.labelBold.copyWith(
                        color: AppColors.gold400,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ).animate().scale(
                duration: 400.ms,
                delay: 350.ms,
                curve: Curves.easeOutBack,
              ),
            ],
          ),
          actions: [
            BrandButton(
              text: 'Claim & Continue',
              type: BrandButtonType.gold,
              onPressed: () {
                _confettiController.dispose();
                Navigator.of(context).pop();
              },
            ),
          ],
        ).animate().scale(duration: 350.ms, curve: Curves.easeOutBack),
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
