import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/app_config.dart';
import '../models/user_model.dart';
import '../models/learning_unit_model.dart';
import '../models/lesson_model.dart';
import '../models/activity_model.dart';
import '../models/progress_model.dart';
import '../models/achievement_model.dart';
import '../models/vocabulary_model.dart';
import '../data/mock_vocabulary.dart';
import '../data/mock_achievements.dart';
import '../data/mock_lessons.dart';
import 'offline_sync_service.dart';
import 'local_cache_service.dart';

class FirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Collection References
  CollectionReference<Map<String, dynamic>> get _usersCol =>
      _firestore.collection('users');
  CollectionReference<Map<String, dynamic>> get _unitsCol =>
      _firestore.collection('learning_units');
  CollectionReference<Map<String, dynamic>> get _lessonsCol =>
      _firestore.collection('lessons');
  CollectionReference<Map<String, dynamic>> get _activitiesCol =>
      _firestore.collection('learning_activities');
  CollectionReference<Map<String, dynamic>> get _progressCol =>
      _firestore.collection('user_progress');
  CollectionReference<Map<String, dynamic>> get _vocabularyCol =>
      _firestore.collection('vocabulary');

  // --- Users ---
  Future<UserModel?> getUser(String userId) async {
    try {
      final doc = await _usersCol.doc(userId).get();
      if (!doc.exists || doc.data() == null) return null;
      final data = doc.data()!;
      data['id'] = userId;
      return UserModel.fromJson(data);
    } catch (e) {
      debugPrint('Error fetching user $userId: $e');
      return null;
    }
  }

  Future<void> saveUser(UserModel user) async {
    try {
      await _usersCol.doc(user.id).set(user.toJson(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving user ${user.id}: $e');
    }
  }

  /// Shared helper to evaluate unit unlock status consistently (M7 fix)
  Future<bool> _isUnitUnlocked(
    LearningUnitModel unit,
    List<LearningUnitModel> allUnits,
    String? userId, {
    UserProgressModel? userProgress,
  }) async {
    if (unit.unitNumber == 1) return true;
    final index = allUnits.indexOf(unit);
    if (index <= 0) return true;
    final prevUnit = allUnits[index - 1];
    final prevLessons = await getLessonsForUnitInternal(
      prevUnit.id,
      userId: userId,
      userProgress: userProgress,
    );
    return prevLessons.isNotEmpty &&
        prevLessons.every((l) => l.status == LessonStatus.completed);
  }

  // --- Units & Lessons (Directly from Firebase with local/offline fallback) ---
  Future<List<LearningUnitModel>> getUnits({
    String? userId,
    UserProgressModel? userProgress,
  }) async {
    List<LearningUnitModel> units = [];
    final cached = LocalCacheService().getCachedJsonList('cached_units');
    if (cached != null && cached.isNotEmpty) {
      units = cached.map((j) => LearningUnitModel.fromJson(j)).toList();
    } else {
      try {
        final snapshot = await _unitsCol.get();
        units = snapshot.docs
            .map((d) => LearningUnitModel.fromJson(d.data(), documentId: d.id))
            .toList();
        if (units.isNotEmpty) {
          await LocalCacheService().cacheJsonList(
            'cached_units',
            units.map((u) => u.toJson()).toList(),
          );
        }
      } catch (e) {
        debugPrint(
          'Error fetching units from Firestore: $e. Falling back to local cache/mock units.',
        );
      }

      if (units.isEmpty) {
        units = List.from(mockUnits);
      }
    }

    units.sort((a, b) => a.unitNumber.compareTo(b.unitNumber));

    if (userId == null || userId.isEmpty) {
      return units
          .map((u) => u.copyWith(isUnlocked: u.unitNumber == 1))
          .toList();
    }

    final progress = userProgress ?? await getUserProgress(userId);
    List<LearningUnitModel> evaluated = [];
    for (final unit in units) {
      final unlocked = await _isUnitUnlocked(
        unit,
        units,
        userId,
        userProgress: progress,
      );
      evaluated.add(unit.copyWith(isUnlocked: unlocked));
    }
    return evaluated;
  }

  Future<List<LessonModel>> getLessonsForUnitInternal(
    String unitId, {
    String? userId,
    UserProgressModel? userProgress,
  }) async {
    List<LessonModel> baseLessons = [];
    final cached = LocalCacheService().getCachedJsonList(
      'cached_lessons_$unitId',
    );
    if (cached != null && cached.isNotEmpty) {
      baseLessons = cached.map((j) => LessonModel.fromJson(j)).toList();
    } else {
      try {
        final unitIdClean = unitId.replaceAll('unit_', '');
        final possibleUnitIds = {
          unitId,
          unitId.toLowerCase(),
          'unit_$unitIdClean',
          unitIdClean,
        }.toList();

        final snapshot = await _lessonsCol
            .where('unitId', whereIn: possibleUnitIds)
            .get();
        baseLessons = snapshot.docs
            .map((d) => LessonModel.fromJson(d.data(), documentId: d.id))
            .toList();

        if (baseLessons.isNotEmpty) {
          await LocalCacheService().cacheJsonList(
            'cached_lessons_$unitId',
            baseLessons.map((l) => l.toJson()).toList(),
          );
        }
      } catch (e) {
        debugPrint(
          'Error fetching lessons for unit $unitId from Firestore: $e. Falling back to local cache/mock lessons.',
        );
      }

      if (baseLessons.isEmpty) {
        baseLessons = mockLessons
            .where(
              (l) =>
                  l.unitId == unitId ||
                  l.unitId.toLowerCase() == unitId.toLowerCase() ||
                  l.unitId.replaceAll('unit_', '') ==
                      unitId.replaceAll('unit_', ''),
            )
            .toList();
      }
    }

    // Sort by lessonOrder in-memory
    baseLessons.sort((a, b) => a.lessonOrder.compareTo(b.lessonOrder));

    if (userId == null || userId.isEmpty) {
      return baseLessons.map((lesson) {
        final lessonIndex = baseLessons.indexOf(lesson);
        if (lessonIndex == 0) {
          return lesson.copyWith(status: LessonStatus.available);
        }
        return lesson.copyWith(status: LessonStatus.locked);
      }).toList();
    }

    // Merge with user progress locally
    final progress = userProgress ?? await getUserProgress(userId);
    final completedIds = progress?.completedLessonIds ?? [];
    final lessonStars = progress?.lessonStars ?? {};

    return baseLessons.map((lesson) {
      final lessonIndex = baseLessons.indexOf(lesson);
      if (completedIds.contains(lesson.id)) {
        return lesson.copyWith(
          status: LessonStatus.completed,
          starsEarned: lessonStars[lesson.id] ?? 3,
        );
      } else if (lessonIndex == 0) {
        return lesson.copyWith(status: LessonStatus.available);
      } else {
        final prevLesson = baseLessons[lessonIndex - 1];
        if (completedIds.contains(prevLesson.id)) {
          return lesson.copyWith(status: LessonStatus.available);
        } else {
          return lesson.copyWith(status: LessonStatus.locked);
        }
      }
    }).toList();
  }

  Future<List<LessonModel>> getLessonsForUnit(
    String unitId, {
    String? userId,
    UserProgressModel? userProgress,
  }) async {
    if (userId != null && userId.isNotEmpty) {
      final units = await getUnits(userId: userId, userProgress: userProgress);
      final unit = units.firstWhere(
        (u) =>
            u.id == unitId ||
            u.unitNumber.toString() == unitId.replaceAll('unit_', ''),
        orElse: () => units.first,
      );
      if (!unit.isUnlocked) {
        final base = await getLessonsForUnitInternal(
          unitId,
          userId: userId,
          userProgress: userProgress,
        );
        return base
            .map((l) => l.copyWith(status: LessonStatus.locked))
            .toList();
      }
    }
    return await getLessonsForUnitInternal(
      unitId,
      userId: userId,
      userProgress: userProgress,
    );
  }

  Future<List<ActivityModel>> getActivitiesForLesson(String lessonId) async {
    List<ActivityModel> activities = [];
    if (lessonId == 'boss_streak_revival') {
      try {
        final snapshot = await _activitiesCol.limit(10).get();
        activities = snapshot.docs
            .map((d) => ActivityModel.fromJson(d.data(), documentId: d.id))
            .toList();
      } catch (e) {
        debugPrint('Error fetching boss revival activities: $e');
      }
      if (activities.isEmpty) {
        activities = List.from(mockLesson1Activities);
      }
      activities.shuffle();
      return activities.take(3).toList();
    }

    try {
      final snapshot = await _activitiesCol
          .where('lessonId', isEqualTo: lessonId)
          .get();
      activities = snapshot.docs
          .map((d) => ActivityModel.fromJson(d.data(), documentId: d.id))
          .toList();
      if (activities.isNotEmpty) {
        await LocalCacheService().cacheJsonList(
          'cached_activities_$lessonId',
          activities.map((a) => a.toJson()).toList(),
        );
      }
    } catch (e) {
      debugPrint('Error fetching activities for lesson $lessonId: $e');
    }

    if (activities.isEmpty) {
      final cached = LocalCacheService().getCachedJsonList(
        'cached_activities_$lessonId',
      );
      if (cached != null && cached.isNotEmpty) {
        activities = cached.map((j) => ActivityModel.fromJson(j)).toList();
      } else {
        activities = mockLesson1Activities
            .where(
              (a) =>
                  a.lessonId == lessonId ||
                  a.lessonId.toLowerCase() == lessonId.toLowerCase(),
            )
            .toList();
        if (activities.isEmpty) {
          activities = List.from(mockLesson1Activities);
        }
      }
    }

    return activities;
  }

  // --- Real-Time Streams for Units, Lessons, and Activities (.snapshots() with fallback) ---
  Stream<List<LearningUnitModel>> watchUnits({
    String? userId,
    UserProgressModel? userProgress,
  }) async* {
    final cachedUnits = await getUnits(
      userId: userId,
      userProgress: userProgress,
    );
    yield cachedUnits;

    try {
      yield* _unitsCol.orderBy('unitNumber').snapshots().asyncMap((
        snapshot,
      ) async {
        var units = snapshot.docs
            .map((d) => LearningUnitModel.fromJson(d.data(), documentId: d.id))
            .toList();

        if (userId == null || userId.isEmpty) {
          return units
              .map((u) => u.copyWith(isUnlocked: u.unitNumber == 1))
              .toList();
        }

        final evaluated = await Future.wait(
          units.map((unit) async {
            final unlocked = await _isUnitUnlocked(
              unit,
              units,
              userId,
              userProgress: userProgress,
            );
            return unit.copyWith(isUnlocked: unlocked);
          }),
        );

        return evaluated;
      });
    } catch (e) {
      final units = await getUnits(userId: userId, userProgress: userProgress);
      yield units;
    }
  }

  Stream<List<LessonModel>> watchLessonsForUnit(
    String unitId, {
    String? userId,
    UserProgressModel? userProgress,
  }) async* {
    final cachedLessons = await getLessonsForUnit(
      unitId,
      userId: userId,
      userProgress: userProgress,
    );
    yield cachedLessons;

    try {
      yield* _lessonsCol.snapshots().asyncMap((snapshot) async {
        return await getLessonsForUnit(
          unitId,
          userId: userId,
          userProgress: userProgress,
        );
      });
    } catch (e) {
      final lessons = await getLessonsForUnit(
        unitId,
        userId: userId,
        userProgress: userProgress,
      );
      yield lessons;
    }
  }

  Stream<List<ActivityModel>> watchActivitiesForLesson(String lessonId) {
    try {
      return _activitiesCol
          .where('lessonId', isEqualTo: lessonId)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((d) => ActivityModel.fromJson(d.data(), documentId: d.id))
                .toList();
          });
    } catch (_) {
      return Stream.fromFuture(getActivitiesForLesson(lessonId));
    }
  }

  /// Updates learner progress in `user_progress/{userId}` and XP in `users/{userId}` atomically via Firestore transaction
  Future<void> updateLessonProgress(
    String userId,
    String lessonId,
    int starsEarned, {
    int xpEarned = 50,
    int totalLessonsCount = 12,
  }) async {
    final validStars = starsEarned.clamp(1, 3);

    // Update local cache & offline db first for instant offline access & stream consistency
    try {
      final cacheService = LocalCacheService();
      final cachedJson = cacheService.getCachedJson('progress_$userId');
      final currentProgress = cachedJson != null
          ? UserProgressModel.fromJson(cachedJson)
          : UserProgressModel(userId: userId);
      final updatedCompletedIds = List<String>.from(
        currentProgress.completedLessonIds,
      );
      if (!updatedCompletedIds.contains(lessonId)) {
        updatedCompletedIds.add(lessonId);
      }
      final updatedStars = Map<String, int>.from(currentProgress.lessonStars);
      final existingStars = updatedStars[lessonId] ?? 0;
      if (validStars > existingStars) {
        updatedStars[lessonId] = validStars;
      }
      final updatedProgress = currentProgress.copyWith(
        userId: userId,
        completedLessonIds: updatedCompletedIds,
        lessonStars: updatedStars,
        totalLessonsCompleted: updatedCompletedIds.length,
      );
      await cacheService.cacheJson('progress_$userId', updatedProgress.toJson());
      await OfflineSyncService().cacheLessonProgress(lessonId, validStars);
    } catch (e) {
      debugPrint('Error writing to local progress cache: $e');
    }

    try {
      await _firestore.runTransaction((transaction) async {
        final progressDocRef = _progressCol.doc(userId);
        final userDocRef = _usersCol.doc(userId);

        final progressSnapshot = await transaction.get(progressDocRef);
        final userSnapshot = await transaction.get(userDocRef);

        final currentProgress =
            progressSnapshot.exists && progressSnapshot.data() != null
            ? UserProgressModel.fromJson(progressSnapshot.data()!)
            : UserProgressModel(userId: userId);

        final updatedCompletedIds = List<String>.from(
          currentProgress.completedLessonIds,
        );
        if (!updatedCompletedIds.contains(lessonId)) {
          updatedCompletedIds.add(lessonId);
        }

        final updatedStars = Map<String, int>.from(currentProgress.lessonStars);
        final existingStars = updatedStars[lessonId] ?? 0;
        if (validStars > existingStars) {
          updatedStars[lessonId] = validStars;
        }

        final totalCompleted = updatedCompletedIds.length;
        final overallMastery =
            ((totalCompleted /
                        (totalLessonsCount > 0 ? totalLessonsCount : 1)) *
                    100)
                .round()
                .clamp(0, 100);

        final updatedProgress = currentProgress.copyWith(
          userId: userId,
          completedLessonIds: updatedCompletedIds,
          lessonStars: updatedStars,
          totalLessonsCompleted: totalCompleted,
          overallMasteryPercentage: overallMastery.toDouble(),
        );

        transaction.set(
          progressDocRef,
          updatedProgress.toJson(),
          SetOptions(merge: true),
        );

        if (userSnapshot.exists && userSnapshot.data() != null) {
          final currentXp =
              (userSnapshot.data()!['totalXp'] as num?)?.toInt() ?? 0;
          final inventory = List<String>.from(
            userSnapshot.data()!['inventory'] ?? [],
          );
          final updates = <String, dynamic>{'totalXp': currentXp + xpEarned};
          if (DateTime.now().hour >= 21 &&
              !inventory.contains('night_owl_unlocked')) {
            inventory.add('night_owl_unlocked');
            updates['inventory'] = inventory;
          }
          transaction.update(userDocRef, updates);
        }
      });
    } catch (e) {
      // Queue offline if network fails
      await OfflineSyncService().queueAction('complete_lesson', {
        'userId': userId,
        'lessonId': lessonId,
        'starsEarned': validStars,
        'xpEarned': xpEarned,
      });
    }
  }

  Future<void> addXp(String userId, int xp) async {
    try {
      final userDoc = await _usersCol.doc(userId).get();
      if (userDoc.exists && userDoc.data() != null) {
        final currentXp = (userDoc.data()!['totalXp'] as num?)?.toInt() ?? 0;
        await _usersCol.doc(userId).update({'totalXp': currentXp + xp});
      }
    } catch (e) {
      await OfflineSyncService().queueAction('update_xp', {
        'userId': userId,
        'xp': xp,
      });
    }
  }

  Future<void> updateStreak(String userId, int streakDays) async {
    try {
      await _usersCol.doc(userId).update({'streakDays': streakDays});
    } catch (e) {
      await OfflineSyncService().queueAction('update_streak', {
        'userId': userId,
        'streakDays': streakDays,
      });
    }
  }

  // --- User Progress ---
  Future<UserProgressModel?> getUserProgress(String userId) async {
    try {
      final doc = await _progressCol.doc(userId).get();
      if (!doc.exists || doc.data() == null) return null;
      return UserProgressModel.fromJson(doc.data()!);
    } catch (e) {
      return null;
    }
  }

  Future<void> updateUserProgress(
    String userId,
    UserProgressModel progress,
  ) async {
    try {
      await _progressCol
          .doc(userId)
          .set(progress.toJson(), SetOptions(merge: true));
    } catch (_) {}
  }

  Stream<UserProgressModel?> watchUserProgress(String userId) {
    try {
      return _progressCol.doc(userId).snapshots().map((doc) {
        if (!doc.exists || doc.data() == null) return null;
        return UserProgressModel.fromJson(doc.data()!);
      });
    } catch (_) {
      return Stream.value(null);
    }
  }

  // --- Achievements ---
  Future<List<AchievementModel>> getAchievements([String? userId]) async {
    // Badge definitions and criteria logic are purely local and static
    return mockAchievementsList;
  }

  Stream<List<AchievementModel>> watchAchievements() {
    return Stream.value(mockAchievementsList);
  }

  // --- Vocabulary ---
  Future<List<VocabularyModel>> getVocabulary({
    bool forceRefresh = false,
  }) async {
    try {
      if (!forceRefresh) {
        final cached = LocalCacheService().getCachedJsonList('vocabulary');
        if (cached != null && cached.isNotEmpty) {
          return cached.map((json) => VocabularyModel.fromJson(json)).toList();
        }
      }

      final snapshot = await _vocabularyCol.get();
      if (snapshot.docs.isNotEmpty) {
        final list = snapshot.docs.map((d) {
          final data = Map<String, dynamic>.from(d.data());
          data['id'] = d.id;
          return VocabularyModel.fromJson(data);
        }).toList();

        await LocalCacheService().cacheJsonList(
          'vocabulary',
          list.map((w) => w.toJson()).toList(),
        );
        return list;
      }
      return AppConfig.isMockBackend ? mockVocabularyList : [];
    } catch (e) {
      debugPrint('Firestore getVocabulary error: $e');
      final cached = LocalCacheService().getCachedJsonList('vocabulary');
      if (cached != null && cached.isNotEmpty) {
        return cached.map((json) => VocabularyModel.fromJson(json)).toList();
      }
      return AppConfig.isMockBackend ? mockVocabularyList : [];
    }
  }

  Future<List<VocabularyModel>> searchVocabulary(String query) async {
    try {
      final list = await getVocabulary();
      if (query.isEmpty) return list;
      final q = query.toLowerCase();
      return list
          .where(
            (w) =>
                w.headword.toLowerCase().contains(q) ||
                w.translation.toLowerCase().contains(q),
          )
          .toList();
    } catch (e) {
      debugPrint('Firestore searchVocabulary error: $e');
      final cached = LocalCacheService().getCachedJsonList('vocabulary');
      var list = (cached != null && cached.isNotEmpty)
          ? cached.map((json) => VocabularyModel.fromJson(json)).toList()
          : (AppConfig.isMockBackend
                ? mockVocabularyList
                : <VocabularyModel>[]);
      if (query.isEmpty) return list;
      final q = query.toLowerCase();
      return list
          .where(
            (w) =>
                w.headword.toLowerCase().contains(q) ||
                w.translation.toLowerCase().contains(q),
          )
          .toList();
    }
  }

  Stream<List<VocabularyModel>> watchLessonsVocabulary() {
    try {
      return _vocabularyCol.snapshots().map((snapshot) {
        return snapshot.docs.map((d) {
          final data = Map<String, dynamic>.from(d.data());
          data['id'] = d.id;
          return VocabularyModel.fromJson(data);
        }).toList();
      });
    } catch (_) {
      return Stream.value(AppConfig.isMockBackend ? mockVocabularyList : []);
    }
  }

  Future<VocabularyModel?> getWordById(String id) async {
    try {
      final doc = await _vocabularyCol.doc(id).get();
      if (!doc.exists || doc.data() == null) return null;
      final data = Map<String, dynamic>.from(doc.data()!);
      data['id'] = doc.id;
      return VocabularyModel.fromJson(data);
    } catch (e) {
      debugPrint('Firestore getWordById error: $e');
      return null;
    }
  }

  Future<void> recordShopPurchase(
    String userId,
    String itemId,
    int cost,
  ) async {
    try {
      await _usersCol.doc(userId).update({
        'crystals': FieldValue.increment(-cost),
        'inventory': FieldValue.arrayUnion([itemId]),
      });
    } catch (e) {
      debugPrint('Firestore recordShopPurchase error: $e');
    }
  }

  Future<void> updateUserProfile(
    String userId,
    Map<String, dynamic> profileData,
  ) async {
    try {
      await _usersCol.doc(userId).set(profileData, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore updateUserProfile error: $e');
    }
  }

  Future<void> completeQuest(String userId, String questId) async {
    try {
      await _usersCol
          .doc(userId)
          .collection('completed_quests')
          .doc(questId)
          .set({
            'completedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore completeQuest error: $e');
    }
  }
}
