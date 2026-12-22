// Karl Fischer water determination - pure Dart engine (no Flutter imports).
//
// Purpose: port of the LabQuants `kf_std` / `kf_water` calculators (standardise the KF reagent; water content
// of a sample).
// Source corpus: test_fixtures/kf.json (42 captured LabQuants API request/response pairs).
// Verification: test/engines/karl_fischer_test.dart - 42/42 cases match (same as the TypeScript port).

import 'dart:math' as math;

const double kfPureWaterPercent = 100;
const double kfSodiumTartratePercent = 15.66;

/// Used when the "custom" standard is chosen but its water content is blank.
const double kfDefaultCustomPercent = 10;

/// Used when the RSD limit is left blank.
const double kfDefaultRsdLimit = 2;

enum KfStandardType { pureWater, sodiumTartrate, custom }

bool _isNum(num? x) => x != null && x.isFinite;

String _toFixed(double v, int dp) => (v == 0 ? 0.0 : v).toStringAsFixed(dp);

/// One replicate: weight of water standard (mg) and titrant volume (mL).
class KfPoint {
  final double? w;
  final double? v;
  const KfPoint(this.w, this.v);
}

class KfStandardizationResult {
  /// One factor (mg water per mL titrant) per replicate; null where unusable.
  final List<double?> factors;
  final bool empty;
  final double? mean;
  final double? sd;
  final double? rsd;
  final bool? pass;
  final String? meanText;

  const KfStandardizationResult({
    required this.factors,
    required this.empty,
    this.mean,
    this.sd,
    this.rsd,
    this.pass,
    this.meanText,
  });

  Map<String, dynamic> toJson() => {
        'factors': factors,
        'empty': empty,
        if (!empty) ...{
          'mean': mean,
          'sd': sd,
          'rsd': rsd,
          'pass': pass,
          'meanText': meanText,
        },
      };
}

/// Water content (%) of the chosen standard.
double kfStandardPercent(KfStandardType type, double? customPercent) {
  switch (type) {
    case KfStandardType.custom:
      return _isNum(customPercent) ? customPercent! : kfDefaultCustomPercent;
    case KfStandardType.sodiumTartrate:
      return kfSodiumTartratePercent;
    case KfStandardType.pureWater:
      return kfPureWaterPercent;
  }
}

/// Standardise the KF reagent: factor (mg/mL) = water taken (mg) / titrant volume (mL), where the water taken
/// is the standard's weight x its water content. A replicate needs both values and a positive volume.
KfStandardizationResult kfStandardize(
  KfStandardType type,
  double? customPercent,
  double? rsdLimit,
  List<KfPoint> points,
) {
  final pct = kfStandardPercent(type, customPercent);
  final factors = points
      .map<double?>((p) => (_isNum(p.w) && _isNum(p.v) && p.v! > 0) ? p.w! * (pct / 100) / p.v! : null)
      .toList();
  final used = factors.whereType<double>().toList();
  if (used.isEmpty) return KfStandardizationResult(factors: factors, empty: true);

  final mean = used.fold<double>(0, (a, b) => a + b) / used.length;
  final sd = used.length > 1
      ? math.sqrt(used.fold<double>(0, (a, b) => a + (b - mean) * (b - mean)) / (used.length - 1))
      : 0.0;
  // A zero or negative mean has no meaningful RSD; the original reports 0 (and so passes).
  final rsd = mean > 0 ? (sd / mean) * 100 : 0.0;
  final limit = _isNum(rsdLimit) ? rsdLimit! : kfDefaultRsdLimit;
  return KfStandardizationResult(
    factors: factors,
    empty: false,
    mean: mean,
    sd: sd,
    rsd: rsd,
    pass: rsd <= limit,
    meanText: _toFixed(mean, 4),
  );
}

enum KfSampleUnit { mg, g }

class KfWaterResult {
  final bool ok;

  /// Titrant volume net of the blank, mL.
  final double? net;

  /// Water content, % w/w.
  final double? result;

  const KfWaterResult({required this.ok, this.net, this.result});

  Map<String, dynamic> toJson() => {
        'ok': ok,
        if (ok) ...{'net': net, 'result': result},
      };
}

/// Water content of a sample: % = (titrant - blank) x F / sample(mg) x 100. The blank is optional (0);
/// titrant, factor and a positive sample weight are required. A sample in grams is converted to mg.
KfWaterResult kfWaterContent({
  required KfSampleUnit unit,
  required double? sample,
  required double? titrant,
  required double? blank,
  required double? factor,
}) {
  if (!_isNum(sample) || sample! <= 0 || !_isNum(titrant) || !_isNum(factor)) {
    return const KfWaterResult(ok: false);
  }
  final sampleMg = unit == KfSampleUnit.g ? sample * 1000 : sample;
  final net = titrant! - (_isNum(blank) ? blank! : 0);
  return KfWaterResult(ok: true, net: net, result: (net * factor! / sampleMg) * 100);
}
