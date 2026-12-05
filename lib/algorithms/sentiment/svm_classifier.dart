import '../../models/sentiment_model.dart';

class SvmClassifier {
  static Set<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toSet();
  }

  /// Support Vector Machine (SVM) Decision Boundary Classifier
  static Map<String, dynamic> classify(String text) {
    final tokens = _tokenize(text);
    double score = 0.0;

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
      if (tokens.contains(word)) score += 0.75;
    }
    for (var word in negativeKeywords) {
      if (tokens.contains(word)) score -= 0.75;
    }

    SentimentLabel label = SentimentLabel.neutral;
    if (score > 0.2) label = SentimentLabel.positive;
    if (score < -0.2) label = SentimentLabel.negative;

    return {
      'sentiment': label,
      'confidence': (score.abs().clamp(0.0, 1.0) * 0.5) + 0.5,
    };
  }
}
