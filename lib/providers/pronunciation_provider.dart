import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/local_cache_service.dart';

class PronunciationAttempt {
  final String phrase;
  final double score;
  final DateTime timestamp;
  final String? audioPath;

  const PronunciationAttempt({
    required this.phrase,
    required this.score,
    required this.timestamp,
    this.audioPath,
  });

  Map<String, dynamic> toJson() => {
    'phrase': phrase,
    'score': score,
    'timestamp': timestamp.toIso8601String(),
    'audioPath': audioPath,
  };

  factory PronunciationAttempt.fromJson(Map<String, dynamic> json) =>
      PronunciationAttempt(
        phrase: json['phrase'] as String? ?? '',
        score: (json['score'] as num?)?.toDouble() ?? 0.0,
        timestamp: json['timestamp'] != null
            ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
            : DateTime.now(),
        audioPath: json['audioPath'] as String?,
      );
}

class PronunciationState {
  final bool isRecording;
  final bool hasRecording;
  final String? audioPath;
  final Duration recordingDuration;
  final bool isEvaluating;
  final List<PronunciationAttempt> history;

  const PronunciationState({
    this.isRecording = false,
    this.hasRecording = false,
    this.audioPath,
    this.recordingDuration = Duration.zero,
    this.isEvaluating = false,
    this.history = const [],
  });

  PronunciationState copyWith({
    bool? isRecording,
    bool? hasRecording,
    String? audioPath,
    Duration? recordingDuration,
    bool? isEvaluating,
    List<PronunciationAttempt>? history,
  }) {
    return PronunciationState(
      isRecording: isRecording ?? this.isRecording,
      hasRecording: hasRecording ?? this.hasRecording,
      audioPath: audioPath ?? this.audioPath,
      recordingDuration: recordingDuration ?? this.recordingDuration,
      isEvaluating: isEvaluating ?? this.isEvaluating,
      history: history ?? this.history,
    );
  }
}

class PronunciationNotifier extends Notifier<PronunciationState> {
  final LocalCacheService _cacheService = LocalCacheService();

  @override
  PronunciationState build() {
    _loadHistoryAsync();
    return const PronunciationState();
  }

  Future<void> _loadHistoryAsync() async {
    try {
      await _cacheService.init();
      final cachedList = _cacheService.getCachedJsonList(
        'pronunciation_history',
      );
      if (cachedList != null && cachedList.isNotEmpty) {
        final loadedHistory = cachedList
            .map((json) => PronunciationAttempt.fromJson(json))
            .toList();
        state = state.copyWith(history: loadedHistory);
      }
    } catch (_) {}
  }

  void startRecording() {
    state = state.copyWith(isRecording: true, hasRecording: false);
  }

  void stopRecording(String path, Duration duration) {
    state = state.copyWith(
      isRecording: false,
      hasRecording: true,
      audioPath: path,
      recordingDuration: duration,
    );
  }

  void addAttempt(String phrase, double score, [String? audioPath]) {
    final updated = List<PronunciationAttempt>.from(state.history)
      ..insert(
        0,
        PronunciationAttempt(
          phrase: phrase,
          score: score,
          timestamp: DateTime.now(),
          audioPath: audioPath ?? state.audioPath,
        ),
      );
    state = state.copyWith(history: updated);
    _saveHistoryAsync(updated);
  }

  Future<void> _saveHistoryAsync(List<PronunciationAttempt> history) async {
    try {
      final jsonList = history.map((a) => a.toJson()).toList();
      await _cacheService.cacheJsonList('pronunciation_history', jsonList);
    } catch (_) {}
  }

  void setEvaluating(bool evaluating) {
    state = state.copyWith(isEvaluating: evaluating);
  }

  void reset() {
    state = PronunciationState(history: state.history);
  }
}

final pronunciationProvider =
    NotifierProvider<PronunciationNotifier, PronunciationState>(() {
      return PronunciationNotifier();
    });
