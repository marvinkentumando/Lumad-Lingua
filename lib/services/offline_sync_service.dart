import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:connectivity_plus/connectivity_plus.dart';

import 'firestore_service.dart';
import 'local_cache_service.dart';
import '../utils/audio_cache_manager.dart';

class OfflineSyncService {
  static final OfflineSyncService _instance = OfflineSyncService._internal();
  factory OfflineSyncService() => _instance;
  OfflineSyncService._internal();

  Database? _db;
  bool _isSyncing = false;

  Future<Database> get database async {
    if (kIsWeb) {
      throw UnsupportedError(
        'SQLite offline database is not supported on web target.',
      );
    }
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'lumad_offline_queue.db');

    return await openDatabase(
      path,
      version: 5,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE offline_actions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            action_type TEXT NOT NULL,
            payload TEXT NOT NULL,
            timestamp INTEGER NOT NULL
          )
        ''');

        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_offline_actions_type_time ON offline_actions(action_type, timestamp);',
        );

        await db.execute('''
          CREATE TABLE cached_vocabulary (
            id TEXT PRIMARY KEY,
            mansaka TEXT NOT NULL,
            english TEXT NOT NULL,
            category TEXT,
            audio_url TEXT,
            example_mansaka TEXT,
            example_english TEXT
          )
        ''');

        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_vocab_mansaka ON cached_vocabulary(mansaka);',
        );
        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_vocab_english ON cached_vocabulary(english);',
        );
        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_vocab_category ON cached_vocabulary(category);',
        );

        await db.execute('''
          CREATE TABLE local_lesson_progress (
            lesson_id TEXT PRIMARY KEY,
            stars INTEGER NOT NULL,
            is_completed INTEGER NOT NULL,
            timestamp INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE cached_pronunciation_phrases (
            mansaka TEXT PRIMARY KEY,
            meaning TEXT NOT NULL,
            audio_path TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS cached_vocabulary (
              id TEXT PRIMARY KEY,
              mansaka TEXT NOT NULL,
              english TEXT NOT NULL,
              category TEXT,
              audio_url TEXT,
              example_mansaka TEXT,
              example_english TEXT
            )
          ''');

          await db.execute('''
            CREATE TABLE IF NOT EXISTS local_lesson_progress (
              lesson_id TEXT PRIMARY KEY,
              stars INTEGER NOT NULL,
              is_completed INTEGER NOT NULL,
              timestamp INTEGER NOT NULL
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_vocab_mansaka ON cached_vocabulary(mansaka);',
          );
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_vocab_english ON cached_vocabulary(english);',
          );
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_vocab_category ON cached_vocabulary(category);',
          );
        }
        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS cached_pronunciation_phrases (
              mansaka TEXT PRIMARY KEY,
              meaning TEXT NOT NULL,
              audio_path TEXT
            )
          ''');
        }
        if (oldVersion < 5) {
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_offline_actions_type_time ON offline_actions(action_type, timestamp);',
          );
        }
      },
    );
  }

  /// Initialize connectivity monitoring and auto-sync
  void initializeAutoSync() {
    Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      final hasConnection = results.any(
        (result) => result != ConnectivityResult.none,
      );
      if (hasConnection) {
        debugPrint(
          '[SYNC] Network connectivity restored. Triggering offline queue sync...',
        );
        syncPendingActions();
      }
    });

    // Initial check on startup
    Connectivity().checkConnectivity().then((results) {
      if (results.any((r) => r != ConnectivityResult.none)) {
        syncPendingActions();
      }
    });
  }

  /// Queue an offline action (e.g., complete lesson, streak update, XP gain)
  Future<void> queueAction(
    String actionType,
    Map<String, dynamic> payload,
  ) async {
    try {
      if (actionType.trim().isEmpty || payload.isEmpty) {
        debugPrint(
          '[WARNING] Refusing to queue offline action: empty actionType or payload.',
        );
        return;
      }

      if (payload.containsKey('userId') &&
          (payload['userId'] == null ||
              (payload['userId'] as String).isEmpty)) {
        debugPrint(
          '[WARNING] Refusing to queue offline action [$actionType] with empty userId.',
        );
        return;
      }

      if (kIsWeb) {
        final list =
            LocalCacheService().getCachedJsonList('web_offline_actions') ?? [];
        list.add({
          'action_type': actionType,
          'payload': jsonEncode(payload),
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        });
        if (list.length > 50) {
          list.removeRange(0, list.length - 50);
        }
        await LocalCacheService().cacheJsonList('web_offline_actions', list);
        debugPrint(
          '[QUEUE] Queued offline action [$actionType] on Web successfully.',
        );
        return;
      }

      final db = await database;
      await db.transaction((txn) async {
        await txn.insert('offline_actions', {
          'action_type': actionType,
          'payload': jsonEncode(payload),
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        });
        final countResult = await txn.rawQuery(
          'SELECT COUNT(*) as count FROM offline_actions',
        );
        final count = Sqflite.firstIntValue(countResult) ?? 0;
        if (count > 50) {
          await txn.rawDelete(
            'DELETE FROM offline_actions WHERE id IN (SELECT id FROM offline_actions ORDER BY timestamp ASC LIMIT ?)',
            [count - 50],
          );
        }
      });
      debugPrint('[QUEUE] Queued offline action [$actionType] successfully.');
    } catch (e) {
      debugPrint('[ERROR] Failed to queue offline action: $e');
    }
  }

  /// Get number of pending offline actions
  Future<int> getPendingCount() async {
    if (kIsWeb) {
      final list = LocalCacheService().getCachedJsonList('web_offline_actions');
      return list?.length ?? 0;
    }
    try {
      final db = await database;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM offline_actions',
      );
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e) {
      debugPrint('[ERROR] Failed to get pending offline action count: $e');
      return 0;
    }
  }

  /// Cache vocabulary words locally for offline dictionary searching and pre-cache audio assets
  Future<void> cacheVocabulary(List<Map<String, dynamic>> words) async {
    try {
      if (kIsWeb) {
        await LocalCacheService().cacheJsonList('cached_vocabulary', words);
        debugPrint('[CACHE] Cached ${words.length} vocabulary words on Web.');
        return;
      }

      final db = await database;
      final List<String> audioUrls = [];

      await db.transaction((txn) async {
        for (var word in words) {
          final audioUrl =
              word['audioUrl'] as String? ?? word['audio_url'] as String?;
          if (audioUrl != null && audioUrl.trim().isNotEmpty) {
            audioUrls.add(audioUrl);
          }

          final mansakaText = (word['mansaka'] ?? word['headword'] ?? '')
              .toString();
          final englishText = (word['english'] ?? word['translation'] ?? '')
              .toString();
          if (mansakaText.isEmpty) continue;

          await txn.insert('cached_vocabulary', {
            'id': (word['id'] ?? mansakaText).toString(),
            'mansaka': mansakaText,
            'english': englishText,
            'category': (word['category'] ?? word['partOfSpeech'] ?? 'General')
                .toString(),
            'audio_url': audioUrl,
            'example_mansaka':
                word['exampleMansaka'] ?? word['example_mansaka'],
            'example_english':
                word['exampleEnglish'] ?? word['example_english'],
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });
      debugPrint(
        '[CACHE] Successfully cached ${words.length} vocabulary words locally.',
      );

      if (audioUrls.isNotEmpty) {
        AudioCacheManager.preCacheAudioList(audioUrls);
      }
    } catch (e) {
      debugPrint('[ERROR] Failed to cache vocabulary locally: $e');
    }
  }

  /// Retrieve cached vocabulary offline
  Future<List<Map<String, dynamic>>> getCachedVocabulary({
    String? category,
    String? query,
  }) async {
    try {
      if (kIsWeb) {
        final list =
            LocalCacheService().getCachedJsonList('cached_vocabulary') ?? [];
        return list.where((w) {
          bool catMatch =
              category == null ||
              category == 'All' ||
              (w['category'] ?? w['partOfSpeech']) == category;
          bool qMatch = true;
          if (query != null && query.trim().isNotEmpty) {
            final q = query.trim().toLowerCase();
            final mansaka = (w['mansaka'] ?? w['headword'] ?? '')
                .toString()
                .toLowerCase();
            final english = (w['english'] ?? w['translation'] ?? '')
                .toString()
                .toLowerCase();
            qMatch = mansaka.contains(q) || english.contains(q);
          }
          return catMatch && qMatch;
        }).toList();
      }

      final db = await database;
      String whereClause = '1=1';
      List<Object?> whereArgs = [];

      if (category != null && category != 'All') {
        whereClause += ' AND category = ?';
        whereArgs.add(category);
      }

      if (query != null && query.trim().isNotEmpty) {
        whereClause += ' AND (mansaka LIKE ? OR english LIKE ?)';
        whereArgs.add('%${query.trim()}%');
        whereArgs.add('%${query.trim()}%');
      }

      final results = await db.query(
        'cached_vocabulary',
        where: whereClause,
        whereArgs: whereArgs,
        orderBy: 'mansaka ASC',
        limit: 500,
      );
      return results;
    } catch (e) {
      debugPrint('[ERROR] Failed to fetch cached vocabulary: $e');
      return [];
    }
  }

  /// Cache pronunciation phrases locally
  Future<void> cachePronunciationPhrases(
    List<Map<String, dynamic>> phrases,
  ) async {
    try {
      if (kIsWeb) {
        await LocalCacheService().cacheJsonList(
          'cached_pronunciation_phrases',
          phrases,
        );
        return;
      }
      final db = await database;
      await db.transaction((txn) async {
        for (var p in phrases) {
          await txn.insert('cached_pronunciation_phrases', {
            'mansaka': p['mansaka'],
            'meaning': p['meaning'],
            'audio_path': p['audioPath'] ?? p['audio_path'],
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });
      debugPrint(
        '[CACHE] Cached ${phrases.length} pronunciation phrases locally.',
      );
    } catch (e) {
      debugPrint('[ERROR] Failed to cache pronunciation phrases: $e');
    }
  }

  /// Retrieve cached pronunciation phrases offline
  Future<List<Map<String, dynamic>>> getCachedPronunciationPhrases() async {
    try {
      if (kIsWeb) {
        return LocalCacheService().getCachedJsonList(
              'cached_pronunciation_phrases',
            ) ??
            [];
      }
      final db = await database;
      return await db.query('cached_pronunciation_phrases');
    } catch (e) {
      debugPrint('[ERROR] Failed to fetch cached pronunciation phrases: $e');
      return [];
    }
  }

  /// Cache local lesson progress
  Future<void> cacheLessonProgress(String lessonId, int stars) async {
    try {
      if (kIsWeb) {
        final map =
            LocalCacheService().getCachedJson('web_lesson_progress') ?? {};
        map[lessonId] = stars;
        await LocalCacheService().cacheJson('web_lesson_progress', map);
        return;
      }
      final db = await database;
      await db.transaction((txn) async {
        await txn.insert('local_lesson_progress', {
          'lesson_id': lessonId,
          'stars': stars,
          'is_completed': 1,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      });
      debugPrint(
        '[CACHE] Cached lesson progress locally for $lessonId ($stars stars).',
      );
    } catch (e) {
      debugPrint('[ERROR] Failed to cache lesson progress: $e');
    }
  }

  /// Get local lesson progress stars
  Future<int?> getLocalLessonStars(String lessonId) async {
    try {
      if (kIsWeb) {
        final map = LocalCacheService().getCachedJson('web_lesson_progress');
        return map?[lessonId] as int?;
      }
      final db = await database;
      final results = await db.query(
        'local_lesson_progress',
        where: 'lesson_id = ?',
        whereArgs: [lessonId],
      );
      if (results.isNotEmpty) {
        return results.first['stars'] as int?;
      }
    } catch (e) {
      debugPrint('[ERROR] Failed to get local lesson stars: $e');
    }
    return null;
  }

  /// Sync all pending offline actions to backend (Firestore / Supabase)
  Future<void> syncPendingActions() async {
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      final List<Map<String, dynamic>> actions = [];
      if (kIsWeb) {
        final rawList = LocalCacheService().getCachedJsonList(
          'web_offline_actions',
        );
        if (rawList != null) {
          for (int i = 0; i < rawList.length; i++) {
            final item = Map<String, dynamic>.from(rawList[i]);
            item['id'] = i;
            actions.add(item);
          }
        }
      } else {
        final db = await database;
        final dbActions = await db.query(
          'offline_actions',
          orderBy: 'timestamp ASC',
          limit: 100,
        );
        actions.addAll(dbActions);
      }

      if (actions.isEmpty) {
        _isSyncing = false;
        return;
      }

      debugPrint(
        '[SYNC] Syncing ${actions.length} pending offline actions to backend...',
      );
      final firestoreService = FirestoreService();

      List<int> syncedIds = [];
      int batchCounter = 0;
      for (var action in actions) {
        batchCounter++;
        final id = action['id'] as int;
        final actionType = action['action_type'] as String;
        final payloadRaw = action['payload'];
        final payload = payloadRaw is String
            ? (jsonDecode(payloadRaw) as Map<String, dynamic>)
            : (payloadRaw as Map<String, dynamic>);

        try {
          switch (actionType) {
            case 'complete_lesson':
              final userId = payload['userId'] as String;
              final lessonId = payload['lessonId'] as String;
              final xpEarned = (payload['xpEarned'] as int?) ?? 50;
              final starsEarned = ((payload['starsEarned'] as int?) ?? 3).clamp(
                1,
                3,
              );
              await firestoreService.updateLessonProgress(
                userId,
                lessonId,
                starsEarned,
                xpEarned: xpEarned,
              );
              break;

            case 'update_streak':
              final userId = payload['userId'] as String;
              final streakDays = payload['streakDays'] as int;
              await firestoreService.updateStreak(userId, streakDays);
              break;

            case 'update_xp':
              final userId = payload['userId'] as String;
              final xp = payload['xp'] as int;
              await firestoreService.addXp(userId, xp);
              break;

            case 'shop_purchase':
              final userId = payload['userId'] as String;
              final itemId = payload['itemId'] as String;
              final cost = (payload['cost'] as int?) ?? 0;
              await firestoreService.recordShopPurchase(userId, itemId, cost);
              break;

            case 'update_profile':
              final userId = payload['userId'] as String;
              final profileData =
                  payload['profileData'] as Map<String, dynamic>? ?? {};
              await firestoreService.updateUserProfile(userId, profileData);
              break;

            case 'complete_quest':
              final userId = payload['userId'] as String;
              final questId = payload['questId'] as String;
              await firestoreService.completeQuest(userId, questId);
              break;

            default:
              debugPrint('[WARN] Unknown offline action type: $actionType');
          }

          if (kIsWeb) {
            syncedIds.add(id);
          } else {
            final db = await database;
            await db.transaction((txn) async {
              await txn.delete(
                'offline_actions',
                where: 'id = ?',
                whereArgs: [id],
              );
            });
          }
          debugPrint(
            '[SYNC] Successfully synced and removed offline action ID: $id',
          );

          // Batch throttling: pause for 250ms every 5 actions to prevent Firestore rate limits
          if (batchCounter % 5 == 0) {
            debugPrint(
              '[SYNC] Throttling offline queue batch sync (processed $batchCounter actions)...',
            );
            await Future.delayed(const Duration(milliseconds: 250));
          }
        } catch (e) {
          debugPrint('[WARN] Failed to sync action ID $id ($actionType): $e');
          break;
        }
      }

      if (kIsWeb && syncedIds.isNotEmpty) {
        final rawList =
            LocalCacheService().getCachedJsonList('web_offline_actions') ?? [];
        final remaining = <Map<String, dynamic>>[];
        for (int i = 0; i < rawList.length; i++) {
          if (!syncedIds.contains(i)) {
            remaining.add(Map<String, dynamic>.from(rawList[i]));
          }
        }
        await LocalCacheService().cacheJsonList(
          'web_offline_actions',
          remaining,
        );
      }
    } catch (e) {
      debugPrint('[ERROR] Error during offline queue sync: $e');
    } finally {
      _isSyncing = false;
    }
  }
}
