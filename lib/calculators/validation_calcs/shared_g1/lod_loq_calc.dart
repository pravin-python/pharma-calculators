/// ICH Q2 detection / quantitation limits from a calibration line: LOD = 3.3 sigma / S and LOQ = 10 sigma / S,
/// with sigma either the residual standard deviation of the regression or the standard error of its y-intercept.
/// The fit and the default (residual SD) limits come from `engines/lod_loq.dart`, verified against the live lod_loq corpus.
library;

import 'dart:math' as math;

import '../../../engines/lod_loq.dart' show lodLoqFit;

enum SigmaBasis {
  residualSd('Residual SD of the regression (Sy/x)'),
  interceptSe('Standard error of the y-intercept');

  const SigmaBasis(this.label);
  final String label;
}

/// One calibration level with the fitted value and residual.
class CalibrationPoint {
  const CalibrationPoint(this.conc, this.response, this.fitted);
  final double conc;
  final double response;
  final double fitted;
  double get residual => response - fitted;

  /// Residual as % of the response (null for a zero response).
  double? get residualPct => response == 0 ? null : residual / response * 100;
}

class LodLoqResult {
  const LodLoqResult({
    required this.points,
    required this.slope,
    required this.intercept,
    required this.r,
    required this.r2,
    required this.syx,
    required this.rss,
    required this.sigma,
    required this.lod,
    required this.loq,
  });
  final List<CalibrationPoint> points;
  final double slope;
  final double intercept;
  final double r;
  final double r2;
  final double syx;
  final double rss;
  final double sigma;
  final double lod;
  final double loq;
}

const String msgTooFewLevels = 'Enter at least 3 levels with a concentration and a response.';
const String msgBadSlope = 'The slope of the calibration line must be positive to work out LOD and LOQ.';

/// Fits the line through ([conc], [response]) and works out the limits. Returns the result or an error message.
({LodLoqResult? result, String? error}) computeLodLoq(List<double> conc, List<double> response, SigmaBasis basis) {
  if (conc.length < 3) return (result: null, error: msgTooFewLevels);
  final reg = lodLoqFit(conc, response);
  if (reg == null) return (result: null, error: msgTooFewLevels);
  if (reg.slope <= 0) return (result: null, error: msgBadSlope);
  final n = conc.length;
  final xMean = conc.reduce((a, b) => a + b) / n;
  final sxx = conc.fold<double>(0, (a, x) => a + (x - xMean) * (x - xMean));
  final sigma = switch (basis) {
    SigmaBasis.residualSd => reg.residualSd,
    SigmaBasis.interceptSe => reg.residualSd * math.sqrt(1 / n + xMean * xMean / sxx),
  };
  return (
    result: LodLoqResult(
      points: [for (var i = 0; i < n; i++) CalibrationPoint(conc[i], response[i], reg.slope * conc[i] + reg.intercept)],
      slope: reg.slope,
      intercept: reg.intercept,
      r: reg.correlation,
      r2: reg.r2,
      syx: reg.residualSd,
      rss: reg.rss,
      sigma: sigma,
      lod: basis == SigmaBasis.residualSd ? reg.lod : 3.3 * sigma / reg.slope,
      loq: basis == SigmaBasis.residualSd ? reg.loq : 10 * sigma / reg.slope,
    ),
    error: null,
  );
}
