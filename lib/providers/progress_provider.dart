import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/progress_model.dart';
import '../models/achievement_model.dart';
import '../repositories/progress_repository.dart';
import '../repositories/firestore_progress_repository.dart';
import 'auth_provider.dart';

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return FirestoreProgressRepository();
});

final userProgressProvider = FutureProvider<UserProgressModel>((ref) async {
  final notifierVal = ref.watch(userProgressNotifierProvider).value;
  if (notifierVal != null) return notifierVal;
  final repo = ref.watch(progressRepositoryProvider);
  final user = ref.watch(authStateProvider).value;
  final userId = user?.id ?? 'guest';
  return repo.getUserProgress(userId);
});

class ProgressNotifier extends AsyncNotifier<UserProgressModel> {
  late final ProgressRepository _repository;

  @override
  Future<UserProgressModel> build() async {
    _repository = ref.watch(progressRepositoryProvider);
    final user = ref.watch(authStateProvider).value;
    final userId = user?.id ?? 'guest';
    return _repository.getUserProgress(userId);
  }

  Future<void> completeLessonOptimistic(String lessonId, int starsEarned) async {
    final user = ref.read(authStateProvider).value;
    final userId = user?.id ?? 'guest';
    final current = state.value ?? UserProgressModel(userId: userId);
    final completed = List<String>.from(current.completedLessonIds);
    if (!completed.contains(lessonId)) {
      completed.add(lessonId);
    }
    final stars = Map<String, int>.from(current.lessonStars);
    final existing = stars[lessonId] ?? 0;
    if (starsEarned > existing) {
      stars[lessonId] = starsEarned;
    }
    final updated = current.copyWith(
      userId: userId,
      completedLessonIds: completed,
      lessonStars: stars,
      totalLessonsCompleted: completed.length,
    );
    state = AsyncValue.data(updated);
    await _repository.updateUserProgress(userId, updated);
    Future.microtask(() {
      ref.invalidate(achievementsProvider);
      ref.invalidate(userProgressProvider);
    });
  }

  Future<void> incrementDictionarySearch() async {
    final current = state.value;
    if (current == null) return;
    final updated = current.copyWith(
      totalDictionarySearches: current.totalDictionarySearches + 1,
    );
    state = AsyncValue.data(updated);
    final user = ref.read(authStateProvider).value;
    if (user != null) {
      await _repository.updateUserProgress(user.id, updated);
      Future.microtask(() {
        ref.invalidate(achievementsProvider);
        ref.invalidate(userProgressProvider);
      });
    }
  }

  Future<void> incrementPronunciationPractice() async {
    final current = state.value;
    if (current == null) return;
    final updated = current.copyWith(
      totalPronunciationsPracticed: current.totalPronunciationsPracticed + 1,
    );
    state = AsyncValue.data(updated);
    final user = ref.read(authStateProvider).value;
    if (user != null) {
      await _repository.updateUserProgress(user.id, updated);
      Future.microtask(() {
        ref.invalidate(achievementsProvider);
        ref.invalidate(userProgressProvider);
      });
    }
  }

  Future<void> incrementDuelWon() async {
    final current = state.value;
    if (current == null) return;
    final updated = current.copyWith(totalDuelsWon: current.totalDuelsWon + 1);
    state = AsyncValue.data(updated);
    final user = ref.read(authStateProvider).value;
    if (user != null) {
      await _repository.updateUserProgress(user.id, updated);
      Future.microtask(() {
        ref.invalidate(achievementsProvider);
        ref.invalidate(userProgressProvider);
      });
    }
  }
}

final userProgressNotifierProvider =
    AsyncNotifierProvider<ProgressNotifier, UserProgressModel>(() {
      return ProgressNotifier();
    });

final achievementsProvider = FutureProvider<List<AchievementModel>>((
  ref,
) async {
  final repo = ref.watch(progressRepositoryProvider);
  final user = ref.watch(authStateProvider).value;
  final userProgress = ref.watch(userProgressProvider).value;
  final userId = user?.id ?? 'guest';
  final baseList = await repo.getAchievements(userId);

  if (user == null) {
    return baseList;
  }

  // Calculate live dynamic achievement progress ratios based on user state and criteriaType
  return baseList.map((ach) {
    int currentValue = 0;

    switch (ach.criteriaType) {
      case 'streak':
        currentValue = user.streakDays;
        break;
      case 'pronunciation':
        currentValue = userProgress?.totalPronunciationsPracticed ?? 0;
        break;
      case 'dictionary':
        currentValue = userProgress?.totalDictionarySearches ?? 0;
        break;
      case 'crystal':
        currentValue = user.crystals;
        break;
      case 'lesson':
        currentValue = userProgress?.totalLessonsCompleted ?? 0;
        break;
      case 'classroom':
        currentValue = user.inventory.contains('classroom_joined') ? 1 : 0;
        break;
      case 'duel':
        currentValue = userProgress?.totalDuelsWon ?? 0;
        break;
      case 'night':
        currentValue =
            user.inventory.contains('night_owl_unlocked') || ach.isUnlocked
                ? 1
                : 0;
        break;
      case 'xp':
      default:
        currentValue = user.totalXp;
        break;
    }

    final target = ach.targetValue > 0 ? ach.targetValue : 1;
    final ratio = (currentValue / target).clamp(0.0, 1.0);
    final unlocked = currentValue >= target || ach.isUnlocked;

    return ach.copyWith(
      isUnlocked: unlocked,
      progressRatio: unlocked ? 1.0 : ratio,
      unlockedAt: unlocked && ach.unlockedAt == null
          ? DateTime.now()
          : ach.unlockedAt,
    );
  }).toList();
});
