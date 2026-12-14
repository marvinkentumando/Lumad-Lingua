import 'dart:math';

class DtwAlgorithm {
  /// Dynamic Time Warping (DTW) with MFCC Preprocessing and Sakoe-Chiba Band Optimization
  static double calculate(List<List<double>> mfccA, List<List<double>> mfccB) {
    int n = mfccA.length;
    int m = mfccB.length;
    if (n == 0 || m == 0) return 0.0;

    List<List<double>> dtw = List.generate(
      n + 1,
      (_) => List.filled(m + 1, double.infinity),
    );
    dtw[0][0] = 0.0;

    // Sakoe-Chiba band radius for warp window optimization
    int window = max(1, (n - m).abs() + 2);

    for (int i = 1; i <= n; i++) {
      int jStart = max(1, i - window);
      int jEnd = min(m, i + window);
      for (int j = jStart; j <= jEnd; j++) {
        double cost = 0.0;
        for (
          int k = 0;
          k < min(mfccA[i - 1].length, mfccB[j - 1].length);
          k++
        ) {
          double weight = k == 0
              ? 1.5
              : (k < 4 ? 1.2 : 1.0); // Weight lower MFCC coefficients more
          double diff = mfccA[i - 1][k] - mfccB[j - 1][k];
          cost += weight * (diff * diff);
        }
        cost = sqrt(cost);
        dtw[i][j] =
            cost + min(min(dtw[i - 1][j], dtw[i][j - 1]), dtw[i - 1][j - 1]);
      }
    }

    double finalCost = dtw[n][m].isFinite ? dtw[n][m] : 0.0;
    if (!dtw[n][m].isFinite) {
      final validCosts = dtw[n].where((c) => c.isFinite);
      finalCost = validCosts.isNotEmpty
          ? validCosts.reduce((a, b) => a < b ? a : b)
          : (n * 1.5);
    }
    double normalizedCost = finalCost / max(n, m);
    double similarity = (1.0 - (normalizedCost / 2.5)).clamp(0.0, 1.0);
    return (similarity * 100.0).clamp(0.0, 100.0);
  }
}
