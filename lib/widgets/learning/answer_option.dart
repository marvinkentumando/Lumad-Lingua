import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../utils/constants.dart';

class AnswerOptionCard extends StatefulWidget {
  final String text;
  final bool isSelected;
  final bool? isCorrect;
  final VoidCallback onTap;

  const AnswerOptionCard({
    super.key,
    required this.text,
    required this.isSelected,
    this.isCorrect,
    required this.onTap,
  });

  @override
  State<AnswerOptionCard> createState() => _AnswerOptionCardState();
}

class _AnswerOptionCardState extends State<AnswerOptionCard> {
  @override
  void didUpdateWidget(covariant AnswerOptionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isSelected && widget.isSelected) {
      if (widget.isCorrect == true) {
        HapticFeedback.mediumImpact();
      } else if (widget.isCorrect == false) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Color borderColor = AppColors.creamBorder;
    Color bgColor = AppColors.creamSurface;

    if (widget.isSelected) {
      if (widget.isCorrect == null) {
        borderColor = AppColors.forest500;
        bgColor = AppColors.forest50;
      } else if (widget.isCorrect == true) {
        borderColor = AppColors.semanticGreen;
        bgColor = AppColors.forest50;
      } else {
        borderColor = AppColors.semanticRed;
        bgColor = AppColors.gold100;
      }
    }

    Widget cardWidget = AnimatedScale(
      scale: widget.isSelected
          ? (widget.isCorrect == true
                ? 1.03
                : (widget.isCorrect == false ? 0.98 : 1.02))
          : 1.0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.elasticOut,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Material(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppRadius.button),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(AppRadius.button),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                border: Border.all(
                  color: borderColor,
                  width: widget.isSelected ? 2.5 : 2,
                ),
                borderRadius: BorderRadius.circular(AppRadius.button),
                boxShadow: [
                  BoxShadow(
                    color: borderColor.withValues(
                      alpha: widget.isSelected ? 0.6 : 0.2,
                    ),
                    offset: Offset(0, widget.isSelected ? 4 : 2),
                    blurRadius: widget.isSelected ? 10 : 2,
                    spreadRadius: widget.isSelected ? 1 : 0,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.text,
                      style: AppTypography.bodyLarge.copyWith(
                        fontWeight: widget.isSelected
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: AppColors.creamText,
                      ),
                    ),
                  ),
                  if (widget.isSelected && widget.isCorrect != null)
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) {
                        return Transform.scale(
                          scale: scale,
                          child: Icon(
                            widget.isCorrect!
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: widget.isCorrect!
                                ? AppColors.semanticGreen
                                : AppColors.semanticRed,
                            size: 26,
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // Apply enhanced shake/rumble for incorrect answer or scale pop & shimmer for correct answer
    if (widget.isSelected && widget.isCorrect == false) {
      return cardWidget
          .animate()
          .shake(duration: 450.ms, hz: 5, curve: Curves.easeInOut)
          .tint(
            color: AppColors.semanticRed.withValues(alpha: 0.15),
            duration: 250.ms,
          );
    } else if (widget.isSelected && widget.isCorrect == true) {
      return cardWidget
          .animate()
          .scale(
            duration: 300.ms,
            curve: Curves.easeOutBack,
            begin: const Offset(0.96, 0.96),
            end: const Offset(1.0, 1.0),
          )
          .shimmer(
            duration: 700.ms,
            color: AppColors.semanticGreen.withValues(alpha: 0.45),
          );
    }

    return cardWidget;
  }
}
