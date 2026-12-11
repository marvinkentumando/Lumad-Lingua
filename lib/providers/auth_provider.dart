import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../models/user_model.dart';
import '../models/shop_item_model.dart';
import '../repositories/auth_repository.dart';
import '../repositories/firebase_auth_repository.dart';
import '../services/offline_sync_service.dart';
import '../services/local_cache_service.dart';
import '../utils/level_helper.dart';

const UserModel defaultGuestUser = UserModel(
  id: 'guest',
  name: 'Lumad Learner',
  email: 'learner@lumadlingua.com',
  totalXp: 0,
  level: 1,
  streakDays: 0,
  crystals: 0,
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (AppConfig.isMockBackend) {
    return MockAuthRepository();
  }
  return FirebaseAuthRepository();
});

class AuthNotifier extends AsyncNotifier<UserModel?> {
  late final AuthRepository _repository;
  int? _pendingLevelUp;

  int? get pendingLevelUp => _pendingLevelUp;
  int _pendingStreakRescueCount = 0;
  int get pendingStreakRescueCount => _pendingStreakRescueCount;

  void clearPendingLevelUp() {
    _pendingLevelUp = null;
  }

  void clearPendingStreakRescue() {
    _pendingStreakRescueCount = 0;
  }

  @override
  Future<UserModel?> build() async {
    _repository = ref.watch(authRepositoryProvider);
    final cacheService = LocalCacheService();
    await cacheService.init();

    try {
      final rawUser = await _repository.getCurrentUser();
      if (rawUser != null) {
        final verifiedUser = _verifyAndProcessStreakProtection(rawUser);
        if (verifiedUser != rawUser) {
          _repository.saveUser(verifiedUser);
        }
        await cacheService.cacheJson('current_user', verifiedUser.toJson());
        return verifiedUser;
      }
    } catch (e) {
      debugPrint(
        '[AUTH] Offline or error fetching current user: $e. Falling back to local cache.',
      );
      if (e.toString().contains('user-token-expired') ||
          e.toString().contains('user-disabled')) {
        await _repository.logout();
        await cacheService.cacheJson('current_user', {});
        return null;
      }
    }

    final cachedUserJson = cacheService.getCachedJson('current_user');
    if (cachedUserJson != null && cachedUserJson.isNotEmpty) {
      try {
        return UserModel.fromJson(cachedUserJson);
      } catch (_) {}
    }

    return null;
  }

  UserModel _verifyAndProcessStreakProtection(UserModel user) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (user.lastActiveDate == null) {
      return user.copyWith(lastActiveDate: today);
    }

    final lastActive = DateTime(
      user.lastActiveDate!.year,
      user.lastActiveDate!.month,
      user.lastActiveDate!.day,
    );

    final daysDifference = today.difference(lastActive).inDays;

    if (daysDifference <= 1) {
      // Streak intact or practiced today/yesterday
      return user;
    } else {
      // Missed days!
      final missedDays = daysDifference - 1;
      if (user.streakFreezes >= missedDays) {
        // Auto-consume Streak Freeze and flag pending rescue modal
        _pendingStreakRescueCount = missedDays;
        return user.copyWith(
          streakFreezes: user.streakFreezes - missedDays,
          lastActiveDate: today,
          lastStreakFreezeUsed: today,
        );
      } else {
        // Reset streak if inactive without enough freeze protection
        return user.copyWith(streakDays: 0, lastActiveDate: today);
      }
    }
  }

  Future<bool> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final rawUser = await _repository.login(email, password);
      final verifiedUser = _verifyAndProcessStreakProtection(rawUser);
      await _repository.saveUser(verifiedUser);
      state = AsyncValue.data(verifiedUser);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final rawUser = await _repository.register(name, email, password);
      await _repository.sendEmailVerification();
      final verifiedUser = _verifyAndProcessStreakProtection(rawUser);
      await _repository.saveUser(verifiedUser);
      state = AsyncValue.data(verifiedUser);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> sendEmailVerification() async {
    try {
      await _repository.sendEmailVerification();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> checkEmailVerified() async {
    try {
      final isVerified = await _repository.checkEmailVerified();
      return isVerified;
    } catch (_) {
      return false;
    }
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    try {
      await _repository.sendPasswordResetEmail(email);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updatePassword(
    String currentPassword,
    String newPassword,
  ) async {
    try {
      await _repository.updatePassword(currentPassword, newPassword);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    final cacheService = LocalCacheService();
    await cacheService.cacheJson('current_user', {});
    state = const AsyncValue.data(null);
  }

  Future<void> loginAsGuest() async {
    final cacheService = LocalCacheService();
    await cacheService.init();
    await cacheService.cacheJson('current_user', defaultGuestUser.toJson());
    state = const AsyncValue.data(defaultGuestUser);
  }

  Future<void> updateUser(UserModel updatedUser) async {
    state = AsyncValue.data(updatedUser);
    final cacheService = LocalCacheService();
    await cacheService.cacheJson('current_user', updatedUser.toJson());

    if (updatedUser.id != 'guest') {
      try {
        await _repository.saveUser(updatedUser);
      } catch (e) {
        if (e.toString().contains('user-token-expired') ||
            e.toString().contains('user-disabled') ||
            e.toString().contains('requires-recent-login')) {
          await logout();
        } else {
          await OfflineSyncService().queueAction('update_profile', {
            'userId': updatedUser.id,
            'profileData': updatedUser.toJson(),
          });
        }
      }
    }
  }

  Future<void> updateCrystals(int crystals) async {
    final current = state.value;
    if (current == null) return;
    final updated = current.copyWith(crystals: crystals);
    await updateUser(updated);
  }

  /// Grants XP and Crystals atomically to prevent race conditions and overwrites
  Future<void> grantRewards({
    int xp = 0,
    int crystals = 0,
    bool isRepeatedDrill = false,
  }) async {
    final current = state.value;
    if (current == null) return;

    final effectiveBase = isRepeatedDrill ? (xp * 0.5).round() : xp;
    final bool isBoosterActive = current.isXpBoosterActive;
    final actualXp = isBoosterActive ? (effectiveBase * 2) : effectiveBase;
    final newXp = current.totalXp + actualXp;
    final newWeeklyXp = current.weeklyXp + actualXp;
    final oldLevel = current.level;
    final newLevel = LevelHelper.calculateLevel(newXp);
    final newCrystals = current.crystals + crystals;

    if (newLevel > oldLevel) {
      _pendingLevelUp = newLevel;
      await updateUser(
        current.copyWith(
          totalXp: newXp,
          weeklyXp: newWeeklyXp,
          level: newLevel,
          crystals: newCrystals + 50,
        ),
      );
    } else {
      await updateUser(
        current.copyWith(
          totalXp: newXp,
          weeklyXp: newWeeklyXp,
          level: newLevel,
          crystals: newCrystals,
        ),
      );
    }
  }

  void addXp(int baseXp, {bool isRepeatedDrill = false}) {
    grantRewards(xp: baseXp, crystals: 0, isRepeatedDrill: isRepeatedDrill);
  }

  Future<bool> buyShopItem(ShopItemModel item) async {
    final user = state.value;
    if (user == null || user.crystals < item.priceCrystals) {
      return false;
    }

    final newCrystals = user.crystals - item.priceCrystals;
    final newInventory = List<String>.from(user.inventory);
    if (!newInventory.contains(item.id)) {
      newInventory.add(item.id);
    }

    int newStreakFreezes = user.streakFreezes;
    String? newFrame = user.equippedFrame;
    String? newBanner = user.equippedBanner;
    DateTime? newXpBoosterExpiresAt = user.xpBoosterExpiresAt;

    if (item.type == ShopItemType.streakFreeze) {
      newStreakFreezes++;
    } else if (item.type == ShopItemType.avatarFrame ||
        item.id.startsWith('badge_')) {
      newFrame = item.id;
    } else if (item.id.startsWith('banner_')) {
      newBanner = item.id;
    }

    if (item.type == ShopItemType.powerUp) {
      final currentExpiry = user.xpBoosterExpiresAt;
      final baseTime =
          (currentExpiry != null && currentExpiry.isAfter(DateTime.now()))
          ? currentExpiry
          : DateTime.now();
      newXpBoosterExpiresAt = baseTime.add(const Duration(hours: 24));
    }

    final updatedUser = user.copyWith(
      crystals: newCrystals,
      inventory: newInventory,
      streakFreezes: newStreakFreezes,
      equippedFrame: newFrame,
      equippedBanner: newBanner,
      xpBoosterExpiresAt: newXpBoosterExpiresAt,
    );

    try {
      if (user.id != 'guest') {
        try {
          await _repository.saveUser(updatedUser);
        } catch (dbErr) {
          await OfflineSyncService().queueAction('shop_purchase', {
            'userId': user.id,
            'itemId': item.id,
            'cost': item.priceCrystals,
          });
        }
      }
      state = AsyncValue.data(updatedUser);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> equipFrame(String? frameId) async {
    final user = state.value;
    if (user == null) return;

    final updated = frameId == null
        ? user.copyWith(clearEquippedFrame: true)
        : user.copyWith(equippedFrame: frameId);

    await updateUser(updated);
  }

  Future<void> equipBanner(String? bannerId) async {
    final user = state.value;
    if (user == null) return;

    final updated = bannerId == null
        ? user.copyWith(clearEquippedBanner: true)
        : user.copyWith(equippedBanner: bannerId);

    await updateUser(updated);
  }

  Future<bool> useStreakFreeze() async {
    final user = state.value;
    if (user == null || user.streakFreezes <= 0) return false;

    final updated = user.copyWith(streakFreezes: user.streakFreezes - 1);
    await updateUser(updated);
    return true;
  }

  Future<bool> resurrectStreak() async {
    final user = state.value;
    if (user == null) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final restoredStreak = user.longestStreak > 0 ? user.longestStreak : 7;

    final updated = user.copyWith(
      streakDays: restoredStreak,
      lastActiveDate: today,
    );

    await updateUser(updated);
    _pendingStreakRescueCount = 0;
    return true;
  }

  Future<bool> claimDailyCrystals() async {
    final user = state.value;
    if (user == null) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (user.lastDailyCrystalClaimDate != null) {
      final lastClaim = DateTime(
        user.lastDailyCrystalClaimDate!.year,
        user.lastDailyCrystalClaimDate!.month,
        user.lastDailyCrystalClaimDate!.day,
      );
      if (today.isAtSameMomentAs(lastClaim)) {
        return false;
      }
    }

    final updated = user.copyWith(
      crystals: user.crystals + 25,
      lastDailyCrystalClaimDate: today,
    );
    await updateUser(updated);
    return true;
  }
}

final authStateProvider = AsyncNotifierProvider<AuthNotifier, UserModel?>(() {
  return AuthNotifier();
});
