import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/vocabulary_model.dart';
import '../models/lesson_model.dart';
import '../models/route_args.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/email_verification_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/learning/learning_path_screen.dart';
import '../screens/learning/unit_details_screen.dart';
import '../screens/learning/lesson_study_screen.dart';
import '../screens/learning/lesson_screen.dart';
import '../screens/learning/lesson_result_screen.dart';
import '../screens/learning/flashcard_warmup_screen.dart';
import '../screens/learning/daily_flashcards_screen.dart';
import '../screens/dictionary/dictionary_screen.dart';
import '../screens/dictionary/word_details_screen.dart';
import '../screens/pronunciation/pronunciation_screen.dart';
import '../screens/sentiment/sentiment_screen.dart';
import '../screens/sentiment/sentiment_quiz_screen.dart';
import '../screens/achievements/achievements_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/settings_screen.dart';
import '../screens/profile/change_password_screen.dart';
import '../screens/profile/notification_screen.dart';
import '../screens/classroom/classroom_dashboard_screen.dart';
import '../screens/gamification/streak_dashboard_screen.dart';
import '../screens/gamification/xp_dashboard_screen.dart';
import '../screens/shop/shop_screen.dart';
import '../screens/leaderboard/leaderboard_screen.dart';
import '../screens/arena/duel_lobby_screen.dart';
import '../screens/arena/duel_battle_screen.dart';
import '../widgets/common/app_bottom_navigation.dart';
import '../services/local_cache_service.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

bool _isUserLoggedIn() {
  if (FirebaseAuth.instance.currentUser != null) return true;
  final cachedUser = LocalCacheService().getCachedJson('current_user');
  return cachedUser != null &&
      cachedUser.isNotEmpty &&
      cachedUser['id'] != null &&
      (cachedUser['id'] as String).isNotEmpty &&
      cachedUser['id'] != 'guest';
}

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  redirect: (context, state) {
    final user = FirebaseAuth.instance.currentUser;
    final location = state.matchedLocation;

    if (user != null && !user.emailVerified) {
      if (location != '/email-verification') {
        return '/email-verification';
      }
    }

    if (location == '/email-verification' && (user == null || user.emailVerified)) {
      return '/home';
    }

    return null;
  },
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: '/email-verification',
      builder: (context, state) => const EmailVerificationScreen(),
    ),
    GoRoute(
      path: '/settings',
      redirect: (context, state) {
        if (!_isUserLoggedIn()) return '/login';
        return null;
      },
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/change-password',
      redirect: (context, state) {
        if (!_isUserLoggedIn()) return '/login';
        return null;
      },
      builder: (context, state) => const ChangePasswordScreen(),
    ),
    GoRoute(
      path: '/notifications',
      redirect: (context, state) {
        if (!_isUserLoggedIn()) return '/login';
        return null;
      },
      builder: (context, state) => const NotificationScreen(),
    ),
    GoRoute(
      path: '/unit/:id',
      builder: (context, state) =>
          UnitDetailsScreen(unitId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/lesson/:id',
      redirect: (context, state) {
        final lessonId = state.pathParameters['id'] ?? '';
        final cachedUser = LocalCacheService().getCachedJson('current_user');
        final isGuest = cachedUser != null && cachedUser['id'] == 'guest';
        if (isGuest && lessonId != 'lesson_1_1' && lessonId != 'boss_streak_revival') {
          return '/home';
        }
        return null;
      },
      builder: (context, state) =>
          LessonStudyScreen(lessonId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/lesson/:id/drills',
      redirect: (context, state) {
        final lessonId = state.pathParameters['id'] ?? '';
        final cachedUser = LocalCacheService().getCachedJson('current_user');
        final isGuest = cachedUser != null && cachedUser['id'] == 'guest';
        if (isGuest && lessonId != 'lesson_1_1' && lessonId != 'boss_streak_revival') {
          return '/home';
        }
        return null;
      },
      builder: (context, state) =>
          LessonScreen(lessonId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/streak-boss-revival',
      builder: (context, state) =>
          const LessonScreen(lessonId: 'boss_streak_revival'),
    ),
    GoRoute(
      path: '/lesson-warmup',
      builder: (context, state) {
        final lesson = state.extra as LessonModel?;
        if (lesson == null) {
          return const LearningPathScreen();
        }
        return FlashcardWarmupScreen(lesson: lesson);
      },
    ),
    GoRoute(
      path: '/daily-flashcards',
      builder: (context, state) => const DailyFlashcardsScreen(),
    ),
    GoRoute(
      path: '/lesson-result',
      builder: (context, state) {
        final args = state.extra is LessonResultArgs
            ? state.extra as LessonResultArgs
            : LessonResultArgs.fromMap(
                state.extra is Map<String, dynamic>
                    ? state.extra as Map<String, dynamic>
                    : null,
              );
        return LessonResultScreen(args: args);
      },
    ),
    GoRoute(
      path: '/dictionary/details',
      builder: (context, state) {
        if (state.extra is WordDetailsArgs) {
          final args = state.extra as WordDetailsArgs;
          return WordDetailsScreen(
            vocabulary: args.vocabulary,
            wordList: args.wordList,
            initialIndex: args.initialIndex,
          );
        }
        final vocab = state.extra is VocabularyModel
            ? state.extra as VocabularyModel
            : null;
        if (vocab == null) {
          return const DictionaryScreen();
        }
        return WordDetailsScreen(vocabulary: vocab);
      },
    ),
    GoRoute(
      path: '/pronunciation',
      builder: (context, state) => const PronunciationScreen(),
    ),
    GoRoute(
      path: '/sentiment',
      builder: (context, state) => const SentimentScreen(),
    ),
    GoRoute(
      path: '/sentiment-quiz',
      builder: (context, state) => const SentimentQuizScreen(),
    ),
    GoRoute(
      path: '/achievements',
      builder: (context, state) => const AchievementsScreen(),
    ),
    GoRoute(
      path: '/classroom/dashboard',
      redirect: (context, state) {
        if (!_isUserLoggedIn()) return '/login';
        return null;
      },
      builder: (context, state) {
        final args = state.extra is ClassroomDashboardArgs
            ? state.extra as ClassroomDashboardArgs
            : ClassroomDashboardArgs.fromMap(
                state.extra is Map<String, dynamic>
                    ? state.extra as Map<String, dynamic>
                    : null,
              );
        return ClassroomDashboardScreen(
          classId: args.classId,
          classroomData: args.classroomData,
          args: args,
        );
      },
    ),
    GoRoute(
      path: '/streak',
      builder: (context, state) => const StreakDashboardScreen(),
    ),
    GoRoute(
      path: '/xp',
      builder: (context, state) => const XpDashboardScreen(),
    ),
    GoRoute(path: '/shop', builder: (context, state) => const ShopScreen()),
    GoRoute(
      path: '/leaderboard',
      builder: (context, state) => const LeaderboardScreen(),
    ),
    GoRoute(
      path: '/arena',
      builder: (context, state) => const DuelLobbyScreen(),
    ),
    GoRoute(
      path: '/arena/battle',
      redirect: (context, state) {
        if (!_isUserLoggedIn()) return '/login';
        return null;
      },
      builder: (context, state) {
        final args = state.extra is DuelBattleArgs
            ? state.extra as DuelBattleArgs
            : DuelBattleArgs.fromMap(
                state.extra is Map<String, dynamic>
                    ? state.extra as Map<String, dynamic>
                    : null,
              );
        return DuelBattleScreen(sessionId: args.sessionId, args: args);
      },
    ),

    // Bottom Navigation Shell
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return AppBottomNavigation(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/learn',
              builder: (context, state) => const LearningPathScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dictionary',
              builder: (context, state) => const DictionaryScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
