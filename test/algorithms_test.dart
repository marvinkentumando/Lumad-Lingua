import 'package:flutter_test/flutter_test.dart';
import 'package:lumad_lingua/algorithms/pronunciation/dtw_algorithm.dart';
import 'package:lumad_lingua/algorithms/pronunciation/hmm_algorithm.dart';
import 'package:lumad_lingua/algorithms/pronunciation/pitch_contour_algorithm.dart';
import 'package:lumad_lingua/algorithms/sentiment/naive_bayes_classifier.dart';
import 'package:lumad_lingua/algorithms/sentiment/svm_classifier.dart';
import 'package:lumad_lingua/algorithms/sentiment/logistic_regression_classifier.dart';
import 'package:lumad_lingua/models/sentiment_model.dart';

void main() {
  group('100% Local & Offline Algorithms Test Suite', () {
    test('1. DTW Pronunciation Algorithm Test (Normal & Edge Case)', () {
      final mfccA = List.generate(5, (_) => List.filled(13, 0.5));
      final mfccB = List.generate(5, (_) => List.filled(13, 0.52));
      final score = DtwAlgorithm.calculate(mfccA, mfccB);
      expect(score, greaterThanOrEqualTo(0.0));
      expect(score, lessThanOrEqualTo(100.0));

      // Edge case: empty input
      final emptyScore = DtwAlgorithm.calculate([], []);
      expect(emptyScore, equals(0.0));
    });

    test('2. HMM Pronunciation Algorithm Test (Normal & Edge Case)', () {
      final mfccA = List.generate(5, (_) => List.filled(13, 0.4));
      final mfccB = List.generate(5, (_) => List.filled(13, 0.45));
      final score = HmmAlgorithm.calculate(mfccA, mfccB);
      expect(score, greaterThanOrEqualTo(0.0));
      expect(score, lessThanOrEqualTo(100.0));

      // Edge case: empty input
      final emptyScore = HmmAlgorithm.calculate([], []);
      expect(emptyScore, equals(0.0));
    });

    test(
      '3. Pitch Contour Pronunciation Algorithm Test (Normal & Edge Case)',
      () {
        final pitchA = [50.0, 55.0, 60.0, 65.0];
        final pitchB = [51.0, 54.0, 61.0, 64.0];
        final score = PitchContourAlgorithm.calculate(pitchA, pitchB);
        expect(score, greaterThanOrEqualTo(0.0));
        expect(score, lessThanOrEqualTo(100.0));

        // Edge case: empty input
        final emptyScore = PitchContourAlgorithm.calculate([], []);
        expect(emptyScore, equals(0.0));
      },
    );

    test('4. Naive Bayes Sentiment Classifier Test (Positive & Negative)', () {
      final posResult = NaiveBayesClassifier.classify(
        'Madyaw na salamat sa tanan',
      );
      expect(posResult['sentiment'], equals(SentimentLabel.positive));

      final negResult = NaiveBayesClassifier.classify('samok gubat away');
      expect(negResult['sentiment'], equals(SentimentLabel.negative));
    });

    test(
      '5. Support Vector Machine (SVM) Sentiment Test (Positive & Negative)',
      () {
        final posResult = SvmClassifier.classify('Marayaw na maayo');
        expect(posResult['sentiment'], equals(SentimentLabel.positive));

        final negResult = SvmClassifier.classify('pait masakit kasubo');
        expect(negResult['sentiment'], equals(SentimentLabel.negative));
      },
    );

    test('6. Logistic Regression Sentiment Test (Positive & Negative)', () {
      final posResult = LogisticRegressionClassifier.classify('Madyaw gayod');
      expect(posResult['sentiment'], equals(SentimentLabel.positive));

      final negResult = LogisticRegressionClassifier.classify('gubat pait');
      expect(negResult['sentiment'], equals(SentimentLabel.negative));
    });
  });
}
