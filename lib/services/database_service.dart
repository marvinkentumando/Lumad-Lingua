import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/vocabulary_model.dart';
import 'local_cache_service.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;
  static List<VocabularyModel> _webVocabList = [];

  Future<Database> get database async {
    if (kIsWeb) {
      throw UnsupportedError(
        'SQLite dictionary database is not supported on web target.',
      );
    }
    if (_database != null) return _database!;
    _database = await _initDb();
    return _database!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'lumad_dictionary.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE vocabulary (
            id TEXT PRIMARY KEY,
            headword TEXT,
            translation TEXT,
            partOfSpeech TEXT,
            examples TEXT,
            audioUrl TEXT,
            pronunciation TEXT,
            notes TEXT
          )
        ''');
        await db.execute('CREATE INDEX idx_headword ON vocabulary(headword)');
        await db.execute(
          'CREATE INDEX idx_translation ON vocabulary(translation)',
        );
        await db.execute('CREATE INDEX idx_pos ON vocabulary(partOfSpeech)');
      },
    );
  }

  Future<void> insertVocabularyBatch(List<VocabularyModel> words) async {
    if (kIsWeb) {
      _webVocabList = List.from(words);
      try {
        await LocalCacheService().cacheJsonList(
          'web_db_vocab',
          words.map((w) => w.toJson()).toList(),
        );
      } catch (_) {}
      return;
    }
    final db = await database;
    final batch = db.batch();
    for (final word in words) {
      batch.insert('vocabulary', {
        'id': word.id,
        'headword': word.headword,
        'translation': word.translation,
        'partOfSpeech': word.partOfSpeech,
        'examples': jsonEncode(word.examples.map((e) => e.toJson()).toList()),
        'audioUrl': word.audioUrl,
        'pronunciation': word.pronunciation,
        'notes': word.notes,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<void> _ensureWebVocabLoaded() async {
    if (_webVocabList.isEmpty) {
      final cached = LocalCacheService().getCachedJsonList('web_db_vocab');
      if (cached != null && cached.isNotEmpty) {
        _webVocabList = cached.map((j) => VocabularyModel.fromJson(j)).toList();
      }
    }
  }

  Future<List<VocabularyModel>> getVocabularyPaged({
    int limit = 50,
    int offset = 0,
    String? searchQuery,
    String? partOfSpeech,
  }) async {
    if (kIsWeb) {
      await _ensureWebVocabLoaded();
      List<VocabularyModel> results = List.from(_webVocabList);
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        results = results
            .where(
              (w) =>
                  w.headword.toLowerCase().contains(q) ||
                  w.translation.toLowerCase().contains(q) ||
                  (w.notes != null && w.notes!.toLowerCase().contains(q)),
            )
            .toList();
      }

      if (partOfSpeech != null &&
          partOfSpeech.trim().isNotEmpty &&
          partOfSpeech != 'All') {
        final pos = partOfSpeech.trim().toLowerCase();
        results = results
            .where((w) => w.partOfSpeech.toLowerCase() == pos)
            .toList();
      }

      results.sort((a, b) => a.headword.compareTo(b.headword));

      final start = offset < results.length ? offset : results.length;
      final end = (start + limit) < results.length
          ? (start + limit)
          : results.length;
      return results.sublist(start, end);
    }

    final db = await database;
    String whereClause = '1=1';
    List<dynamic> whereArgs = [];

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = '%${searchQuery.trim().toLowerCase()}%';
      whereClause +=
          ' AND (LOWER(headword) LIKE ? OR LOWER(translation) LIKE ?)';
      whereArgs.addAll([q, q]);
    }

    if (partOfSpeech != null &&
        partOfSpeech.trim().isNotEmpty &&
        partOfSpeech != 'All') {
      whereClause += ' AND LOWER(partOfSpeech) = ?';
      whereArgs.add(partOfSpeech.trim().toLowerCase());
    }

    final maps = await db.query(
      'vocabulary',
      where: whereClause,
      whereArgs: whereArgs,
      limit: limit,
      offset: offset,
      orderBy: 'headword ASC',
    );

    return maps.map((map) => _mapToVocabulary(map)).toList();
  }

  Future<int> getVocabularyCount({
    String? searchQuery,
    String? partOfSpeech,
  }) async {
    if (kIsWeb) {
      await _ensureWebVocabLoaded();
      List<VocabularyModel> results = List.from(_webVocabList);
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        results = results
            .where(
              (w) =>
                  w.headword.toLowerCase().contains(q) ||
                  w.translation.toLowerCase().contains(q),
            )
            .toList();
      }

      if (partOfSpeech != null &&
          partOfSpeech.trim().isNotEmpty &&
          partOfSpeech != 'All') {
        final pos = partOfSpeech.trim().toLowerCase();
        results = results
            .where((w) => w.partOfSpeech.toLowerCase() == pos)
            .toList();
      }

      return results.length;
    }

    final db = await database;
    String whereClause = '1=1';
    List<dynamic> whereArgs = [];

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = '%${searchQuery.trim().toLowerCase()}%';
      whereClause +=
          ' AND (LOWER(headword) LIKE ? OR LOWER(translation) LIKE ?)';
      whereArgs.addAll([q, q]);
    }

    if (partOfSpeech != null &&
        partOfSpeech.trim().isNotEmpty &&
        partOfSpeech != 'All') {
      whereClause += ' AND LOWER(partOfSpeech) = ?';
      whereArgs.add(partOfSpeech.trim().toLowerCase());
    }

    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM vocabulary WHERE $whereClause',
      whereArgs,
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<VocabularyModel?> getWordById(String id) async {
    if (kIsWeb) {
      await _ensureWebVocabLoaded();
      try {
        return _webVocabList.firstWhere((w) => w.id == id);
      } catch (_) {
        return null;
      }
    }
    final db = await database;
    final maps = await db.query(
      'vocabulary',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return _mapToVocabulary(maps.first);
  }

  Future<List<String>> getAllPartsOfSpeech() async {
    if (kIsWeb) {
      await _ensureWebVocabLoaded();
      final posList = _webVocabList
          .map((w) => w.partOfSpeech)
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList();
      posList.sort();
      return posList;
    }
    final db = await database;
    final maps = await db.rawQuery(
      'SELECT DISTINCT partOfSpeech FROM vocabulary WHERE partOfSpeech IS NOT NULL ORDER BY partOfSpeech ASC',
    );
    return maps
        .map((m) => m['partOfSpeech'] as String? ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<void> clear() async {
    if (kIsWeb) {
      _webVocabList.clear();
      try {
        await LocalCacheService().cacheJsonList('web_db_vocab', []);
      } catch (_) {}
      return;
    }
    final db = await database;
    await db.delete('vocabulary');
  }

  VocabularyModel _mapToVocabulary(Map<String, dynamic> map) {
    List<VocabularyExample> parsedExamples = [];
    try {
      final dynamic exData = map['examples'];
      if (exData is String && exData.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(exData);
        parsedExamples = decoded
            .map((e) => VocabularyExample.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}

    return VocabularyModel(
      id: map['id'] as String? ?? '',
      headword: map['headword'] as String? ?? '',
      translation: map['translation'] as String? ?? '',
      partOfSpeech: map['partOfSpeech'] as String? ?? 'Noun',
      examples: parsedExamples,
      audioUrl: map['audioUrl'] as String?,
      pronunciation: map['pronunciation'] as String?,
      notes: map['notes'] as String?,
    );
  }
}
