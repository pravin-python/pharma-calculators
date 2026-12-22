// Content uniformity of dosage units and the USP <905> acceptance value (AV) - pure Dart engine (no Flutter).
//
// Purpose: port of the LabQuants `content_uniformity` calculator (full content uniformity from HPLC peak areas,
// and weight variation); the "direct AV" screen applies the same acceptanceValue() to assays typed in.
// Source corpus: test_fixtures/content_uniformity.json (221 captured LabQuants API request/response pairs).
// Verification: test/engines/uniformity_test.dart - 221/221 cases match (same as the TypeScript port).

import 'dart:math' as math;

bool _isNum(num? x) => x != null && x.isFinite;
bool _positive(num? x) => _isNum(x) && x! > 0;

const double l1AvLimit = 15;
const double l2AvLimit = 25;

/// Units at which the second stage (L2) applies, and whose k is the minimum.
const int l2Units = 30;

/// Allowed spread around M for each unit in stage L2: 0.75 M to 1.25 M.
const double l2UnitBand = 0.25;

/// The acceptance-value constant k: 2.4 up to 10 units, falling by 0.02 per unit to 2.0 at 30.
double acceptanceK(int units) {
  if (units <= 10) return 2.4;
  if (units >= l2Units) return 2;
  return 2.4 - 0.02 * (units - 10);
}

class AcceptanceSummary {
  final double mean;
  final double sd;
  final double rsd;

  /// Reference value M: the mean, held inside 98.5 - 101.5.
  final double m;
  final double k;
  final double av;
  final bool passed;

  /// The stage the result is judged against: L1 below 30 units, L2 from 30.
  final String stage;

  const AcceptanceSummary({
    required this.mean,
    required this.sd,
    required this.rsd,
    required this.m,
    required this.k,
    required this.av,
    required this.passed,
    required this.stage,
  });

  Map<String, dynamic> toJson() => {
        'mean': mean,
        'sd': sd,
        'rsd': rsd,
        'm': m,
        'k': k,
        'av': av,
        'passed': passed,
        'stage': stage,
      };
}

/// USP <905>: AV = |M - mean| + k x s. Stage L1 (< 30 units) passes with AV <= 15; stage L2 (30 units) passes
/// with AV <= 25 and every unit between 0.75 M and 1.25 M. Null when there are no assays.
AcceptanceSummary? acceptanceValue(List<double> assays) {
  final v = assays;
  if (v.isEmpty) return null;
  final n = v.length;
  final mean = v.fold<double>(0, (a, b) => a + b) / n;
  final sd = n > 1 ? math.sqrt(v.fold<double>(0, (a, b) => a + (b - mean) * (b - mean)) / (n - 1)) : 0.0;
  final m = mean < 98.5 ? 98.5 : (mean > 101.5 ? 101.5 : mean);
  final k = acceptanceK(n);
  final av = (m - mean).abs() + k * sd;
  final stage = n >= l2Units ? 'L2' : 'L1';
  final passed = stage == 'L1'
      ? av <= l1AvLimit
      : av <= l2AvLimit && v.every((x) => x >= (1 - l2UnitBand) * m && x <= (1 + l2UnitBand) * m);
  return AcceptanceSummary(
    mean: mean,
    sd: sd,
    rsd: (sd / mean) * 100,
    m: m,
    k: k,
    av: av,
    passed: passed,
    stage: stage,
  );
}

// -- the calculator ---------------------------------------------------------------------------------------

enum UniformityMode { fullContentUniformity, weightVariation }

class WorkingStandard {
  /// Purity of the standard, %.
  final double? potency;

  /// Molecular weight of the base and of the salt: the weighed salt is corrected by base / salt.
  final double? molWt1;
  final double? molWt2;

  /// Stock weight, mg, and the volume it is made up to, mL.
  final double? stdWt1;
  final double? stdDil1;

  /// Dilution steps: volume taken and volume made up to, mL; a step missing either value is skipped.
  final double? stdVol2;
  final double? stdDil2;
  final double? stdVol3;
  final double? stdDil3;
  final double? stdVol4;
  final double? stdDil4;

  const WorkingStandard({
    this.potency,
    this.molWt1,
    this.molWt2,
    this.stdWt1,
    this.stdDil1,
    this.stdVol2,
    this.stdDil2,
    this.stdVol3,
    this.stdDil3,
    this.stdVol4,
    this.stdDil4,
  });
}

class UniformityUnit {
  final double? weight;
  final List<double?> readings;
  const UniformityUnit({this.weight, this.readings = const []});
}

class UniformityInput {
  final UniformityMode mode;
  final double? labelClaim;

  /// Units the stage needs (10 for L1, 30 for L2); the summary waits until that many are calculable.
  final double? unitsToAnalyze;

  /// Weight variation: composite (mean) assay, %.
  final double? compositeAssay;
  final WorkingStandard std;
  final List<double?> stdReadings;
  final double? sampleDil1;
  final double? sampleVol2;
  final double? sampleDil2;
  final double? sampleVol3;
  final double? sampleDil3;
  final List<UniformityUnit> units;

  const UniformityInput({
    required this.mode,
    this.labelClaim,
    this.unitsToAnalyze,
    this.compositeAssay,
    this.std = const WorkingStandard(),
    this.stdReadings = const [],
    this.sampleDil1,
    this.sampleVol2,
    this.sampleDil2,
    this.sampleVol3,
    this.sampleDil3,
    this.units = const [],
  });
}

class StandardStats {
  final double concentration;
  final double avgReading;
  final double sd;
  final double rsd;
  const StandardStats(this.concentration, this.avgReading, this.sd, this.rsd);
}

class UnitResult {
  final double? avgReading;
  final double mgPerUnit;
  final double assay;
  const UnitResult({this.avgReading, required this.mgPerUnit, required this.assay});

  Map<String, dynamic> toJson() => {
        if (avgReading != null) 'avgReading': avgReading,
        'mgPerUnit': mgPerUnit,
        'assay': assay,
      };
}

class UniformityResult {
  final StandardStats? std;
  final List<UnitResult> units;
  final AcceptanceSummary? summary;
  const UniformityResult({this.std, required this.units, this.summary});

  Map<String, dynamic> toJson() => {
        if (std != null)
          'std': {
            'concentration': std!.concentration,
            'avgReading': std!.avgReading,
            'stdDev': std!.sd,
            'rsd': std!.rsd,
          },
        'units': units.map((u) => u.toJson()).toList(),
        'summary': summary?.toJson(),
      };
}

({double mean, double sd}) _meanSd(List<double> v) {
  if (v.isEmpty) return (mean: 0.0, sd: 0.0);
  final mean = v.fold<double>(0, (a, b) => a + b) / v.length;
  final sd = v.length > 1
      ? math.sqrt(v.fold<double>(0, (a, b) => a + (b - mean) * (b - mean)) / (v.length - 1))
      : 0.0;
  return (mean: mean, sd: sd);
}

/// Working-standard concentration, mg/mL.
double standardConcentration(WorkingStandard s) {
  if (!_positive(s.stdWt1) || !_positive(s.stdDil1)) return 0;
  final potency = _isNum(s.potency) ? s.potency! : 0.0;
  final salt = (_positive(s.molWt2) && _isNum(s.molWt1)) ? s.molWt1! / s.molWt2! : 1.0;
  var c = (s.stdWt1! / s.stdDil1!) * (potency / 100) * salt;
  for (final step in [
    [s.stdVol2, s.stdDil2],
    [s.stdVol3, s.stdDil3],
    [s.stdVol4, s.stdDil4],
  ]) {
    final vol = step[0];
    final dil = step[1];
    if (_positive(vol) && _positive(dil)) c = c * (vol! / dil!);
  }
  return c;
}

UniformityResult contentUniformity(UniformityInput input) {
  final label = _isNum(input.labelClaim) ? input.labelClaim! : 0.0;
  late final List<UnitResult> units;
  StandardStats? std;

  if (input.mode == UniformityMode.weightVariation) {
    final weights = input.units.map((u) => u.weight).where(_positive).map((w) => w!).toList();
    final avgW = weights.isNotEmpty ? weights.fold<double>(0, (a, b) => a + b) / weights.length : 0.0;
    final comp = _isNum(input.compositeAssay) ? input.compositeAssay! : 0.0;
    units = input.units.map((u) {
      final w = _isNum(u.weight) ? u.weight! : 0.0;
      final assay = avgW > 0 ? (w * comp) / avgW : 0.0;
      return UnitResult(mgPerUnit: (assay * label) / 100, assay: assay);
    }).toList();
  } else {
    final conc = standardConcentration(input.std);
    final readings = input.stdReadings.where(_positive).map((r) => r!).toList();
    final ms = _meanSd(readings);
    final avg = ms.mean;
    std = StandardStats(conc, avg, ms.sd, avg > 0 ? (ms.sd / avg) * 100 : 0.0);
    var factor = _positive(input.sampleDil1) ? input.sampleDil1! : 0.0;
    for (final step in [
      [input.sampleVol2, input.sampleDil2],
      [input.sampleVol3, input.sampleDil3],
    ]) {
      final vol = step[0];
      final dil = step[1];
      // A dilution step is in play once it has a made-up volume; with no volume taken it cannot be calculated.
      if (_positive(dil)) factor = _positive(vol) ? factor * (dil! / vol!) : 0.0;
    }
    units = input.units.map((u) {
      final r = u.readings.where(_positive).map((x) => x!).toList();
      final unitAvg = r.isNotEmpty ? r.fold<double>(0, (a, b) => a + b) / r.length : 0.0;
      final mg = (avg > 0 && unitAvg > 0) ? (unitAvg / avg) * (conc * factor) : 0.0;
      return UnitResult(avgReading: unitAvg, mgPerUnit: mg, assay: label > 0 ? (mg / label) * 100 : 0.0);
    }).toList();
  }

  // The summary waits until as many units as the stage needs could be calculated. Weight variation then averages
  // every row as entered; the HPLC route leaves out the rows that could not be calculated.
  final needed = _isNum(input.unitsToAnalyze) ? input.unitsToAnalyze! : 0.0;
  final calculated = units.where((u) => u.assay > 0).length;
  final pool = input.mode == UniformityMode.weightVariation
      ? units.map((u) => u.assay).toList()
      : units.map((u) => u.assay).where((a) => a > 0).toList();
  final summary = (calculated > 0 && calculated >= needed) ? acceptanceValue(pool) : null;
  return UniformityResult(std: std, units: units, summary: summary);
}
