import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/activity_model.dart';
import '../repositories/lesson_repository.dart';
import 'lesson_provider.dart';
import 'auth_provider.dart';
import 'hearts_provider.dart';
import 'progress_provider.dart';

class LessonSessionState {
  final String lessonId;
  final List<ActivityModel> activities;
  final List<ActivityModel> missedActivities;
  final int currentIndex;
  final int score;
  final bool isFinished;
  final bool isReviewMode;
  final int earnedXp;
  final int stars;
  final int hearts;

  const LessonSessionState({
    required this.lessonId,
    required this.activities,
    this.missedActivities = const [],
    this.currentIndex = 0,
    this.score = 0,
    this.isFinished = false,
    this.isReviewMode = false,
    this.earnedXp = 0,
    this.stars = 0,
    this.hearts = 5,
  });

  ActivityModel? get currentActivity =>
      currentIndex < activities.length ? activities[currentIndex] : null;

  LessonSessionState copyWith({
    List<ActivityModel>? activities,
    List<ActivityModel>? missedActivities,
    int? currentIndex,
    int? score,
    bool? isFinished,
    bool? isReviewMode,
    int? earnedXp,
    int? stars,
    int? hearts,
  }) {
    return LessonSessionState(
      lessonId: lessonId,
      activities: activities ?? this.activities,
      missedActivities: missedActivities ?? this.missedActivities,
      currentIndex: currentIndex ?? this.currentIndex,
      score: score ?? this.score,
      isFinished: isFinished ?? this.isFinished,
      isReviewMode: isReviewMode ?? this.isReviewMode,
      earnedXp: earnedXp ?? this.earnedXp,
      stars: stars ?? this.stars,
      hearts: hearts ?? this.hearts,
    );
  }
}

class LessonSessionNotifier extends AsyncNotifier<LessonSessionState> {
  late final LessonRepository _repository;

  @override
  Future<LessonSessionState> build() async {
    _repository = ref.watch(lessonRepositoryProvider);
    return const LessonSessionState(lessonId: '', activities: []);
  }

  Future<int> _calculatePersistentHearts() async {
    return ref.read(heartsProvider.notifier).calculatePersistentHearts();
  }

  Future<void> _savePersistentHearts(int count) async {
    await ref.read(heartsProvider.notifier).saveHearts(count);
  }

  Future<void> startLesson(String lessonId) async {
    state = const AsyncValue.loading();
    try {
      final rawActivities = await _repository.getActivitiesForLesson(lessonId);
      final activities = List<ActivityModel>.from(rawActivities);
      // Ensure pronunciation practice comes last (as the final part)
      activities.sort((a, b) {
        if (a.type == ActivityType.pronunciationPractice) return 1;
        if (b.type == ActivityType.pronunciationPractice) return -1;
        return 0;
      });

      final initialHearts = await _calculatePersistentHearts();

      state = AsyncValue.data(
        LessonSessionState(
          lessonId: lessonId,
          activities: activities,
          hearts: initialHearts,
        ),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  void refillHearts() async {
    if (state.value != null) {
      await _savePersistentHearts(5);
      state = AsyncValue.data(state.value!.copyWith(hearts: 5));
    }
  }

  Future<void> answerCurrentActivity(bool isCorrect, int activityXp) async {
    if (state.value == null) return;
    final session = state.value!;
    final user = ref.read(authStateProvider).value;
    final hasUnlimitedHearts =
        user != null && user.inventory.contains('powerup_unlimited_hearts');

    final newScore = session.score + (isCorrect ? 1 : 0);
    int newHearts = session.hearts;

    final newMissed = List<ActivityModel>.from(session.missedActivities);

    if (!session.isReviewMode) {
      if (!isCorrect) {
        newHearts = hasUnlimitedHearts ? 5 : (session.hearts - 1).clamp(0, 5);
        if (session.currentActivity != null &&
            !newMissed.contains(session.currentActivity)) {
          newMissed.add(session.currentActivity!);
        }
      }
    } else {
      if (isCorrect && session.currentActivity != null) {
        newMissed.removeWhere((a) => a.id == session.currentActivity!.id);
      }
    }

    await _savePersistentHearts(newHearts);

    final nextIndex = session.currentIndex + 1;

    if (newHearts == 0) {
      state = AsyncValue.data(session.copyWith(hearts: 0));
      return;
    }

    if (nextIndex >= session.activities.length) {
      // If main session finished and there are missed activities, enter Review Mode!
      if (!session.isReviewMode && newMissed.isNotEmpty) {
        state = AsyncValue.data(
          session.copyWith(
            activities: newMissed,
            missedActivities: newMissed,
            currentIndex: 0,
            isReviewMode: true,
            score: newScore,
            hearts: newHearts,
          ),
        );
        return;
      }

      final total = session.activities.length;
      final percentage = total > 0 ? (newScore / total) * 100 : 0;
      int stars = 1;
      if (percentage >= 90) {
        stars = 3;
      } else if (percentage >= 75) {
        stars = 2;
      }

      final earnedXp = newScore * 10 + 30;

      // Optimistically update local progress state immediately for instant UI feedback
      await ref
          .read(userProgressNotifierProvider.notifier)
          .completeLessonOptimistic(session.lessonId, stars);

      // Immediately set finished state so UI navigates to results without waiting for network
      state = AsyncValue.data(
        session.copyWith(
          currentIndex: nextIndex,
          score: newScore,
          isFinished: true,
          earnedXp: earnedXp,
          stars: stars,
          hearts: newHearts,
          missedActivities: newMissed,
        ),
      );

      // Persist lesson progress and total XP in Firestore transaction asynchronously (non-blocking)
      try {
        await _repository.updateLessonProgress(
          session.lessonId,
          stars,
          xpEarned: earnedXp,
          userId: user?.id,
        );

        // Invalidate stream providers to immediately unlock the next lesson in the Learning Path UI
        ref.invalidate(userProgressProvider);
        ref.invalidate(unitsProvider);
        ref.invalidate(unitLessonsProvider);
      } catch (e) {
        // Log background save error safely without blocking result navigation
      }
    } else {
      state = AsyncValue.data(
        session.copyWith(
          currentIndex: nextIndex,
          score: newScore,
          hearts: newHearts,
          missedActivities: newMissed,
        ),
      );
    }
  }
}

final lessonSessionProvider =
    AsyncNotifierProvider<LessonSessionNotifier, LessonSessionState>(() {
      return LessonSessionNotifier();
    });
