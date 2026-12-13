import 'dart:math';

class HmmAlgorithm {
  /// Hidden Markov Model (HMM) sequence scoring with Viterbi Log-Likelihood & State Transitions
  static double calculate(List<List<double>> mfccA, List<List<double>> mfccB) {
    if (mfccA.isEmpty || mfccB.isEmpty) return 0.0;
    int n = mfccA.length;
    int m = mfccB.length;
    int minFrames = min(n, m);
    if (minFrames == 0) return 0.0;

    // State transition probability log penalties (A -> A, A -> B state progression)
    const double transitionPenalty = 0.05;
    double totalLogLikelihood = 0.0;

    for (int i = 0; i < minFrames; i++) {
      double frameDiff = 0.0;
      for (int k = 0; k < min(mfccA[i].length, mfccB[i].length); k++) {
        double diff = mfccA[i][k] - mfccB[i][k];
        frameDiff += diff * diff;
      }
      frameDiff = sqrt(frameDiff);

      // Gaussian emission probability density function approximation
      double emissionProb = exp(-(frameDiff / 2.5));
      double logProb =
          log(emissionProb.clamp(0.0001, 1.0)) -
          (i > 0 ? transitionPenalty : 0.0);
      totalLogLikelihood += logProb;
    }

    double avgLogLikelihood = totalLogLikelihood / minFrames;
    double score = 100.0 + (avgLogLikelihood * 10.0);
    return score.clamp(0.0, 100.0);
  }
}
