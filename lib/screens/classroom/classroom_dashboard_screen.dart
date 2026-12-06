import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../utils/constants.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/gamification/xp_badge.dart';
import '../../widgets/gamification/streak_indicator.dart';
import '../../models/route_args.dart';
import '../../widgets/common/lumad_background.dart';
import '../../providers/auth_provider.dart';
import '../../providers/classroom_provider.dart';
import '../../providers/localization_provider.dart';
import '../../providers/progress_provider.dart';
import '../../utils/app_localizations.dart';
import '../../utils/level_helper.dart';
import '../../widgets/common/lumad_skeleton.dart';

import '../../widgets/classroom/classroom_header_card.dart';
import '../../widgets/classroom/classroom_team_scorecard.dart';
import '../../widgets/classroom/classroom_podium.dart';
import '../../widgets/classroom/classroom_roster_list.dart';

class ClassroomDashboardScreen extends ConsumerStatefulWidget {
  final String classId;
  final Map<String, dynamic> classroomData;
  final ClassroomDashboardArgs args;

  ClassroomDashboardScreen({
    super.key,
    String? classId,
    Map<String, dynamic>? classroomData,
    ClassroomDashboardArgs? args,
  }) : args =
           args ??
           ClassroomDashboardArgs(
             classId: classId ?? '',
             classroomData: classroomData ?? {},
           ),
       classId = classId ?? args?.classId ?? '',
       classroomData = classroomData ?? args?.classroomData ?? {};

  @override
  ConsumerState<ClassroomDashboardScreen> createState() =>
      _ClassroomDashboardScreenState();
}

class _ClassroomDashboardScreenState
    extends ConsumerState<ClassroomDashboardScreen> {
  Future<void> _leaveClass(BuildContext context) async {
    final langCode = ref.read(localizationProvider);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardColor(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Text(
          RegionalStrings.get(langCode, 'classroomLeave'),
          style: AppTypography.h3.copyWith(color: AppColors.textColor(context)),
        ),
        content: Text(
          RegionalStrings.get(langCode, 'leaveClassroomConfirm'),
          style: AppTypography.body.copyWith(
            color: AppColors.textColor(context),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              RegionalStrings.get(langCode, 'close'),
              style: AppTypography.body.copyWith(
                color: AppColors.subtitleColor(context),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              RegionalStrings.get(langCode, 'leave'),
              style: const TextStyle(
                color: AppColors.semanticRed,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    if (!mounted) return;

    if (confirm == true) {
      try {
        final service = ref.read(classroomServiceProvider);
        await service.leaveClassroom(widget.classId);
        if (!mounted) return;
        router.pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              RegionalStrings.get(langCode, 'successLeftClassroom'),
            ),
          ),
        );
      } catch (e) {
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              '${RegionalStrings.get(langCode, 'errorLeavingClassroom')}$e',
            ),
          ),
        );
      }
    }
  }

  void _showStudentDetailsDialog(
    BuildContext context,
    Map<String, dynamic> student,
    int rank,
  ) {
    HapticFeedback.lightImpact();
    final langCode = ref.read(localizationProvider);
    final name = (student['name'] as String?)?.isNotEmpty == true
        ? student['name'] as String
        : RegionalStrings.get(langCode, 'learner');
    final xp = student['totalXp'] ?? 0;
    final streak = student['streakDays'] ?? 0;
    final level = LevelHelper.calculateLevel(xp);

    String rankTitle = RegionalStrings.get(langCode, 'mansakaScholar');
    if (level < 3) {
      rankTitle = RegionalStrings.get(langCode, 'beginningLearner');
    } else if (level < 5) {
      rankTitle = RegionalStrings.get(langCode, 'growingSpeaker');
    } else if (level < 8) {
      rankTitle = RegionalStrings.get(langCode, 'confidentCommunicator');
    } else if (level < 11) {
      rankTitle = RegionalStrings.get(langCode, 'fluentAchiever');
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.forest800,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.gold500,
              child: Text(
                name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'L',
                style: AppTypography.labelBold.copyWith(
                  color: AppColors.forest900,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTypography.h3.copyWith(color: Colors.white),
                  ),
                  Text(
                    '${RegionalStrings.get(langCode, 'classroomRank')} #$rank',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.gold400,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.forest900,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.forest700),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        RegionalStrings.get(langCode, 'titleAndRank'),
                        style: AppTypography.caption.copyWith(
                          color: AppColors.creamBorder,
                        ),
                      ),
                      Text(
                        rankTitle,
                        style: AppTypography.labelBold.copyWith(
                          color: AppColors.gold400,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Level',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.creamBorder,
                        ),
                      ),
                      Text(
                        'Level $level',
                        style: AppTypography.labelBold.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        RegionalStrings.get(langCode, 'xp'),
                        style: AppTypography.caption.copyWith(
                          color: AppColors.creamBorder,
                        ),
                      ),
                      XPBadge(xp: xp),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        RegionalStrings.get(langCode, 'streak'),
                        style: AppTypography.caption.copyWith(
                          color: AppColors.creamBorder,
                        ),
                      ),
                      StreakIndicator(streakDays: streak),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          BrandButton(
            text: RegionalStrings.get(langCode, 'close'),
            type: BrandButtonType.primary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  void _showMilestoneChestDialog(
    BuildContext context,
    int totalXp,
    int targetXp,
    double progress,
  ) {
    HapticFeedback.mediumImpact();
    final langCode = ref.read(localizationProvider);
    final messenger = ScaffoldMessenger.of(context);
    final isUnlocked = progress >= 1.0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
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
                  : 'Current Class XP: $totalXp / $targetXp XP.\nKeep completing daily lessons to reach 100%!',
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
            onPressed: () async {
              Navigator.of(context).pop();
              if (isUnlocked) {
                try {
                  await ref
                      .read(classroomServiceProvider)
                      .claimClassMilestoneReward(widget.classId);
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        '🎉 Claimed 100 Bonus XP & Class Milestone Badge!',
                      ),
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Error claiming reward: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _handleRefresh(List<String> studentIds) async {
    ref.invalidate(classroomDocStreamProvider(widget.classId));
    ref.invalidate(classroomStudentsProvider(studentIds));
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);
    final user = ref.watch(authStateProvider).value;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            RegionalStrings.get(langCode, 'classroomDashboard'),
            style: AppTypography.h2.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColors.forest700,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: LumadBackground(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: BrandCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.school_outlined,
                        size: 64,
                        color: AppColors.gold500,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        RegionalStrings.get(langCode, 'classroomAccessLocked'),
                        style: AppTypography.h2,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        RegionalStrings.get(
                          langCode,
                          'classroomAccessLockedDesc',
                        ),
                        style: AppTypography.body.copyWith(
                          color: AppColors.creamBorder,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      BrandButton(
                        text: RegionalStrings.get(langCode, 'signInRegister'),
                        type: BrandButtonType.gold,
                        onPressed: () => context.push('/login'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final classDocAsync = ref.watch(classroomDocStreamProvider(widget.classId));

    return classDocAsync.when(
      data: (classSnapshot) {
        final classData = classSnapshot.data() ?? widget.classroomData;
        final className = classData['name'] ?? 'Classroom Dashboard';
        final school = classData['schoolOrCenter'] ?? 'School / Center';
        final rawSy = (classData['schoolYear'] as String?)?.trim();
        final schoolYear = (rawSy != null && rawSy.isNotEmpty) ? rawSy : null;
        final joinCode = classData['joinCode'] ?? 'CODE';
        final studentIds = List<String>.from(classData['studentIds'] ?? []);
        final announcement =
            classData['announcement'] as String? ??
            'Welcome to class! Complete daily lessons and practice pronunciation to boost our class XP goal.';
        final progressAsync = ref.watch(userProgressProvider);
        final studentsAsync = ref.watch(classroomStudentsProvider(studentIds));

        return Scaffold(
          appBar: AppBar(
            title: Text(
              className,
              style: AppTypography.h2.copyWith(color: Colors.white),
            ),
            backgroundColor: AppColors.forest700,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white70),
                onSelected: (value) {
                  if (value == 'leave') {
                    _leaveClass(context);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'leave',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.exit_to_app,
                          color: AppColors.semanticRed,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          RegionalStrings.get(langCode, 'classroomLeave'),
                          style: const TextStyle(color: AppColors.semanticRed),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: LumadBackground(
            child: SafeArea(
              child: RefreshIndicator(
                onRefresh: () => _handleRefresh(studentIds),
                color: AppColors.gold500,
                backgroundColor: AppColors.forest800,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Modular Tactile Classroom Header Card
                      ClassroomHeaderCard(
                        className: className,
                        school: school,
                        schoolYear: schoolYear,
                        joinCode: joinCode,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Class Announcement Ribbon
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold500.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: const Border(
                            left: BorderSide(
                              color: AppColors.gold500,
                              width: 4.0,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.campaign_rounded,
                              color: AppColors.gold400,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                announcement,
                                style: AppTypography.body.copyWith(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Learning Journey Section Header & Progress Card
                      Text(
                        RegionalStrings.get(langCode, 'myLearningJourney'),
                        style: AppTypography.h3,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      progressAsync.when(
                        data: (progress) => Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.forest800.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(AppRadius.card),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.check_circle_outline,
                                      color: AppColors.gold500,
                                      size: 28,
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${progress.totalLessonsCompleted}',
                                          style: AppTypography.displayNumber
                                              .copyWith(
                                                color: Colors.white,
                                                fontSize: 22,
                                              ),
                                        ),
                                        Text(
                                          RegionalStrings.get(
                                            langCode,
                                            'lessonsFinished',
                                          ),
                                          style: AppTypography.caption.copyWith(
                                            color: AppColors.creamBorder,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 36,
                                color: AppColors.forest700,
                              ),
                              Expanded(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.star_outline,
                                      color: AppColors.gold500,
                                      size: 28,
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${progress.overallMasteryPercentage.toInt()}%',
                                          style: AppTypography.displayNumber
                                              .copyWith(
                                                color: Colors.white,
                                                fontSize: 22,
                                              ),
                                        ),
                                        Text(
                                          RegionalStrings.get(
                                            langCode,
                                            'skillsMastered',
                                          ),
                                          style: AppTypography.caption.copyWith(
                                            color: AppColors.creamBorder,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        loading: () => const LumadCardSkeleton(),
                        error: (e, _) => Text(
                          'Error loading stats: $e',
                          style: const TextStyle(color: AppColors.semanticRed),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Class Roster & Leaderboard Section Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            RegionalStrings.get(
                              langCode,
                              'classmatesAndLeaders',
                            ),
                            style: AppTypography.h3,
                          ),
                          Chip(
                            label: Text(
                              '${studentIds.length} ${RegionalStrings.get(langCode, 'enrolled')}',
                              style: AppTypography.labelBold.copyWith(
                                color: AppColors.gold800,
                              ),
                            ),
                            backgroundColor: AppColors.gold100,
                            side: const BorderSide(color: AppColors.gold300),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      if (studentIds.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          child: BrandCard(
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.people_outline,
                                  size: 56,
                                  color: AppColors.gold500,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  RegionalStrings.get(
                                    langCode,
                                    'noClassmatesEnrolled',
                                  ),
                                  style: AppTypography.h3.copyWith(
                                    color: AppColors.textColor(context),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  RegionalStrings.get(
                                    langCode,
                                    'shareJoinCodeDesc',
                                  ),
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.subtitleColor(context),
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                ClassCodeCopyPill(joinCode: joinCode),
                              ],
                            ),
                          ),
                        )
                      else
                        studentsAsync.when(
                          data: (studentsList) {
                            final students = List<Map<String, dynamic>>.from(
                              studentsList,
                            );
                            final totalClassXp = students.fold<int>(
                              0,
                              (acc, s) =>
                                  acc + ((s['totalXp'] ?? 0) as num).toInt(),
                            );
                            final avgStreak = students.isEmpty
                                ? 0.0
                                : students.fold<int>(
                                        0,
                                        (acc, s) =>
                                            acc +
                                            ((s['streakDays'] ?? 0) as num)
                                                .toInt(),
                                      ) /
                                      students.length;
                            final targetXp = (students.length * 500).clamp(
                              5000,
                              50000,
                            );
                            final milestoneProgress = (totalClassXp / targetXp)
                                .clamp(0.0, 1.0);

                            students.sort(
                              (a, b) => (b['totalXp'] ?? 0).compareTo(
                                a['totalXp'] ?? 0,
                              ),
                            );

                            final top1 = students.isNotEmpty
                                ? students[0]
                                : null;
                            final top2 = students.length > 1
                                ? students[1]
                                : null;
                            final top3 = students.length > 2
                                ? students[2]
                                : null;
                            final rest = students.length > 3
                                ? students.sublist(3)
                                : <Map<String, dynamic>>[];

                            return Column(
                              children: [
                                // Modular Team Analytics Panel Scorecard
                                ClassroomTeamScorecard(
                                  totalClassXp: totalClassXp,
                                  avgStreak: avgStreak,
                                  targetXp: targetXp,
                                  milestoneProgress: milestoneProgress,
                                  onOpenMilestoneChest: () =>
                                      _showMilestoneChestDialog(
                                        context,
                                        totalClassXp,
                                        targetXp,
                                        milestoneProgress,
                                      ),
                                ),
                                const SizedBox(height: AppSpacing.lg),

                                // Modular Top 3 Podium
                                ClassroomPodium(
                                  top1: top1,
                                  top2: top2,
                                  top3: top3,
                                  onSelectStudent: (student, rank) =>
                                      _showStudentDetailsDialog(
                                        context,
                                        student,
                                        rank,
                                      ),
                                ),
                                const SizedBox(height: AppSpacing.md),

                                // Modular Roster List (#4 and beyond)
                                ClassroomRosterList(
                                  restStudents: rest,
                                  onSelectStudent: (student, rank) =>
                                      _showStudentDetailsDialog(
                                        context,
                                        student,
                                        rank,
                                      ),
                                ),
                              ],
                            );
                          },
                          loading: () => const LumadListSkeleton(itemCount: 3),
                          error: (e, _) => Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Text(
                              'Error loading student roster: $e',
                              style: const TextStyle(
                                color: AppColors.semanticRed,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      loading: () => Scaffold(
        appBar: AppBar(
          title: Text(
            RegionalStrings.get(langCode, 'classroomDashboard'),
            style: AppTypography.h2.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColors.forest700,
        ),
        body: const LumadBackground(
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: LumadListSkeleton(itemCount: 4),
            ),
          ),
        ),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(
          title: Text(
            RegionalStrings.get(langCode, 'classroomDashboard'),
            style: AppTypography.h2.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColors.forest700,
        ),
        body: LumadBackground(
          child: SafeArea(
            child: Center(
              child: Text(
                'Error loading classroom: $e',
                style: const TextStyle(color: AppColors.semanticRed),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
