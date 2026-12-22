// Descriptive statistics with a t-based confidence interval and bracketing (BKT) evaluation - pure Dart engine
// (no Flutter imports).
//
// Purpose: port of the LabQuants `statistics` calculator. The confidence interval deliberately uses the original's
// coarse Student-t table (exact for 1-9 df, then one value per band), not the exact quantile.
// Source corpus: test_fixtures/statistics.json (158 captured LabQuants API request/response pairs).
// Verification: test/engines/statistics_test.dart - 158/158 cases match (same as the TypeScript port).

import 'dart:math' as math;

bool _isNum(num? x) => x != null && x.isFinite;

const Map<int, List<double>> _tExact = {
  // df 1..9
  90: [6.314, 2.92, 2.353, 2.132, 2.015, 1.943, 1.895, 1.86, 1.833],
  95: [12.706, 4.303, 3.182, 2.776, 2.571, 2.447, 2.365, 2.306, 2.262],
  99: [63.657, 9.925, 5.841, 4.604, 4.032, 3.707, 3.499, 3.355, 3.25],
};

/// Values for df 10, 15, 20, 30: used for 10-12, 13-17, 18-24 and 25+ degrees of freedom.
const Map<int, List<double>> _tBands = {
  90: [1.812, 1.753, 1.725, 1.697],
  95: [2.228, 2.131, 2.086, 2.042],
  99: [3.169, 2.947, 2.845, 2.75],
};

/// Any confidence level other than 90, 95 and 99 uses this multiplier, whatever the sample size.
const double tFallback = 2;
const double defaultConfidence = 95;
const List<int> supportedConfidence = [90, 95, 99];
const String msgNoPoints = 'Please enter at least one point value';

double tCritical(double confidence, int n) {
  if (confidence != confidence.truncateToDouble()) return tFallback;
  final key = confidence.toInt();
  final exact = _tExact[key];
  if (exact == null) return tFallback;
  final df = n - 1;
  if (df <= 9) return exact[df - 1];
  final bands = _tBands[key]!;
  return df <= 12 ? bands[0] : df <= 17 ? bands[1] : df <= 24 ? bands[2] : bands[3];
}

class BracketResult {
  final double mean;
  final double sd;

  /// %RSD of the data points together with this bracketing value; null when the mean is zero.
  final double? rsd;

  const BracketResult(this.mean, this.sd, this.rsd);

  Map<String, dynamic> toJson() => {'mean': mean, 'stdDev': sd, 'rsd': rsd};
}

class StatisticsResult {
  final bool ok;
  final String? message;
  final int? n;
  final double? mean;
  final double? min;
  final double? max;
  final double? range;
  final double? sd;

  /// Signed, as in the original; null when the mean is zero.
  final double? rsd;
  final double? ci;
  final double? lower;
  final double? upper;
  final List<BracketResult> bkt;

  const StatisticsResult({
    required this.ok,
    this.message,
    this.n,
    this.mean,
    this.min,
    this.max,
    this.range,
    this.sd,
    this.rsd,
    this.ci,
    this.lower,
    this.upper,
    this.bkt = const [],
  });

  Map<String, dynamic> toJson() => ok
      ? {
          'n': n,
          'mean': mean,
          'min': min,
          'max': max,
          'range': range,
          'stdDev': sd,
          'rsd': rsd,
          'ci': ci,
          'lower': lower,
          'upper': upper,
          'bkt': bkt.map((b) => b.toJson()).toList(),
        }
      : {'message': message};
}

({double mean, double sd}) _meanSd(List<double> v) {
  final mean = v.fold<double>(0, (a, b) => a + b) / v.length;
  final sd = v.length > 1
      ? math.sqrt(v.fold<double>(0, (a, b) => a + (b - mean) * (b - mean)) / (v.length - 1))
      : 0.0;
  return (mean: mean, sd: sd);
}

double? _rsdOf(double mean, double sd) => mean != 0 ? (sd / mean) * 100 : null;

/// Mean, sample SD, %RSD, range and the t confidence interval of the entered points, plus each bracketing value
/// evaluated together with all the points. Blank entries are ignored; `skip[i]` drops point i. [confidence] is a
/// percentage; null means the default (95).
StatisticsResult statistics(
  List<double?> points, {
  List<double?> bkt = const [],
  double? confidence,
  List<bool> skip = const [],
}) {
  final v = <double>[];
  for (var i = 0; i < points.length; i++) {
    final p = points[i];
    final skipped = i < skip.length && skip[i];
    if (_isNum(p) && !skipped) v.add(p!);
  }
  if (v.isEmpty) return const StatisticsResult(ok: false, message: msgNoPoints);
  final conf = _isNum(confidence) ? confidence! : defaultConfidence;
  final ms = _meanSd(v);
  final mn = v.reduce(math.min);
  final mx = v.reduce(math.max);
  final ci = v.length > 1 ? tCritical(conf, v.length) * (ms.sd / math.sqrt(v.length.toDouble())) : 0.0;
  return StatisticsResult(
    ok: true,
    n: v.length,
    mean: ms.mean,
    min: mn,
    max: mx,
    range: mx - mn,
    sd: ms.sd,
    rsd: _rsdOf(ms.mean, ms.sd),
    ci: ci,
    lower: ms.mean - ci,
    upper: ms.mean + ci,
    bkt: bkt.whereType<double>().where((b) => b.isFinite).map((b) {
      final m = _meanSd([...v, b]);
      return BracketResult(m.mean, m.sd, _rsdOf(m.mean, m.sd));
    }).toList(),
  );
}
