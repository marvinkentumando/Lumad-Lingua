import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/localization_provider.dart';
import '../../utils/app_localizations.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/lumad_top_navbar.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/lumad_skeleton.dart';
import '../../widgets/gamification/daily_quests_widget.dart';
import '../../widgets/dictionary/word_of_the_day_card.dart';
import '../../widgets/common/guest_lock_dialog.dart';
import '../../widgets/gamification/streak_rescue_dialog.dart';
import '../../widgets/common/home_feature_spotlight_overlay.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../providers/lesson_provider.dart';
import '../../models/learning_unit_model.dart';
import '../../models/lesson_model.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final authNotifier = ref.read(authStateProvider.notifier);
      if (authNotifier.pendingStreakRescueCount > 0) {
        final rescuedDays = authNotifier.pendingStreakRescueCount;
        authNotifier.clearPendingStreakRescue();
        showStreakRescueDialog(context, rescuedDays: rescuedDays);
      } else {
        final prefs = await SharedPreferences.getInstance();
        final hasSeenWalkthrough =
            prefs.getBool('has_seen_core_features_walkthrough') ?? false;
        if (!hasSeenWalkthrough && mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => HomeFeatureSpotlightOverlay(
              onFinished: () async {
                Navigator.of(ctx).pop();
                await prefs.setBool('has_seen_core_features_walkthrough', true);
              },
            ),
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final hasThemePass =
        user != null && user.inventory.contains('custom_theme_pass');
    final isCustomActive = hasThemePass && ref.watch(customThemeAccentProvider);
    final langCode = ref.watch(localizationProvider);

    final cardGradient = LinearGradient(
      colors: isCustomActive
          ? [
              const Color(0xFF7A1429),
              const Color(0xFFA91D3A),
              const Color(0xFF380912),
            ]
          : [const Color(0xFF2E5A36), AppColors.forest500, Color(0xFF142917)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
    final cardBorder = Border.all(
      color: isCustomActive ? const Color(0xFF5C0E1E) : AppColors.forest700,
      width: 1.0,
    );
    final cardShadow = BoxShadow(
      color: isCustomActive ? const Color(0xFF1E0308) : const Color(0xFF0A140B),
      offset: const Offset(0, 5),
      blurRadius: 0,
    );

    return Scaffold(
      appBar: const LumadTopNavbar(),
      body: LumadBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Madyaw na allaw Greeting Banner Card with Dynamic Theme Accent Support
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 165),
                  decoration: BoxDecoration(
                    gradient: cardGradient,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: cardBorder,
                    boxShadow: [cardShadow],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    child: Stack(
                      children: [
                        Positioned(
                          right: 18,
                          bottom: 0,
                          top: 0,
                          child: SizedBox(
                            width: 170,
                            child: Image.asset(
                              'assets/images/lumad_waves.gif',
                              fit: BoxFit.contain,
                              alignment: Alignment.centerRight,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Center(
                                    child: Icon(
                                      Icons.waving_hand,
                                      color: AppColors.gold500,
                                      size: 64,
                                    ),
                                  ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.md,
                            145,
                            AppSpacing.md,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                RegionalStrings.get(langCode, 'greeting'),
                                style: AppTypography.bodyLarge.copyWith(
                                  color: AppColors.gold400,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.visible,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                user != null
                                    ? '${user.firstName}!'
                                    : 'Learner!',
                                style: AppTypography.h1ExtraBold.copyWith(
                                  color: Colors.white,
                                  fontSize: 24,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                user != null
                                    ? 'Level ${user.level} Learner'
                                    : 'Exploring as Guest',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.creamBorder,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Word of the Day
                const WordOfTheDayCard(),
                const SizedBox(height: AppSpacing.lg),

                // Enhanced Continue Learning Section Card with Dynamic Theme Accent Support
                Text(
                  RegionalStrings.get(langCode, 'continueLearning'),
                  style: AppTypography.h3,
                ),
                const SizedBox(height: AppSpacing.sm),
                _ContinueLearningCard(
                  cardGradient: cardGradient,
                  cardBorder: cardBorder,
                  cardShadow: cardShadow,
                  isCustomActive: isCustomActive,
                ),
                const SizedBox(height: AppSpacing.lg),

                // Quick Practice & Tools
                Text(
                  RegionalStrings.get(langCode, 'quickPracticeAndTools'),
                  style: AppTypography.h3,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: AppCard(
                        onTap: () => context.push('/pronunciation'),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.mic,
                              size: 36,
                              color: AppColors.gold500,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              RegionalStrings.get(langCode, 'pronunciation'),
                              textAlign: TextAlign.center,
                              style: AppTypography.labelBold.copyWith(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              RegionalStrings.get(langCode, 'audioPractice'),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.creamBorder,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppCard(
                        onTap: () => context.push('/sentiment'),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.analytics_outlined,
                              size: 36,
                              color: AppColors.gold500,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Sentiment Lab',
                              textAlign: TextAlign.center,
                              style: AppTypography.labelBold.copyWith(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              RegionalStrings.get(langCode, 'researchTool'),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.creamBorder,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // Lingua Duels Arena Card (With Dual-Tone Gold Gradient & 3D Shadow Lip)
                GestureDetector(
                  onTap: () {
                    if (user == null) {
                      showGuestLockDialog(
                        context,
                        title: RegionalStrings.get(langCode, 'arenaLocked'),
                        message: RegionalStrings.get(
                          langCode,
                          'arenaLockedMessage',
                        ),
                      );
                    } else {
                      context.push('/arena');
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFFFD54F),
                          AppColors.gold500,
                          Color(0xFFFFA000),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.gold700, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFC78C00),
                          offset: Offset(0, 5),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: DefaultTextStyle(
                      style: const TextStyle(color: AppColors.forest900),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.flash_on,
                            size: 40,
                            color: AppColors.forest900,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  RegionalStrings.get(
                                    langCode,
                                    'linguaDuelsArenaPvP',
                                  ),
                                  style: AppTypography.h3.copyWith(
                                    color: AppColors.forest900,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  RegionalStrings.get(
                                    langCode,
                                    'arenaCardSubtitle',
                                  ),
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.forest800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: AppColors.forest900,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Daily Quests & Challenges
                const DailyQuestsWidget(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContinueLearningCard extends ConsumerWidget {
  final Gradient cardGradient;
  final Border cardBorder;
  final BoxShadow cardShadow;
  final bool isCustomActive;

  const _ContinueLearningCard({
    required this.cardGradient,
    required this.cardBorder,
    required this.cardShadow,
    required this.isCustomActive,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unitsAsync = ref.watch(unitsProvider);

    if (unitsAsync.hasValue) {
      return _buildUnitsContent(context, ref, unitsAsync.requireValue);
    }

    return unitsAsync.when(
      skipLoadingOnReload: true,
      skipLoadingOnRefresh: true,
      data: (units) => _buildUnitsContent(context, ref, units),
      loading: () => _buildLoadingCard(),
      error: (err, stack) => const SizedBox.shrink(),
    );
  }

  Widget _buildUnitsContent(
    BuildContext context,
    WidgetRef ref,
    List<LearningUnitModel> units,
  ) {
    if (units.isEmpty) {
      return const SizedBox.shrink();
    }

    LearningUnitModel activeUnit = units.first;
    List<LessonModel>? activeUnitLessons;
    LessonModel? activeLesson;

    for (final unit in units) {
      final lessonsAsync = ref.watch(unitLessonsProvider(unit.id));
      final lessons = lessonsAsync.value ?? [];
      if (lessons.isNotEmpty) {
        final inProgressOrAvailable = lessons.firstWhere(
          (l) =>
              l.status == LessonStatus.inProgress ||
              l.status == LessonStatus.available,
          orElse: () => lessons.last,
        );

        if (inProgressOrAvailable.status != LessonStatus.completed) {
          activeUnit = unit;
          activeUnitLessons = lessons;
          activeLesson = inProgressOrAvailable;
          break;
        } else {
          activeUnit = unit;
          activeUnitLessons = lessons;
          activeLesson = lessons.last;
        }
      }
    }

    if (activeUnitLessons == null || activeLesson == null) {
      final lessonsAsync = ref.watch(unitLessonsProvider(activeUnit.id));
      if (lessonsAsync.hasValue) {
        final lessons = lessonsAsync.requireValue;
        if (lessons.isEmpty) return const SizedBox.shrink();
        final lesson = lessons.firstWhere(
          (l) =>
              l.status == LessonStatus.inProgress ||
              l.status == LessonStatus.available,
          orElse: () => lessons.first,
        );
        final completedCount = lessons
            .where((l) => l.status == LessonStatus.completed)
            .length;
        final progressRatio = lessons.isNotEmpty
            ? completedCount / lessons.length
            : 0.0;
        return _buildCardUI(
          context,
          ref,
          activeUnit,
          lesson,
          lessons,
          progressRatio,
        );
      }
      return lessonsAsync.when(
        skipLoadingOnReload: true,
        skipLoadingOnRefresh: true,
        data: (lessons) {
          if (lessons.isEmpty) return const SizedBox.shrink();
          final lesson = lessons.firstWhere(
            (l) =>
                l.status == LessonStatus.inProgress ||
                l.status == LessonStatus.available,
            orElse: () => lessons.first,
          );
          final completedCount = lessons
              .where((l) => l.status == LessonStatus.completed)
              .length;
          final progressRatio = lessons.isNotEmpty
              ? completedCount / lessons.length
              : 0.0;
          return _buildCardUI(
            context,
            ref,
            activeUnit,
            lesson,
            lessons,
            progressRatio,
          );
        },
        loading: () => _buildLoadingCard(),
        error: (err, stack) => const SizedBox.shrink(),
      );
    }

    final completedCount = activeUnitLessons
        .where((l) => l.status == LessonStatus.completed)
        .length;
    final progressRatio = activeUnitLessons.isNotEmpty
        ? completedCount / activeUnitLessons.length
        : 0.0;

    return _buildCardUI(
      context,
      ref,
      activeUnit,
      activeLesson,
      activeUnitLessons,
      progressRatio,
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      height: 140,
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: const Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            LumadSkeleton(width: 120, height: 12, borderRadius: 4),
            SizedBox(height: 12),
            LumadSkeleton(width: double.infinity, height: 20, borderRadius: 6),
            SizedBox(height: 12),
            LumadSkeleton(width: 160, height: 12, borderRadius: 4),
          ],
        ),
      ),
    );
  }

  Widget _buildCardUI(
    BuildContext context,
    WidgetRef ref,
    LearningUnitModel activeUnit,
    LessonModel activeLesson,
    List<LessonModel> lessons,
    double progressRatio,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: cardBorder,
        boxShadow: [cardShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  activeUnit.title.toUpperCase(),
                  style: AppTypography.labelBold.copyWith(
                    color: AppColors.gold400,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.gold500,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                ),
                child: Text(
                  'Lesson ${activeLesson.lessonOrder} of ${lessons.length}',
                  style: AppTypography.labelBold.copyWith(
                    color: AppColors.forest900,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            activeLesson.title,
            style: AppTypography.h2.copyWith(color: Colors.white, fontSize: 20),
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progressRatio,
              backgroundColor: isCustomActive
                  ? const Color(0xFF5C0E1E)
                  : AppColors.forest700,
              color: AppColors.gold500,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          BrandButton(
            text: RegionalStrings.get(
              ref.watch(localizationProvider),
              'continueLesson',
            ),
            icon: Icons.play_arrow_rounded,
            type: BrandButtonType.gold,
            onPressed: () {
              final user = ref.read(authStateProvider).value;
              final isGuest = user == null || user.id == 'guest';
              final isFirstLesson = activeLesson.id == 'lesson_1_1';

              if (isGuest && !isFirstLesson) {
                HapticFeedback.mediumImpact();
                showGuestLockDialog(
                  context,
                  title: 'Lesson Locked for Guests',
                  message: 'Guests can explore Lesson 1 for free! Sign in or register to unlock the full curriculum, save progress, and earn XP.',
                );
                return;
              }

              context.push('/lesson/${activeLesson.id}');
            },
          ),
        ],
      ),
    );
  }
}
