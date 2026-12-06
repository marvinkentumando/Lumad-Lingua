import 'package:flutter/material.dart';

import '../../utils/constants.dart';
import '../gamification/xp_badge.dart';
import '../gamification/streak_indicator.dart';

class ClassroomRosterList extends StatelessWidget {
  final List<Map<String, dynamic>> restStudents;
  final void Function(Map<String, dynamic> student, int rank) onSelectStudent;

  const ClassroomRosterList({
    super.key,
    required this.restStudents,
    required this.onSelectStudent,
  });

  @override
  Widget build(BuildContext context) {
    if (restStudents.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.forest800.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: restStudents.length,
        separatorBuilder: (_, index) => Divider(
          height: 1,
          thickness: 1,
          color: AppColors.forest700.withValues(alpha: 0.4),
          indent: 16,
          endIndent: 16,
        ),
        itemBuilder: (context, index) {
          final student = restStudents[index];
          final name = (student['name'] as String?)?.isNotEmpty == true
              ? student['name'] as String
              : 'Learner';
          final xp = student['totalXp'] ?? 0;
          final streak = student['streakDays'] ?? 0;
          final rank = index + 4;

          return InkWell(
            onTap: () => onSelectStudent(student, rank),
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: AppColors.forest700,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '#$rank',
                        style: AppTypography.mono.copyWith(
                          color: AppColors.creamBorder,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: AppTypography.lessonTitle.copyWith(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            StreakIndicator(streakDays: streak),
                            const SizedBox(width: 8),
                            XPBadge(xp: xp),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.subtitleColor(context),
                    size: 20,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
