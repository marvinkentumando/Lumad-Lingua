/// Strongly-typed argument classes for GoRouter route navigation
library;

import 'vocabulary_model.dart';

class ClassroomDashboardArgs {
  final String classId;
  final Map<String, dynamic> classroomData;

  const ClassroomDashboardArgs({
    required this.classId,
    required this.classroomData,
  });

  factory ClassroomDashboardArgs.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return const ClassroomDashboardArgs(classId: '', classroomData: {});
    }
    return ClassroomDashboardArgs(
      classId: map['classId'] as String? ?? '',
      classroomData: (map['classroomData'] as Map<String, dynamic>?) ?? {},
    );
  }

  Map<String, dynamic> toMap() {
    return {'classId': classId, 'classroomData': classroomData};
  }
}

class DuelBattleArgs {
  final String sessionId;

  const DuelBattleArgs({required this.sessionId});

  factory DuelBattleArgs.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return const DuelBattleArgs(sessionId: '');
    }
    return DuelBattleArgs(sessionId: map['sessionId'] as String? ?? '');
  }

  Map<String, dynamic> toMap() {
    return {'sessionId': sessionId};
  }
}

class LessonResultArgs {
  final String? lessonId;
  final int earnedXp;
  final int stars;
  final int score;
  final int total;

  const LessonResultArgs({
    this.lessonId,
    this.earnedXp = 30,
    this.stars = 3,
    this.score = 0,
    this.total = 0,
  });

  factory LessonResultArgs.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return const LessonResultArgs();
    }
    return LessonResultArgs(
      lessonId: map['lessonId'] as String?,
      earnedXp: (map['earnedXp'] as num?)?.toInt() ?? 30,
      stars: (map['stars'] as num?)?.toInt() ?? 3,
      score: (map['score'] as num?)?.toInt() ?? 0,
      total: (map['total'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'lessonId': lessonId,
      'earnedXp': earnedXp,
      'stars': stars,
      'score': score,
      'total': total,
    };
  }
}

class WordDetailsArgs {
  final VocabularyModel? vocabulary;
  final List<VocabularyModel>? wordList;
  final int initialIndex;

  const WordDetailsArgs({
    this.vocabulary,
    this.wordList,
    this.initialIndex = 0,
  });

  factory WordDetailsArgs.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return const WordDetailsArgs();
    }
    List<VocabularyModel>? parsedList;
    if (map['wordList'] != null) {
      parsedList = (map['wordList'] as List<dynamic>?)
          ?.map((e) => e is VocabularyModel
              ? e
              : VocabularyModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    VocabularyModel? parsedVocab;
    if (map['vocabulary'] != null) {
      parsedVocab = map['vocabulary'] is VocabularyModel
          ? map['vocabulary'] as VocabularyModel
          : VocabularyModel.fromJson(
              Map<String, dynamic>.from(map['vocabulary'] as Map),
            );
    }
    return WordDetailsArgs(
      vocabulary: parsedVocab,
      wordList: parsedList,
      initialIndex: (map['initialIndex'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'vocabulary': vocabulary?.toJson(),
      'wordList': wordList?.map((e) => e.toJson()).toList(),
      'initialIndex': initialIndex,
    };
  }
}
