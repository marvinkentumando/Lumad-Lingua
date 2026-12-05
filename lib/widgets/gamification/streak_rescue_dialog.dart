import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../utils/constants.dart';
import '../../utils/audio_helper.dart';
import '../common/brand_button.dart';

void showStreakRescueDialog(BuildContext context, {required int rescuedDays}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) =>
        _StreakRescueDialogContent(rescuedDays: rescuedDays),
  );
}

class _StreakRescueDialogContent extends StatefulWidget {
  final int rescuedDays;

  const _StreakRescueDialogContent({required this.rescuedDays});

  @override
  State<_StreakRescueDialogContent> createState() =>
      _StreakRescueDialogContentState();
}

class _StreakRescueDialogContentState extends State<_StreakRescueDialogContent>
    with SingleTickerProviderStateMixin {
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    )..play();
    AudioHelper.playSfx(AudioHelper.sfxSuccess);
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
              Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.gold500.withValues(alpha: 0.22),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.gold500, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gold700.withValues(alpha: 0.8),
                          blurRadius: 20,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.local_fire_department,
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
                  ),
              const SizedBox(height: 18),
              Text(
                    'STREAK SAVED!',
                    style: AppTypography.h1ExtraBold.copyWith(
                      color: AppColors.gold400,
                      fontSize: 26,
                      letterSpacing: 1.2,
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
                'Welcome back! You missed ${widget.rescuedDays} ${widget.rescuedDays == 1 ? 'day' : 'days'}, but your Streak Freeze automatically protected your streak!',
                style: AppTypography.body.copyWith(
                  color: AppColors.subtitleColor(context),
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
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.ac_unit,
                      color: AppColors.gold500,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${widget.rescuedDays} Freeze(s) Used',
                      style: AppTypography.labelBold.copyWith(
                        color: AppColors.gold400,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            BrandButton(
              text: 'Keep Learning!',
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
          ],
        ),
      ],
    );
  }
}
