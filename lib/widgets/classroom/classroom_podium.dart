import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../utils/constants.dart';
import '../../utils/app_localizations.dart';
import '../../providers/localization_provider.dart';

class ClassroomPodium extends ConsumerWidget {
  final Map<String, dynamic>? top1;
  final Map<String, dynamic>? top2;
  final Map<String, dynamic>? top3;
  final void Function(Map<String, dynamic> student, int rank) onSelectStudent;

  const ClassroomPodium({
    super.key,
    this.top1,
    this.top2,
    this.top3,
    required this.onSelectStudent,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final langCode = ref.watch(localizationProvider);
    final topTitle = RegionalStrings.get(langCode, 'topClassmates');
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('✨', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Text(
                topTitle,
                style: AppTypography.labelBold.copyWith(
                  color: isDark ? AppColors.gold400 : AppColors.gold800,
                  letterSpacing: 1.4,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 6),
              const Text('✨', style: TextStyle(fontSize: 14)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (top2 != null)
                _buildPodiumUser(context, top2!, 2, AppColors.forest700),
              if (top1 != null)
                _buildPodiumUser(context, top1!, 1, AppColors.gold500),
              if (top3 != null)
                _buildPodiumUser(context, top3!, 3, AppColors.forest700),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildPodiumUser(
    BuildContext context,
    Map<String, dynamic> student,
    int rank,
    Color badgeColor,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final name = (student['name'] as String?)?.isNotEmpty == true
        ? student['name'] as String
        : 'Learner';
    final xp = student['totalXp'] ?? 0;
    final medalEmoji = rank == 1 ? '🥇' : (rank == 2 ? '🥈' : '🥉');
    final delayMs = rank == 1 ? 300 : (rank == 2 ? 100 : 200);

    Widget content = Semantics(
      button: true,
      label: 'Rank #$rank podium, Student $name, $xp XP',
      child: GestureDetector(
        onTap: () => onSelectStudent(student, rank),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (rank == 1) const Text('✨', style: TextStyle(fontSize: 14)),
                Text(medalEmoji, style: TextStyle(fontSize: rank == 1 ? 28 : 22)),
                if (rank == 1) const Text('✨', style: TextStyle(fontSize: 14)),
              ],
            ),
            const SizedBox(height: 4),
            Container(
              padding: EdgeInsets.all(rank == 1 ? 3 : 0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: rank == 1
                    ? Border.all(
                        color: isDark ? AppColors.gold400 : AppColors.gold700,
                        width: 2,
                      )
                    : null,
                boxShadow: rank == 1
                    ? [
                        BoxShadow(
                          color: (isDark ? AppColors.gold500 : AppColors.gold700)
                              .withValues(alpha: 0.3),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: CircleAvatar(
                radius: rank == 1 ? 28 : 22,
                backgroundColor: badgeColor,
                child: Text(
                  name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'L',
                  style: AppTypography.displayNumber.copyWith(
                    color: rank == 1 ? AppColors.forest900 : Colors.white,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 82,
              child: Text(
                name,
                style: AppTypography.lessonTitle.copyWith(
                  color: AppColors.textColor(context),
                  fontSize: 13,
                  fontWeight: rank == 1 ? FontWeight.w900 : FontWeight.bold,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$xp XP',
              style: AppTypography.xpValue.copyWith(
                color: isDark ? AppColors.gold400 : AppColors.gold800,
              ),
            ),
          ],
        ),
      ),
    );

    return content
        .animate()
        .slideY(
          begin: 0.5,
          end: 0,
          duration: 600.ms,
          delay: Duration(milliseconds: delayMs),
          curve: Curves.elasticOut,
        )
        .fadeIn(
          duration: 350.ms,
          delay: Duration(milliseconds: delayMs),
        );
  }
}
