import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/constants.dart';
import 'brand_button.dart';

class HeartRefillModalDialog extends StatefulWidget {
  final int currentHearts;
  final VoidCallback onRefillPractice;

  const HeartRefillModalDialog({
    super.key,
    required this.currentHearts,
    required this.onRefillPractice,
  });

  @override
  State<HeartRefillModalDialog> createState() => _HeartRefillModalDialogState();
}

class _HeartRefillModalDialogState extends State<HeartRefillModalDialog> {
  late Timer _ticker;
  int _remainingSeconds = 1800;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _calculateRemaining();
        });
      }
    });
  }

  void _calculateRemaining() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastTimestamp =
          prefs.getInt('lumad_last_heart_timestamp') ??
          DateTime.now().millisecondsSinceEpoch;
      final now = DateTime.now().millisecondsSinceEpoch;
      final elapsedSeconds = (now - lastTimestamp) ~/ 1000;
      final rem = 1800 - (elapsedSeconds % 1800);
      if (mounted) {
        setState(() {
          _remainingSeconds = rem.clamp(0, 1800);
        });
      }
    } catch (_) {
      _remainingSeconds = 1800;
    }
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  String _formatMMSS(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s mins';
  }

  @override
  Widget build(BuildContext context) {
    final isFull = widget.currentHearts >= 5;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
          Row(
            children: [
              const Icon(Icons.favorite, color: AppColors.semanticRed, size: 28),
              const SizedBox(width: 8),
              Text(
                'Heart Regeneration',
                style: AppTypography.h3.copyWith(
                  color: AppColors.headerColor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'You have ${widget.currentHearts} / 5 hearts remaining.',
            style: AppTypography.bodyLarge.copyWith(
              color: AppColors.textColor(context),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: isDark ? AppColors.forest900 : AppColors.creamTint,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: isDark ? AppColors.forest700 : AppColors.creamBorder,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  color: AppColors.gold500,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Next Heart Refill in',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.subtitleColor(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isFull
                            ? 'Full Hearts 💖'
                            : _formatMMSS(_remainingSeconds),
                        style: AppTypography.labelBold.copyWith(
                          color: AppColors.gold500,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Close',
                    style: AppTypography.bodyLarge.copyWith(
                      color: AppColors.subtitleColor(context),
                    ),
                  ),
                ),
              ),
              if (!isFull) ...[
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 2,
                  child: BrandButton(
                    text: 'Practice to Earn Heart',
                    type: BrandButtonType.primary,
                    onPressed: widget.onRefillPractice,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}
