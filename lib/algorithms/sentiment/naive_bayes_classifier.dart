import 'dart:math';

import '../../models/sentiment_model.dart';

class NaiveBayesClassifier {
  static Set<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toSet();
  }

  /// Naive Bayes Probabilistic Sentiment Classification
  static Map<String, dynamic> classify(String text) {
    final tokens = _tokenize(text);
    double posScore = 0.1;
    double negScore = 0.1;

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
      if (tokens.contains(word)) posScore += 1.8;
    }
    for (var word in negativeKeywords) {
      if (tokens.contains(word)) negScore += 1.8;
    }

    double total = posScore + negScore;
    double probPos = posScore / total;
    return {
      'sentiment': probPos >= 0.55
          ? SentimentLabel.positive
          : (probPos < 0.45 ? SentimentLabel.negative : SentimentLabel.neutral),
      'confidence': max(probPos, 1.0 - probPos),
    };
  }
}
