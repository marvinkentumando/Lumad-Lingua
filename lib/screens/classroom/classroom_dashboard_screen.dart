import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
        router.pop(); // return to profile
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
    final name = student['name'] ?? RegionalStrings.get(langCode, 'learner');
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
                    'Classroom Rank #$rank',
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
                        'Title & Rank',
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
                        'Total XP',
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
                        'Streak',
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
            text: 'Close',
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
                  ? 'Congratulations! Your class earned $totalXp XP and unlocked the Golden Community Milestone!'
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
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  /// Robustly fetch students in chunks of 10 to bypass Firestore whereIn limit
  Future<List<Map<String, dynamic>>> _fetchStudents(List<String> ids) async {
    if (ids.isEmpty) return [];
    List<Map<String, dynamic>> allStudents = [];
    for (var i = 0; i < ids.length; i += 10) {
      final chunk = ids.sublist(i, i + 10 > ids.length ? ids.length : i + 10);
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      for (var doc in snapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;
        allStudents.add(data);
      }
    }
    return allStudents;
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

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('classrooms')
          .doc(widget.classId)
          .snapshots(),
      builder: (context, classSnapshot) {
        final classData = classSnapshot.data?.data() ?? widget.classroomData;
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
                  const PopupMenuItem(
                    value: 'leave',
                    child: Row(
                      children: [
                        Icon(
                          Icons.exit_to_app,
                          color: AppColors.semanticRed,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Leave Classroom',
                          style: TextStyle(color: AppColors.semanticRed),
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 3D Tactile Classroom Header Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF2E5A36),
                            AppColors.forest500,
                            Color(0xFF142917),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF0A140B),
                            offset: Offset(0, 6),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  className,
                                  style: AppTypography.h2.copyWith(
                                    color: Colors.white,
                                    fontSize: 22,
                                  ),
                                ),
                              ),
                              // 3D Tactile Copy Join Code Pill Button with Micro-Animation Feedback
                              _ClassCodeCopyPill(joinCode: joinCode),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.school,
                                size: 16,
                                color: AppColors.gold500,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  school,
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.creamBorder,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (schoolYear != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.gold500.withValues(
                                      alpha: 0.2,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.chip,
                                    ),
                                    border: Border.all(
                                      color: AppColors.gold500,
                                      width: 1.0,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.calendar_today_rounded,
                                        size: 12,
                                        color: AppColors.gold400,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        schoolYear,
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.gold400,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Class Announcements / Ribbon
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

                    // Learning Statistics Section (Unboxed Inline Metrics)
                    Text('My Learning Journey', style: AppTypography.h3),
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
                                        'Lessons Finished',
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
                                        'Skills Mastered',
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
                        Text('Classmates & Leaders', style: AppTypography.h3),
                        Chip(
                          label: Text(
                            '${studentIds.length} Enrolled',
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
                    studentIds.isEmpty
                        ? Padding(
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
                                    'No classmates enrolled yet',
                                    style: AppTypography.h3.copyWith(
                                      color: AppColors.textColor(context),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    'Share your class join code with learners to grow your learning circle.',
                                    style: AppTypography.body.copyWith(
                                      color: AppColors.subtitleColor(context),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  _ClassCodeCopyPill(joinCode: joinCode),
                                ],
                              ),
                            ),
                          )
                        : FutureBuilder<List<Map<String, dynamic>>>(
                            future: _fetchStudents(studentIds),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const LumadListSkeleton(itemCount: 3);
                              }

                              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                                return Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Text(
                                    'Loading student roster...',
                                    style: AppTypography.body,
                                  ),
                                );
                              }

                              final students = snapshot.data!;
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
                              final milestoneProgress =
                                  (totalClassXp / targetXp).clamp(0.0, 1.0);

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
                                  // Advanced Class Analytics Panel (Unnested Sub-boxes)
                                  BrandCard(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.analytics_rounded,
                                              color: AppColors.gold500,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Class Team Scorecard',
                                              style: AppTypography.h3.copyWith(
                                                color: Colors.white,
                                                fontSize: 18,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: AppSpacing.md),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Team Class XP',
                                                    style: AppTypography.caption
                                                        .copyWith(
                                                          color: AppColors
                                                              .creamBorder,
                                                        ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '$totalClassXp XP',
                                                    style: AppTypography
                                                        .labelBold
                                                        .copyWith(
                                                          color:
                                                              AppColors.gold400,
                                                          fontSize: 18,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              width: 1,
                                              height: 32,
                                              color: AppColors.forest700,
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.sm,
                                            ),
                                            Expanded(
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  left: AppSpacing.sm,
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'Class Avg Streak',
                                                      style: AppTypography
                                                          .caption
                                                          .copyWith(
                                                            color: AppColors
                                                                .creamBorder,
                                                          ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      '${avgStreak.toStringAsFixed(1)} Days',
                                                      style: AppTypography
                                                          .labelBold
                                                          .copyWith(
                                                            color: AppColors
                                                                .gold400,
                                                            fontSize: 18,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: AppSpacing.md),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  'Community Goal ($targetXp XP)',
                                                  style: AppTypography.caption
                                                      .copyWith(
                                                        color: AppColors
                                                            .creamBorder,
                                                      ),
                                                ),
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      '${(milestoneProgress * 100).toInt()}%',
                                                      style: AppTypography
                                                          .labelBold
                                                          .copyWith(
                                                            color: AppColors
                                                                .gold400,
                                                          ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    GestureDetector(
                                                      onTap: () =>
                                                          _showMilestoneChestDialog(
                                                            context,
                                                            totalClassXp,
                                                            targetXp,
                                                            milestoneProgress,
                                                          ),
                                                      child:
                                                          Container(
                                                                padding:
                                                                    const EdgeInsets.all(
                                                                      5,
                                                                    ),
                                                                decoration: BoxDecoration(
                                                                  shape: BoxShape
                                                                      .circle,
                                                                  color:
                                                                      milestoneProgress >=
                                                                          1.0
                                                                      ? AppColors
                                                                            .gold500
                                                                      : AppColors
                                                                            .gold500
                                                                            .withValues(
                                                                              alpha: 0.2,
                                                                            ),
                                                                  border: Border.all(
                                                                    color: AppColors
                                                                        .gold500,
                                                                    width: 1.5,
                                                                  ),
                                                                ),
                                                                child: Text(
                                                                  milestoneProgress >=
                                                                          1.0
                                                                      ? '👑'
                                                                      : '🎁',
                                                                  style:
                                                                      const TextStyle(
                                                                        fontSize:
                                                                            14,
                                                                      ),
                                                                ),
                                                              )
                                                              .animate(
                                                                onPlay: (c) =>
                                                                    c.repeat(
                                                                      reverse:
                                                                          true,
                                                                    ),
                                                              )
                                                              .scale(
                                                                begin:
                                                                    const Offset(
                                                                      0.9,
                                                                      0.9,
                                                                    ),
                                                                end:
                                                                    const Offset(
                                                                      1.18,
                                                                      1.18,
                                                                    ),
                                                                duration:
                                                                    700.ms,
                                                              ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: LinearProgressIndicator(
                                                value: milestoneProgress,
                                                minHeight: 10,
                                                backgroundColor:
                                                    AppColors.forest900,
                                                valueColor:
                                                    const AlwaysStoppedAnimation<
                                                      Color
                                                    >(AppColors.gold500),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.lg),

                                  // Class Top 3 Podium Section (Unboxed Ambient Podium)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                      horizontal: 8,
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Text(
                                              '✨',
                                              style: TextStyle(fontSize: 14),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'TOP CLASSMATES',
                                              style: AppTypography.labelBold
                                                  .copyWith(
                                                    color: AppColors.gold400,
                                                    letterSpacing: 1.4,
                                                    fontSize: 13,
                                                  ),
                                            ),
                                            const SizedBox(width: 6),
                                            const Text(
                                              '✨',
                                              style: TextStyle(fontSize: 14),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: AppSpacing.md),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceEvenly,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            if (top2 != null)
                                              _buildPodiumUser(
                                                context,
                                                top2,
                                                2,
                                                AppColors.forest700,
                                              ),
                                            if (top1 != null)
                                              _buildPodiumUser(
                                                context,
                                                top1,
                                                1,
                                                AppColors.gold500,
                                              ),
                                            if (top3 != null)
                                              _buildPodiumUser(
                                                context,
                                                top3,
                                                3,
                                                AppColors.forest700,
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ).animate().fadeIn(duration: 400.ms),
                                  const SizedBox(height: AppSpacing.md),

                                  // Remaining Roster (#4 and beyond) - Unboxed List Rows
                                  if (rest.isNotEmpty)
                                    Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.forest800.withValues(
                                          alpha: 0.4,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.card,
                                        ),
                                      ),
                                      child: ListView.separated(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: rest.length,
                                        separatorBuilder: (_, index) => Divider(
                                          height: 1,
                                          thickness: 1,
                                          color: AppColors.forest700.withValues(
                                            alpha: 0.4,
                                          ),
                                          indent: 16,
                                          endIndent: 16,
                                        ),
                                        itemBuilder: (context, index) {
                                          final student = rest[index];
                                          final name =
                                              student['name'] ?? 'Learner';
                                          final xp = student['totalXp'] ?? 0;
                                          final streak =
                                              student['streakDays'] ?? 0;
                                          final rank = index + 4;

                                          return InkWell(
                                            onTap: () =>
                                                _showStudentDetailsDialog(
                                                  context,
                                                  student,
                                                  rank,
                                                ),
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.card,
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 12,
                                                  ),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    width: 32,
                                                    height: 32,
                                                    decoration: BoxDecoration(
                                                      color:
                                                          AppColors.forest700,
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Center(
                                                      child: Text(
                                                        '#$rank',
                                                        style: AppTypography
                                                            .mono
                                                            .copyWith(
                                                              color: AppColors
                                                                  .creamBorder,
                                                              fontSize: 12,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(
                                                    width: AppSpacing.md,
                                                  ),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          name,
                                                          style: AppTypography
                                                              .lessonTitle
                                                              .copyWith(
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 15,
                                                              ),
                                                        ),
                                                        const SizedBox(
                                                          height: 2,
                                                        ),
                                                        Row(
                                                          children: [
                                                            StreakIndicator(
                                                              streakDays:
                                                                  streak,
                                                            ),
                                                            const SizedBox(
                                                              width: 8,
                                                            ),
                                                            XPBadge(xp: xp),
                                                          ],
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Icon(
                                                    Icons.chevron_right_rounded,
                                                    color:
                                                        AppColors.subtitleColor(
                                                          context,
                                                        ),
                                                    size: 20,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPodiumUser(
    BuildContext context,
    Map<String, dynamic> student,
    int rank,
    Color badgeColor,
  ) {
    final name = student['name'] ?? 'Learner';
    final xp = student['totalXp'] ?? 0;
    final medalEmoji = rank == 1 ? '🥇' : (rank == 2 ? '🥈' : '🥉');
    final delayMs = rank == 1 ? 300 : (rank == 2 ? 100 : 200);

    Widget content = GestureDetector(
      onTap: () => _showStudentDetailsDialog(context, student, rank),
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
                  ? Border.all(color: AppColors.gold400, width: 2)
                  : null,
              boxShadow: rank == 1
                  ? [
                      BoxShadow(
                        color: AppColors.gold500.withValues(alpha: 0.3),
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
                color: Colors.white,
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
            style: AppTypography.xpValue.copyWith(color: AppColors.gold400),
          ),
        ],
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

/// 3D Tactile Copy Join Code Pill Button with Spring Feedback & Checkmark State
class _ClassCodeCopyPill extends StatefulWidget {
  final String joinCode;

  const _ClassCodeCopyPill({required this.joinCode});

  @override
  State<_ClassCodeCopyPill> createState() => _ClassCodeCopyPillState();
}

class _ClassCodeCopyPillState extends State<_ClassCodeCopyPill> {
  bool _copied = false;
  bool _pressed = false;

  void _handleCopy() {
    Clipboard.setData(ClipboardData(text: widget.joinCode));
    HapticFeedback.lightImpact();
    setState(() {
      _copied = true;
      _pressed = true;
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied class join code "${widget.joinCode}" to clipboard! 📋',
        ),
      ),
    );

    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _pressed = false);
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: _handleCopy,
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _copied ? AppColors.semanticGreen : AppColors.gold500,
            borderRadius: BorderRadius.circular(AppRadius.chip),
            border: Border.all(
              color: _copied ? AppColors.semanticGreen : AppColors.gold700,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: _copied
                    ? AppColors.semanticGreen.withValues(alpha: 0.6)
                    : const Color(0xFFB88500),
                offset: const Offset(0, 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Row(
              key: ValueKey(_copied),
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _copied ? 'Copied!' : 'Code: ${widget.joinCode}',
                  style: AppTypography.labelBold.copyWith(
                    color: _copied ? Colors.white : AppColors.forest900,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  _copied ? Icons.check_circle_rounded : Icons.copy_rounded,
                  size: 14,
                  color: _copied ? Colors.white : AppColors.forest900,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
