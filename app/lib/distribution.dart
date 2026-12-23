import 'dart:math' as math;

/// Normal fit using the population variance of the displayed samples.
class Gaussian {
  final double mean, sigma;
  const Gaussian._(this.mean, this.sigma);

  factory Gaussian.fit(List<double> values) {
    if (values.isEmpty) throw ArgumentError('No samples');
    var mean = 0.0, sum = 0.0;
    var count = 0;
    for (final value in values) {
      final delta = value - mean;
      mean += delta / ++count;
      sum += delta * (value - mean);
    }
    return Gaussian._(mean, math.sqrt(sum / count));
  }

  // Constant samples have a point mass, drawn separately from continuous fits.
  double get peak => sigma == 0 ? 0 : 1 / (sigma * math.sqrt(2 * math.pi));

  double density(double value) {
    if (sigma == 0) return 0;
    final z = (value - mean) / sigma;
    return peak * math.exp(-0.5 * z * z);
  }
}
