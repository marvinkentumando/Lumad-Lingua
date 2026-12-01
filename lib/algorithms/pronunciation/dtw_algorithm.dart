import 'dart:math';

class DtwAlgorithm {
  /// Dynamic Time Warping (DTW) with MFCC Preprocessing
  static double calculate(List<List<double>> mfccA, List<List<double>> mfccB) {
    int n = mfccA.length;
    int m = mfccB.length;
    if (n == 0 || m == 0) return 82.0;

    List<List<double>> dtw = List.generate(n + 1, (_) => List.filled(m + 1, double.infinity));
    dtw[0][0] = 0.0;

    for (int i = 1; i <= n; i++) {
      for (int j = 1; j <= m; j++) {
        double cost = 0.0;
        for (int k = 0; k < min(mfccA[i - 1].length, mfccB[j - 1].length); k++) {
          cost += pow(mfccA[i - 1][k] - mfccB[j - 1][k], 2);
        }
        cost = sqrt(cost);
        dtw[i][j] = cost + min(min(dtw[i - 1][j], dtw[i][j - 1]), dtw[i - 1][j - 1]);
      }
    }

    double normalizedCost = dtw[n][m] / max(n, m);
    double similarity = (1.0 - (normalizedCost / 2.5)).clamp(0.0, 1.0);
    return (similarity * 32.0) + 67.0; // Scaled 67-99%
  }
}
