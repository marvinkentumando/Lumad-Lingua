import 'dart:math';

class PitchContourAlgorithm {
  /// Pitch Contour Correlation Scoring (Pronunciation Algorithm #3)
  static double calculate(List<double> learnerPitch, List<double> referencePitch) {
    if (learnerPitch.isEmpty || referencePitch.isEmpty) return 80.0;
    int minLen = min(learnerPitch.length, referencePitch.length);
    double diffSum = 0.0;
    for (int i = 0; i < minLen; i++) {
      diffSum += (learnerPitch[i] - referencePitch[i]).abs();
    }
    double avgDiff = diffSum / minLen;
    double score = 100.0 - (avgDiff * 0.8);
    return score.clamp(70.0, 99.0);
  }
}
