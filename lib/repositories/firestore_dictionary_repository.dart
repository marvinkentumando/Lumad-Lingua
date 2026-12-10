import 'package:flutter/foundation.dart';

import '../models/vocabulary_model.dart';
import '../data/mock_vocabulary.dart';
import '../services/firestore_service.dart';
import '../services/database_service.dart';
import 'dictionary_repository.dart';

class FirestoreDictionaryRepository implements DictionaryRepository {
  final FirestoreService _firestoreService;
  final DatabaseService _databaseService;

  // In-memory cache for Flutter Web where sqflite is unsupported
  static List<VocabularyModel>? _webCache;

  FirestoreDictionaryRepository({
    FirestoreService? firestoreService,
    DatabaseService? databaseService,
  }) : _firestoreService = firestoreService ?? FirestoreService(),
       _databaseService = databaseService ?? DatabaseService();

  Future<void> _syncToLocalIfNeeded({bool forceRefresh = false}) async {
    if (kIsWeb) {
      if (_webCache == null || _webCache!.isEmpty || forceRefresh) {
        try {
          final remote = await _firestoreService.getVocabulary(
            forceRefresh: forceRefresh,
          );
          _webCache = remote.isNotEmpty ? remote : mockVocabularyList;
        } catch (_) {
          _webCache = mockVocabularyList;
        }
      }
      return;
    }

    try {
      final count = await _databaseService.getVocabularyCount();
      if (count == 0 || forceRefresh) {
        final remoteWords = await _firestoreService.getVocabulary(
          forceRefresh: forceRefresh,
        );
        final wordsToInsert =
            remoteWords.isNotEmpty ? remoteWords : mockVocabularyList;
        await _databaseService.insertVocabularyBatch(wordsToInsert);
      }
    } catch (_) {
      try {
        final count = await _databaseService.getVocabularyCount();
        if (count == 0) {
          await _databaseService.insertVocabularyBatch(mockVocabularyList);
        }
      } catch (_) {}
    }
  }

  @override
  Future<List<VocabularyModel>> getVocabularyPaged({
    int limit = 50,
    int offset = 0,
    String? searchQuery,
    String? partOfSpeech,
    bool forceRefresh = false,
  }) async {
    await _syncToLocalIfNeeded(forceRefresh: forceRefresh);

    if (kIsWeb) {
      List<VocabularyModel> results = _webCache ?? [];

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

    return await _databaseService.getVocabularyPaged(
      limit: limit,
      offset: offset,
      searchQuery: searchQuery,
      partOfSpeech: partOfSpeech,
    );
  }

  @override
  Future<int> getVocabularyCount({
    String? searchQuery,
    String? partOfSpeech,
  }) async {
    if (kIsWeb) {
      await _syncToLocalIfNeeded();
      List<VocabularyModel> results = _webCache ?? [];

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

    return await _databaseService.getVocabularyCount(
      searchQuery: searchQuery,
      partOfSpeech: partOfSpeech,
    );
  }

  @override
  Future<List<String>> getAllPartsOfSpeech() async {
    await _syncToLocalIfNeeded();
    if (kIsWeb) {
      final posList = (_webCache ?? [])
          .map((w) => w.partOfSpeech)
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList();
      posList.sort();
      return posList;
    }
    return await _databaseService.getAllPartsOfSpeech();
  }

  @override
  Future<List<VocabularyModel>> searchVocabulary(String query) async {
    await _syncToLocalIfNeeded();
    return await getVocabularyPaged(limit: 100, offset: 0, searchQuery: query);
  }

  @override
  Future<List<VocabularyModel>> getVocabulary({
    bool forceRefresh = false,
  }) async {
    await _syncToLocalIfNeeded(forceRefresh: forceRefresh);
    if (kIsWeb) {
      return _webCache ?? [];
    }
    return await _databaseService.getVocabularyPaged(limit: 500, offset: 0);
  }

  @override
  Future<VocabularyModel?> getWordById(String id) async {
    if (kIsWeb) {
      await _syncToLocalIfNeeded();
      try {
        return _webCache?.firstWhere((w) => w.id == id);
      } catch (_) {
        return await _firestoreService.getWordById(id);
      }
    }
    final local = await _databaseService.getWordById(id);
    if (local != null) return local;
    return await _firestoreService.getWordById(id);
  }
}
