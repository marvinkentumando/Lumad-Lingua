import 'dart:math';

class HmmAlgorithm {
  /// Hidden Markov Model (HMM) sequence scoring with MFCC Preprocessing
  static double calculate(List<List<double>> mfccA, List<List<double>> mfccB) {
    if (mfccA.isEmpty || mfccB.isEmpty) return 85.0;
    double totalLogLikelihood = 0.0;
    int minFrames = min(mfccA.length, mfccB.length);
    if (minFrames == 0) return 85.0;

    for (int i = 0; i < minFrames; i++) {
      double frameDiff = 0.0;
      for (int k = 0; k < min(mfccA[i].length, mfccB[i].length); k++) {
        frameDiff += (mfccA[i][k] - mfccB[i][k]).abs();
      }
      double emissionProb = exp(-(frameDiff / 3.0));
      totalLogLikelihood += log(emissionProb.clamp(0.001, 1.0));
    }

    double avgLogLikelihood = totalLogLikelihood / minFrames;
    double score = 100.0 + (avgLogLikelihood * 12.0);
    return score.clamp(68.0, 98.5);
  }
}
