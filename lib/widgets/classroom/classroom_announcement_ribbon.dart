import 'package:flutter/material.dart';
import '../../utils/constants.dart';

class ClassroomAnnouncementRibbon extends StatelessWidget {
  final String announcement;

  const ClassroomAnnouncementRibbon({
    super.key,
    required this.announcement,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.forest800 : AppColors.creamSurface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border(
          left: const BorderSide(
            color: AppColors.gold500,
            width: 5.0,
          ),
          top: BorderSide(
            color: isDark ? AppColors.forest700 : AppColors.creamBorder,
            width: 1,
          ),
          right: BorderSide(
            color: isDark ? AppColors.forest700 : AppColors.creamBorder,
            width: 1,
          ),
          bottom: BorderSide(
            color: isDark ? AppColors.forest700 : AppColors.creamBorder,
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black26 : Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.campaign_rounded,
            color: AppColors.gold500,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              announcement,
              style: AppTypography.body.copyWith(
                color: isDark ? Colors.white : AppColors.creamText,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
