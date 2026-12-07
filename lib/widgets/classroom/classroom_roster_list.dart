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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.forest800.withValues(alpha: 0.4) : AppColors.creamSurface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: isDark ? AppColors.forest700 : AppColors.creamBorder,
          width: 1.0,
        ),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: restStudents.length,
        separatorBuilder: (_, index) => Divider(
          height: 1,
          thickness: 1,
          color: isDark ? AppColors.forest700.withValues(alpha: 0.4) : AppColors.creamBorder,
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

          return Semantics(
            button: true,
            label: 'Rank #$rank, Student $name, $xp XP, $streak days streak',
            child: InkWell(
              onTap: () => onSelectStudent(student, rank),
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.forest700 : AppColors.gold500.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '#$rank',
                            style: AppTypography.mono.copyWith(
                              color: isDark ? AppColors.creamBorder : AppColors.forest900,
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
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              name,
                              style: AppTypography.lessonTitle.copyWith(
                                color: isDark ? Colors.white : AppColors.forest900,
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
              ),
            ),
          );
        },
      ),
    );
  }
}
