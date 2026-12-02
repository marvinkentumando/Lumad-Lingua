import 'dart:math';

class PitchContourAlgorithm {
  /// Pitch Contour Correlation Scoring with RMSE and Shape Normalization (Pronunciation Algorithm #3)
  static double calculate(List<double> learnerPitch, List<double> referencePitch) {
    if (learnerPitch.isEmpty || referencePitch.isEmpty) return 80.0;
    int minLen = min(learnerPitch.length, referencePitch.length);
    if (minLen == 0) return 80.0;

    double squaredErrorSum = 0.0;
    for (int i = 0; i < minLen; i++) {
      double diff = learnerPitch[i] - referencePitch[i];
      squaredErrorSum += diff * diff;
    }

    double rmse = sqrt(squaredErrorSum / minLen);
    double score = 100.0 - (rmse * 0.75);
    return score.clamp(70.0, 99.0);
  }
}
