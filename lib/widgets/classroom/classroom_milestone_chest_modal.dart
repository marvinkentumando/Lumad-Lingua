import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../utils/constants.dart';
import '../../utils/app_localizations.dart';
import '../../providers/localization_provider.dart';
import '../../providers/classroom_provider.dart';
import '../common/brand_button.dart';

class ClassroomMilestoneChestModal extends ConsumerStatefulWidget {
  final String classId;
  final int totalXp;
  final int targetXp;
  final double progress;

  const ClassroomMilestoneChestModal({
    super.key,
    required this.classId,
    required this.totalXp,
    required this.targetXp,
    required this.progress,
  });

  @override
  ConsumerState<ClassroomMilestoneChestModal> createState() =>
      _ClassroomMilestoneChestModalState();
}

class _ClassroomMilestoneChestModalState
    extends ConsumerState<ClassroomMilestoneChestModal> {
  bool _isLoading = false;

  Future<void> _handleClaim(BuildContext dialogContext) async {
    final messenger = ScaffoldMessenger.of(dialogContext);
    setState(() => _isLoading = true);
    try {
      await ref
          .read(classroomServiceProvider)
          .claimClassMilestoneReward(widget.classId);
      if (!dialogContext.mounted) return;
      Navigator.of(dialogContext).pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            '🎉 Claimed 100 Bonus XP & Class Milestone Badge!',
          ),
          backgroundColor: AppColors.semanticGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      messenger.showSnackBar(
        SnackBar(content: Text('Error claiming reward: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);
    final isUnlocked = widget.progress >= 1.0;

    return AlertDialog(
      backgroundColor: AppColors.forest800,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.modal),
      ),
      title: Row(
        children: [
          Icon(
            isUnlocked ? Icons.stars_rounded : Icons.card_giftcard_rounded,
            color: AppColors.gold400,
            size: 32,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isUnlocked
                  ? RegionalStrings.get(langCode, 'classGoalAchieved')
                  : RegionalStrings.get(langCode, 'classMilestoneChest'),
              style: AppTypography.h3.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.gold500.withValues(alpha: 0.2),
                  border: Border.all(color: AppColors.gold500, width: 2),
                ),
                child: Text(
                  isUnlocked ? '👑' : '🎁',
                  style: const TextStyle(fontSize: 48),
                ),
              )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scale(
                begin: const Offset(0.9, 0.9),
                end: const Offset(1.1, 1.1),
                duration: 800.ms,
              ),
          const SizedBox(height: 16),
          Text(
            isUnlocked
                ? RegionalStrings.get(langCode, 'congratulationsClassXp')
                : 'Current Class XP: ${widget.totalXp} / ${widget.targetXp} XP.\nKeep completing daily lessons to reach 100%!',
            style: AppTypography.body.copyWith(color: AppColors.creamText),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        BrandButton(
          text: isUnlocked
              ? RegionalStrings.get(langCode, 'claimVictoryGlory')
              : RegionalStrings.get(langCode, 'close'),
          type: BrandButtonType.gold,
          isLoading: _isLoading,
          onPressed: () {
            if (isUnlocked) {
              _handleClaim(context);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
      ],
    );
  }
}
