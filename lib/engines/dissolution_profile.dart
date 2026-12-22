// Dissolution profile: % released per time point for a set of units, with the volume-withdrawn correction.
// Also holds the "working standard" preparation maths that the media addition / media change calculators share.
// Dart port of the TypeScript engine `dissolutionProfile.ts`, pinned against the LabQuants `dissolution_profile`
// calculator. Pure Dart, no Flutter imports.
//
// Source corpus: dissolution_profile.json (200 cases) -> test_fixtures/dissolution_profile.json.
// Verification: test/engines/dissolution_profile_test.dart - 200/200 (as the TypeScript port).
import 'dart:math' as math;

import 'js_compat_b.dart';

bool _isNum(double? x) => x != null && x.isFinite;
bool _positive(double? x) => x != null && x.isFinite && x > 0;

/// Parses a typed cell; empty or non-numeric text is "not entered" (null).
double? cell(Object? s) => parseCell(s);

class MeanSd {
  const MeanSd(this.mean, this.sd);
  final double mean, sd;
}

/// Mean and sample standard deviation (0 for an empty list or a single value).
MeanSd meanSd(List<double> v) {
  if (v.isEmpty) return const MeanSd(0, 0);
  final mean = v.fold<double>(0, (a, b) => a + b) / v.length;
  final sd = v.length > 1
      ? math.sqrt(v.fold<double>(0, (a, b) => a + (b - mean) * (b - mean)) / (v.length - 1))
      : 0.0;
  return MeanSd(mean, sd);
}

/// Working standard: weighed, corrected for purity and base/salt, then diluted through up to four steps.
class StandardPrep {
  const StandardPrep({this.wt, this.potency, this.mw1, this.mw2, this.dil1, this.ml2, this.dil2, this.ml3, this.dil3, this.ml4, this.dil4});

  final double? wt;

  /// Purity, %; an empty value is taken as 100.
  final double? potency;

  /// Molecular weight of the base and of the salt; the correction is base / salt when both are positive.
  final double? mw1, mw2;

  /// Made up to, mL, for the first step; the next steps take `ml` and make up to `dil`.
  final double? dil1, ml2, dil2, ml3, dil3, ml4, dil4;

  factory StandardPrep.fromJson(Map<String, dynamic> j) => StandardPrep(
        wt: cell(j['wt']),
        potency: cell(j['potency']),
        mw1: cell(j['mw1']),
        mw2: cell(j['mw2']),
        dil1: cell(j['dil1']),
        ml2: cell(j['ml2']),
        dil2: cell(j['dil2']),
        ml3: cell(j['ml3']),
        dil3: cell(j['dil3']),
        ml4: cell(j['ml4']),
        dil4: cell(j['dil4']),
      );
}

/// Standard concentration, mg/mL (0 when no weight). A first dilution that is entered but not positive gives 0;
/// a later step applies once its made-up volume is positive and a volume taken has been entered.
double standardConcentration(StandardPrep s) {
  if (!_isNum(s.wt)) return 0;
  final potency = _isNum(s.potency) ? s.potency! : 100.0;
  final salt = _positive(s.mw1) && _positive(s.mw2) ? s.mw1! / s.mw2! : 1.0;
  var c = s.wt! * (potency / 100) * salt;
  if (_isNum(s.dil1)) {
    if (s.dil1! <= 0) return 0;
    c /= s.dil1!;
  }
  for (final step in [
    [s.ml2, s.dil2],
    [s.ml3, s.dil3],
    [s.ml4, s.dil4],
  ]) {
    final ml = step[0], dil = step[1];
    if (_isNum(ml) && _positive(dil)) c *= ml! / dil!;
  }
  return c;
}

/// Dilution factor of a sample: made up to / taken per step. An empty volume taken counts as 1 and an empty
/// volume made up to as 1; a step whose volume taken is entered but not positive is left out.
double sampleFactor(List<List<double?>> steps) {
  var f = 1.0;
  for (final step in steps) {
    final ml = step[0], dil = step[1];
    if (_isNum(ml) && ml! <= 0) continue;
    f *= (_isNum(dil) ? dil! : 1.0) / (_isNum(ml) ? ml! : 1.0);
  }
  return f;
}

const double defaultMediaVolume = 900;

class DissolutionProfileInput {
  const DissolutionProfileInput({
    required this.std,
    required this.stdReadings,
    this.mediaVolume,
    this.labelClaim,
    this.sampleMl1,
    this.sampleDil1,
    this.sampleMl2,
    this.sampleDil2,
    this.withdrawn,
    required this.readings,
  });

  final StandardPrep std;
  final List<double?> stdReadings;
  final double? mediaVolume, labelClaim, sampleMl1, sampleDil1, sampleMl2, sampleDil2;

  /// Volume withdrawn at each time point, mL.
  final double? withdrawn;

  /// readings[time][unit]
  final List<List<double?>> readings;

  /// Builds the input from a LabQuants request body (typed text cells as strings).
  factory DissolutionProfileInput.fromJson(Map<String, dynamic> j) => DissolutionProfileInput(
        std: StandardPrep.fromJson((j['std'] as Map).cast<String, dynamic>()),
        stdReadings: ((j['stdReadings'] as List?) ?? const []).map(cell).toList(),
        mediaVolume: cell(j['mediaVolume']),
        labelClaim: cell(j['labelClaim']),
        sampleMl1: cell(j['sampleMl1']),
        sampleDil1: cell(j['sampleDil1']),
        sampleMl2: cell(j['sampleMl2']),
        sampleDil2: cell(j['sampleDil2']),
        withdrawn: cell(j['withdrawn']),
        readings: ((j['readings'] as List?) ?? const []).map((r) => (r as List).map(cell).toList()).toList(),
      );
}

class ProfileStat {
  const ProfileStat({required this.avg, required this.min, required this.max, required this.rsd});
  final double avg, min, max, rsd;
  Map<String, dynamic> toJson() => {'avg': avg, 'min': min, 'max': max, 'rsd': rsd};
}

class DissolutionProfileResult {
  const DissolutionProfileResult({
    required this.conc,
    required this.stdAverage,
    required this.stdSd,
    required this.stdRsd,
    required this.results,
    required this.stats,
  });
  final double conc, stdAverage, stdSd, stdRsd;

  /// % released, results[time][unit].
  final List<List<double>> results;
  final List<ProfileStat> stats;

  Map<String, dynamic> toJson() => {
        'conc': conc,
        'stdAverage': stdAverage,
        'stdSd': stdSd,
        'stdRsd': stdRsd,
        'results': results,
        'stats': stats.map((s) => s.toJson()).toList(),
      };
}

DissolutionProfileResult dissolutionProfile(DissolutionProfileInput i) {
  final conc = standardConcentration(i.std);
  final stdSample = meanSd(i.stdReadings.where((x) => _isNum(x) && x != 0).map((x) => x!).toList());
  final stdAverage = stdSample.mean;
  final stdSd = stdSample.sd;
  final stdRsd = stdAverage != 0 ? (stdSd / stdAverage) * 100 : 0.0;
  // An empty medium volume is taken as the usual 900 mL.
  final vol = _isNum(i.mediaVolume) ? math.max(i.mediaVolume!, 0.0) : defaultMediaVolume;
  final lc = _positive(i.labelClaim) ? i.labelClaim! : 0.0;
  final w = _isNum(i.withdrawn) ? i.withdrawn! : 0.0;
  final factor = sampleFactor([
    [i.sampleMl1, i.sampleDil1],
    [i.sampleMl2, i.sampleDil2],
  ]);
  final ready = conc > 0 && stdAverage > 0 && vol > 0 && lc > 0;

  final units = i.readings.fold<int>(0, (m, r) => math.max(m, r.length));
  final carried = List<double>.filled(units, 0);
  final results = <List<double>>[];
  for (final row in i.readings) {
    final out = <double>[];
    for (var u = 0; u < units; u++) {
      final r = u < row.length ? row[u] : null;
      final c = ready && _positive(r) ? (r! / stdAverage) * conc * factor : 0.0;
      out.add(ready ? ((c * vol + w * carried[u]) / lc) * 100 : 0.0);
      carried[u] += c;
    }
    results.add(out);
  }
  final stats = results.map((row) {
    final pos = row.where((x) => x != 0).toList();
    final s = meanSd(pos);
    return ProfileStat(
      avg: s.mean,
      min: row.isNotEmpty ? row.reduce(math.min) : 0,
      max: row.isNotEmpty ? row.reduce(math.max) : 0,
      rsd: s.mean != 0 ? (s.sd / s.mean) * 100 : 0,
    );
  }).toList();
  return DissolutionProfileResult(conc: conc, stdAverage: stdAverage, stdSd: stdSd, stdRsd: stdRsd, results: results, stats: stats);
}
