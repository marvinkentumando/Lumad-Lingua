import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_provider.dart';

class HeartsNotifier extends AsyncNotifier<int> {
  @override
  Future<int> build() async {
    return calculatePersistentHearts();
  }

  Future<int> calculatePersistentHearts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final user = ref.watch(authStateProvider).value;
      if (user != null && user.inventory.contains('powerup_unlimited_hearts')) {
        return 5;
      }

      int hearts = prefs.getInt('lumad_hearts_count') ?? 5;
      int lastTimestamp =
          prefs.getInt('lumad_last_heart_timestamp') ??
          DateTime.now().millisecondsSinceEpoch;

      final now = DateTime.now().millisecondsSinceEpoch;
      final elapsedSeconds = (now - lastTimestamp) ~/ 1000;

      if (elapsedSeconds >= 1800 && hearts < 5) {
        final regenerated = elapsedSeconds ~/ 1800;
        hearts = (hearts + regenerated).clamp(0, 5);
        final remainderSeconds = elapsedSeconds % 1800;
        final newLastTimestamp = now - (remainderSeconds * 1000);
        await prefs.setInt('lumad_hearts_count', hearts);
        await prefs.setInt('lumad_last_heart_timestamp', newLastTimestamp);
      }
      return hearts;
    } catch (_) {
      return 5;
    }
  }

  Future<void> saveHearts(int count) async {
    final clamped = count.clamp(0, 5);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('lumad_hearts_count', clamped);
      await prefs.setInt(
        'lumad_last_heart_timestamp',
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {}
    state = AsyncValue.data(clamped);
  }

  Future<void> refillHearts() async {
    await saveHearts(5);
  }
}

final heartsProvider = AsyncNotifierProvider<HeartsNotifier, int>(
  HeartsNotifier.new,
);
