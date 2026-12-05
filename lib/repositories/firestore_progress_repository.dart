import '../config/app_config.dart';
import '../models/progress_model.dart';
import '../models/achievement_model.dart';
import '../services/firestore_service.dart';
import '../services/local_cache_service.dart';
import '../data/mock_progress.dart';
import '../data/mock_achievements.dart';
import 'progress_repository.dart';

class FirestoreProgressRepository implements ProgressRepository {
  final FirestoreService _firestoreService;
  final LocalCacheService _cacheService = LocalCacheService();

  FirestoreProgressRepository({FirestoreService? firestoreService})
    : _firestoreService = firestoreService ?? FirestoreService();

  @override
  Future<UserProgressModel> getUserProgress(String userId) async {
    try {
      final progress = await _firestoreService.getUserProgress(userId);
      if (progress != null) {
        await _cacheService.cacheJson('progress_$userId', progress.toJson());
        return progress;
      }
    } catch (_) {
      // Offline fallback
    }

    // Try local cache
    final cached = _cacheService.getCachedJson('progress_$userId');
    if (cached != null) {
      try {
        return UserProgressModel.fromJson(cached);
      } catch (_) {}
    }

    if (AppConfig.isMockBackend) {
      return mockUserProgress.copyWith(userId: userId);
    }
    return UserProgressModel(userId: userId);
  }

  @override
  Future<List<AchievementModel>> getAchievements(String userId) async {
    // Badge definitions and criteria logic are purely local and static (mockAchievementsList),
    // while user progress / unlock status is dynamically computed and synced via user state.
    return mockAchievementsList;
  }

  @override
  Future<void> updateUserProgress(
    String userId,
    UserProgressModel progress,
  ) async {
    try {
      await _firestoreService.updateUserProgress(userId, progress);
      await _cacheService.cacheJson('progress_$userId', progress.toJson());
    } catch (_) {
      await _cacheService.cacheJson('progress_$userId', progress.toJson());
    }
  }
}
