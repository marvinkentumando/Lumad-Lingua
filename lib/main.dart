import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_config.dart';
import 'config/routes.dart';
import 'config/theme.dart';
import 'utils/constants.dart';
import 'firebase_options.dart';
import 'providers/theme_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/daily_quests_provider.dart';
import 'providers/progress_provider.dart';
import 'services/notification_service.dart';
import 'services/offline_sync_service.dart';
import 'services/background_music_service.dart';
import 'utils/audio_cache_manager.dart';
import 'widgets/gamification/level_up_dialog.dart';
import 'widgets/gamification/streak_milestone_dialog.dart';
import 'widgets/gamification/achievement_unlock_dialog.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize core backend services before rendering app to prevent provider initialization errors on Web
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }

  try {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
  } catch (e) {
    debugPrint('Supabase initialization error: $e');
  }

  runApp(const ProviderScope(child: LumadLinguaApp()));

  // Initialize secondary services asynchronously in the background
  _initBackgroundServicesAsync();
}

Future<void> _initBackgroundServicesAsync() async {
  try {
    await BackgroundMusicService.instance.initialize();
  } catch (e) {
    debugPrint('BackgroundMusicService initialization warning: $e');
  }
  try {
    await NotificationService().initialize();
  } catch (e) {
    debugPrint('NotificationService initialization warning: $e');
  }
  try {
    OfflineSyncService().initializeAutoSync();
  } catch (e) {
    debugPrint('OfflineSyncService initialization warning: $e');
  }
  try {
    await AudioCacheManager.cleanupOldCache();
    await AudioCacheManager.cleanupTempRecordings();
  } catch (e) {
    debugPrint('AudioCacheManager cleanup warning: $e');
  }
}

class LumadLinguaApp extends ConsumerWidget {
  const LumadLinguaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isElderMode = ref.watch(elderModeProvider);

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: appRouter,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(isElderMode ? 1.25 : 1.0)),
          child: GlobalLevelUpListener(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}

class GlobalLevelUpListener extends ConsumerStatefulWidget {
  final Widget child;
  const GlobalLevelUpListener({super.key, required this.child});

  @override
  ConsumerState<GlobalLevelUpListener> createState() =>
      _GlobalLevelUpListenerState();
}

class _GlobalLevelUpListenerState extends ConsumerState<GlobalLevelUpListener>
    with WidgetsBindingObserver {
  int? _lastSeenLevel;
  int? _lastSeenStreak;
  bool _allQuestsNotifiedToday = false;
  final Set<String> _unlockedAchievementIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    BackgroundMusicService.instance.handleAppLifecycleState(state);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateProvider, (previous, next) {
      final user = next.value;
      if (user != null) {
        // 1. Level up check
        if (_lastSeenLevel == null) {
          _lastSeenLevel = user.level;
        } else if (user.level > _lastSeenLevel!) {
          final newLevel = user.level;
          _lastSeenLevel = newLevel;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              showLevelUpDialog(context, newLevel: newLevel);
            }
          });
        }

        // 2. Streak milestone check (7, 30, 100)
        final streak = user.streakDays;
        if (_lastSeenStreak == null) {
          _lastSeenStreak = streak;
        } else if (streak > _lastSeenStreak!) {
          _lastSeenStreak = streak;
          if (streak == 7 || streak == 30 || streak == 100) {
            final claimKey = 'streak_${streak}_chest_claimed';
            if (!user.inventory.contains(claimKey)) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (context.mounted) {
                  showStreakMilestoneDialog(context, ref, streak);
                }
              });
            }
          }
        }
      }
    });

    // 3. Daily quest completion check
    ref.listen(dailyQuestsProvider, (previous, next) {
      if (next.isNotEmpty &&
          next.every((q) => q.isCompleted) &&
          !_allQuestsNotifiedToday) {
        _allQuestsNotifiedToday = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  '🎉 All Daily Quests Completed! Tap Quests to claim your rewards!',
                ),
                backgroundColor: AppColors.forestGreen,
                duration: Duration(seconds: 4),
              ),
            );
          }
        });
      }
    });

    // 4. Achievement unlock check
    ref.listen(achievementsProvider, (previous, next) {
      if (next.hasValue) {
        final achievements = next.value!;
        for (final ach in achievements) {
          if (ach.isUnlocked) {
            if (_unlockedAchievementIds.isEmpty) {
              _unlockedAchievementIds.add(ach.id);
            } else if (!_unlockedAchievementIds.contains(ach.id)) {
              _unlockedAchievementIds.add(ach.id);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (context.mounted) {
                  showAchievementUnlockDialog(context, achievement: ach);
                }
              });
            }
          }
        }
      }
    });

    return widget.child;
  }
}
