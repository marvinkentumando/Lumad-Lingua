import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';

import 'local_ml_service.dart';

class FastApiService {
  static const String baseUrl = 'https://lumad-lingua-backend.onrender.com';

  // ==========================================
  // PRONUNCIATION ASSESSMENT (3 Algorithms)
  // ==========================================

  /// 1. DTW (Dynamic Time Warping) Pronunciation Scoring
  static Future<Map<String, dynamic>> scorePronunciationDtw({
    required String audioPath,
    required String targetText,
  }) async {
    return _callAudioAlgorithm(
      '/api/v1/score-dtw',
      audioPath,
      targetText,
      'dtw',
    );
  }

  /// 2. HMM (Hidden Markov Model) Pronunciation Scoring
  static Future<Map<String, dynamic>> scorePronunciationHmm({
    required String audioPath,
    required String targetText,
  }) async {
    return _callAudioAlgorithm(
      '/api/v1/score-hmm',
      audioPath,
      targetText,
      'hmm',
    );
  }

  /// 3. Research / Custom Pronunciation Algorithm 3
  static Future<Map<String, dynamic>> scorePronunciationCustom3({
    required String audioPath,
    required String targetText,
  }) async {
    return _callAudioAlgorithm(
      '/api/v1/score-custom-3',
      audioPath,
      targetText,
      'pitch_contour',
    );
  }

  // ==========================================
  // SENTIMENT ANALYSIS (3 Algorithms)
  // ==========================================

  /// 4. Naive Bayes Sentiment Analysis
  static Future<Map<String, dynamic>> analyzeSentimentNaiveBayes(
    String text,
  ) async {
    return _callTextAlgorithm(
      '/api/v1/sentiment-naive-bayes',
      text,
      'naive_bayes',
    );
  }

  /// 5. Logistic Regression Sentiment Analysis
  static Future<Map<String, dynamic>> analyzeSentimentLogisticRegression(
    String text,
  ) async {
    return _callTextAlgorithm(
      '/api/v1/sentiment-logistic-regression',
      text,
      'logistic_regression',
    );
  }

  /// 6. Support Vector Machine (SVM) Sentiment Analysis
  static Future<Map<String, dynamic>> analyzeSentimentSvm(String text) async {
    return _callTextAlgorithm('/api/v1/sentiment-svm', text, 'svm');
  }

  // ==========================================
  // HELPER METHODS WITH LOCAL ML FALLBACK
  // ==========================================

  static Future<Map<String, dynamic>> _callAudioAlgorithm(
    String endpoint,
    String audioPath,
    String targetText,
    String algoMode,
  ) async {
    try {
      final connectivity = await Connectivity().checkConnectivity();
      final isOffline =
          connectivity.isEmpty ||
          connectivity.contains(ConnectivityResult.none);
      if (isOffline) {
        throw Exception('Offline mode');
      }

      final uri = Uri.parse(
        '$baseUrl$endpoint?target_text=${Uri.encodeComponent(targetText)}',
      );
      var request = http.MultipartRequest('POST', uri);

      if (audioPath.isNotEmpty && !kIsWeb) {
        request.files.add(
          await http.MultipartFile.fromPath('audio', audioPath),
        );
      }

      var streamedResponse = await request.send().timeout(
        const Duration(seconds: 10),
      );
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint(
        '[FastAPI] $endpoint error or offline: $e. Using dynamic LocalMlService fallback.',
      );
      final localScore =
          await LocalMlService.evaluatePronunciationFromFileWithConfig(
            audioPath,
            algoMode,
            phrase: targetText,
          );
      return {
        'score': localScore,
        'targetText': targetText,
        'message': 'Evaluated via Local ML engine offline',
        'isOfflineFallback': true,
      };
    }
  }

  static Future<Map<String, dynamic>> _callTextAlgorithm(
    String endpoint,
    String text,
    String modelMode,
  ) async {
    try {
      final connectivity = await Connectivity().checkConnectivity();
      final isOffline =
          connectivity.isEmpty ||
          connectivity.contains(ConnectivityResult.none);
      if (isOffline) {
        throw Exception('Offline mode');
      }

      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'text': text}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint(
        '[FastAPI] $endpoint error or offline: $e. Using LocalMlService classifier fallback.',
      );
      final result = LocalMlService.analyzeWithConfig(text, modelMode);
      return {
        'sentiment': result.sentiment.name,
        'confidence': result.confidenceScore,
        'message': 'Evaluated via Local ML engine offline',
        'isOfflineFallback': true,
      };
    }
  }
}
