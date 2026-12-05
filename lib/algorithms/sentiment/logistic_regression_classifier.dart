import 'dart:math';

import '../../models/sentiment_model.dart';

class LogisticRegressionClassifier {
  static Set<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toSet();
  }

  /// Logistic Regression Probabilistic Activation Classifier
  static Map<String, dynamic> classify(String text) {
    final tokens = _tokenize(text);
    double z = 0.0;

    final positiveKeywords = {
      'madyaw',
      'marayaw',
      'salamat',
      'maayo',
      'gayod',
      'tinuod',
      'mauswagon',
      'kalinaw',
      'amigo',
    };
    final negativeKeywords = {
      'samok',
      'gubat',
      'pait',
      'buang',
      'masakit',
      'way',
      'kasubo',
      'away',
    };

    for (var word in positiveKeywords) {
      if (tokens.contains(word)) z += 1.2;
    }
    for (var word in negativeKeywords) {
      if (tokens.contains(word)) z -= 1.2;
    }

    double probPos = 1.0 / (1.0 + exp(-z));
    return {
      'sentiment': probPos >= 0.5
          ? SentimentLabel.positive
          : (probPos < 0.4 ? SentimentLabel.negative : SentimentLabel.neutral),
      'confidence': max(probPos, 1.0 - probPos),
    };
  }
}
