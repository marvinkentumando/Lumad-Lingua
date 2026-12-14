import 'package:firebase_auth/firebase_auth.dart';

import '../models/learning_unit_model.dart';
import '../models/lesson_model.dart';
import '../models/activity_model.dart';
import '../models/progress_model.dart';
import '../services/firestore_service.dart';
import '../services/local_cache_service.dart';
import '../services/offline_sync_service.dart';
import 'lesson_repository.dart';

class FirestoreLessonRepository implements LessonRepository {
  final FirestoreService _firestoreService;

  FirestoreLessonRepository({FirestoreService? firestoreService})
    : _firestoreService = firestoreService ?? FirestoreService();

  @override
  Future<List<LearningUnitModel>> getUnits({
    String? userId,
    UserProgressModel? userProgress,
  }) async {
    return await _firestoreService.getUnits(
      userId: userId,
      userProgress: userProgress,
    );
  }

  @override
  Future<List<LessonModel>> getLessonsForUnit(
    String unitId, {
    String? userId,
    UserProgressModel? userProgress,
  }) async {
    return await _firestoreService.getLessonsForUnit(
      unitId,
      userId: userId,
      userProgress: userProgress,
    );
  }

  @override
  Future<List<ActivityModel>> getActivitiesForLesson(String lessonId) async {
    return await _firestoreService.getActivitiesForLesson(lessonId);
  }

  @override
  Future<void> updateLessonProgress(
    String lessonId,
    int starsEarned, {
    int xpEarned = 50,
    String? userId,
  }) async {
    final uid = (userId != null && userId.isNotEmpty)
        ? userId
        : FirebaseAuth.instance.currentUser?.uid;

    final targetUserId = (uid != null && uid.isNotEmpty) ? uid : 'guest';

    if (targetUserId == 'guest') {
      // Guest users cannot write progress to Firestore, but must save locally to cache!
      final cacheService = LocalCacheService();
      final cachedJson = cacheService.getCachedJson('progress_guest');
      final currentProgress = cachedJson != null
          ? UserProgressModel.fromJson(cachedJson)
          : UserProgressModel(userId: 'guest');
      final updatedCompletedIds = List<String>.from(currentProgress.completedLessonIds);
      if (!updatedCompletedIds.contains(lessonId)) {
        updatedCompletedIds.add(lessonId);
      }
      final updatedStars = Map<String, int>.from(currentProgress.lessonStars);
      final existingStars = updatedStars[lessonId] ?? 0;
      if (starsEarned > existingStars) {
        updatedStars[lessonId] = starsEarned;
      }
      final updatedProgress = currentProgress.copyWith(
        userId: 'guest',
        completedLessonIds: updatedCompletedIds,
        lessonStars: updatedStars,
        totalLessonsCompleted: updatedCompletedIds.length,
      );
      await cacheService.cacheJson('progress_guest', updatedProgress.toJson());
      await OfflineSyncService().cacheLessonProgress(lessonId, starsEarned);
      return;
    }

    await _firestoreService.updateLessonProgress(
      targetUserId,
      lessonId,
      starsEarned,
      xpEarned: xpEarned,
    );
  }

  @override
  Stream<List<LearningUnitModel>> watchUnits({
    String? userId,
    UserProgressModel? userProgress,
  }) {
    return _firestoreService.watchUnits(
      userId: userId,
      userProgress: userProgress,
    );
  }

  @override
  Stream<List<LessonModel>> watchLessonsForUnit(
    String unitId, {
    String? userId,
    UserProgressModel? userProgress,
  }) {
    return _firestoreService.watchLessonsForUnit(
      unitId,
      userId: userId,
      userProgress: userProgress,
    );
  }

  @override
  Stream<List<ActivityModel>> watchActivitiesForLesson(String lessonId) {
    return _firestoreService.watchActivitiesForLesson(lessonId);
  }
}
