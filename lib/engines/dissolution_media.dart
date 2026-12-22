// Dissolution in two or three media (media addition and media change). Dart port of the TypeScript engine
// `dissolutionMedia.ts`, pinned against the LabQuants `dissolution_media_addition` / `dissolution_media_change`
// calculators. Pure Dart, no Flutter imports.
//
// Source corpus: dissolution_media_addition.json (151 cases), dissolution_media_change.json (151 cases)
//   -> test_fixtures/ (same names; 1.5 MB each, kept whole).
// Verification: test/engines/dissolution_media_test.dart - 151/151 and 151/151 (as the TypeScript port).
import 'dart:math' as math;

import 'dissolution_profile.dart' show meanSd;
import 'js_compat_b.dart';

bool _isNum(double? x) => x != null && x.isFinite;
bool _positive(double? x) => x != null && x.isFinite && x > 0;

/// 'addition' | 'change'
const String modeAddition = 'addition';
const String modeChange = 'change';

class TimePointInput {
  const TimePointInput({this.timeInMedia, this.limitNlt, this.limitNmt, required this.areas});
  final double? timeInMedia, limitNlt, limitNmt;

  /// One area per vessel.
  final List<double?> areas;
}

class MediaStageInput {
  const MediaStageInput({
    required this.name,
    this.volumeMl,
    this.withdrawnMl,
    required this.replaceVol,
    required this.addEarlierRelease,
    this.startTotalTime,
    this.sampleDilMlTaken,
    this.sampleDilToMl,
    this.calcAgainstMedia,
    this.potency,
    this.mwBase,
    this.mwSalt,
    this.stdWt,
    this.stdDil1,
    this.stdMl2,
    this.stdDil2,
    this.stdMl3,
    this.stdDil3,
    this.stdMl4,
    this.stdDil4,
    required this.stdAreas,
    required this.bktAreas,
    required this.timePoints,
  });

  final String name;
  final double? volumeMl, withdrawnMl;
  final bool replaceVol, addEarlierRelease;
  final double? startTotalTime, sampleDilMlTaken, sampleDilToMl;

  /// Which medium's standard is used for the calculation, 1-based. Only a real number counts (as in the original).
  final double? calcAgainstMedia;
  final double? potency, mwBase, mwSalt, stdWt, stdDil1, stdMl2, stdDil2, stdMl3, stdDil3, stdMl4, stdDil4;
  final List<double?> stdAreas, bktAreas;
  final List<TimePointInput> timePoints;

  factory MediaStageInput.fromJson(Map<String, dynamic> j) => MediaStageInput(
        name: (j['name'] ?? '').toString(),
        volumeMl: parseCell(j['volumeMl']),
        withdrawnMl: parseCell(j['withdrawnMl']),
        replaceVol: j['replaceVol'] == true,
        addEarlierRelease: j['addEarlierRelease'] == true,
        startTotalTime: parseCell(j['startTotalTime']),
        sampleDilMlTaken: parseCell(j['sampleDilMlTaken']),
        sampleDilToMl: parseCell(j['sampleDilToMl']),
        calcAgainstMedia: j['calcAgainstMedia'] is num ? (j['calcAgainstMedia'] as num).toDouble() : null,
        potency: parseCell(j['potency']),
        mwBase: parseCell(j['mwBase']),
        mwSalt: parseCell(j['mwSalt']),
        stdWt: parseCell(j['stdWt']),
        stdDil1: parseCell(j['stdDil1']),
        stdMl2: parseCell(j['stdMl2']),
        stdDil2: parseCell(j['stdDil2']),
        stdMl3: parseCell(j['stdMl3']),
        stdDil3: parseCell(j['stdDil3']),
        stdMl4: parseCell(j['stdMl4']),
        stdDil4: parseCell(j['stdDil4']),
        stdAreas: ((j['stdAreas'] as List?) ?? const []).map(parseCell).toList(),
        bktAreas: ((j['bktAreas'] as List?) ?? const []).map(parseCell).toList(),
        timePoints: ((j['timePoints'] as List?) ?? const []).map((t) {
          final m = t as Map;
          return TimePointInput(
            timeInMedia: parseCell(m['timeInMedia']),
            limitNlt: parseCell(m['limitNlt']),
            limitNmt: parseCell(m['limitNmt']),
            areas: ((m['areas'] as List?) ?? const []).map(parseCell).toList(),
          );
        }).toList(),
      );
}

class MediaInput {
  const MediaInput({
    required this.mode,
    this.labelClaim,
    this.units,
    this.numMedia,
    required this.timeUnit,
    required this.dpReported,
    required this.media,
  });

  /// 'addition' | 'change'
  final String mode;
  final double? labelClaim;

  /// Only real numbers count (a text value falls back to the default), as in the original.
  final double? units, numMedia;

  /// 'Hours' | 'Minutes'
  final String timeUnit;

  /// Decimals reported for the mean, as typed.
  final String dpReported;
  final List<MediaStageInput> media;

  /// Builds the input from a LabQuants request body for the given mode ('addition' | 'change').
  factory MediaInput.fromJson(String mode, Map<String, dynamic> j) => MediaInput(
        mode: mode,
        labelClaim: parseCell(j['labelClaim']),
        units: j['units'] is num ? (j['units'] as num).toDouble() : null,
        numMedia: j['numMedia'] is num ? (j['numMedia'] as num).toDouble() : null,
        timeUnit: (j['timeUnit'] ?? 'Hours').toString(),
        dpReported: (j['dpReported'] ?? '').toString(),
        media: ((j['media'] as List?) ?? const []).map((m) => MediaStageInput.fromJson((m as Map).cast<String, dynamic>())).toList(),
      );
}

class TimePointResult {
  const TimePointResult({
    required this.timeInMedia,
    required this.totalTime,
    required this.volumeAtSampling,
    required this.releases,
    this.stageReleases,
    required this.count,
    required this.mean,
    required this.sd,
    required this.rsd,
    required this.min,
    required this.max,
    required this.reportedMean,
    required this.limitNlt,
    required this.limitNmt,
    required this.status,
  });
  final double timeInMedia, totalTime;
  final double? volumeAtSampling;

  /// Total release per vessel, %, including what earlier media released.
  final List<double?> releases;

  /// Media change only: release of this medium alone.
  final List<double?>? stageReleases;
  final int count;
  final double? mean, sd, rsd, min, max;
  final String? reportedMean;
  final double? limitNlt, limitNmt;
  final String? status;

  Map<String, dynamic> toJson() => {
        'timeInMedia': timeInMedia,
        'totalTime': totalTime,
        'volumeAtSampling': volumeAtSampling,
        'releases': releases,
        if (stageReleases != null) 'stageReleases': stageReleases,
        'count': count,
        'mean': mean,
        'sd': sd,
        'rsd': rsd,
        'min': min,
        'max': max,
        'reportedMean': reportedMean,
        'limitNlt': limitNlt,
        'limitNmt': limitNmt,
        'status': status,
      };
}

class MediaStageResult {
  MediaStageResult({
    required this.index,
    required this.name,
    required this.volInput,
    required this.volInVessel,
    this.finalVesselVol,
    required this.startTotalTime,
    this.addEarlierRelease,
    required this.sampleDilFactor,
    required this.calcAgainstMedia,
    required this.ownStdConc,
    required this.ownStdMean,
    required this.ownStdSd,
    required this.ownStdRsd,
    required this.ownBktRsds,
    required this.refStdConc,
    required this.refStdMean,
    required this.mgFactor,
    required this.timePoints,
    this.cumWithdrawnMg,
    this.mediaTotalPct,
    this.cumToEndPct,
    this.cumToEndMean,
    required this.isAddition,
  });
  final int index;
  final String name;

  /// null when the volume cell was empty.
  final double? volInput;
  final double? volInVessel;
  final double? finalVesselVol;
  final double startTotalTime;
  final bool? addEarlierRelease;
  final double sampleDilFactor;
  final int calcAgainstMedia;
  final double? ownStdConc, ownStdMean, ownStdSd, ownStdRsd;
  final List<double?> ownBktRsds;
  final double? refStdConc, refStdMean, mgFactor;
  final List<TimePointResult> timePoints;
  final bool isAddition;

  /// Media addition: mg withdrawn from each vessel up to the end of this medium.
  final List<double>? cumWithdrawnMg;

  /// Media change.
  final List<double?>? mediaTotalPct, cumToEndPct;
  final double? cumToEndMean;

  Map<String, dynamic> toJson() => {
        'index': index,
        'name': name,
        'volInput': volInput,
        'volInVessel': volInVessel,
        if (isAddition) 'finalVesselVol': finalVesselVol,
        'startTotalTime': startTotalTime,
        if (!isAddition) 'addEarlierRelease': addEarlierRelease,
        'sampleDilFactor': sampleDilFactor,
        'calcAgainstMedia': calcAgainstMedia,
        'ownStdConc': ownStdConc,
        'ownStdMean': ownStdMean,
        'ownStdSd': ownStdSd,
        'ownStdRsd': ownStdRsd,
        'ownBktRsds': ownBktRsds,
        'refStdConc': refStdConc,
        'refStdMean': refStdMean,
        'mgFactor': mgFactor,
        'timePoints': timePoints.map((t) => t.toJson()).toList(),
        if (isAddition) 'cumWithdrawnMg': cumWithdrawnMg,
        if (!isAddition) ...{
          'mediaTotalPct': mediaTotalPct,
          'cumToEndPct': cumToEndPct,
          'cumToEndMean': cumToEndMean,
        },
      };
}

class MediaResult {
  const MediaResult.error(String message)
      : ok = false,
        error = message,
        units = 0,
        numMedia = 0,
        timeUnit = '',
        dpReported = 0,
        media = const [],
        overallStatus = null;
  const MediaResult.success({
    required this.units,
    required this.numMedia,
    required this.timeUnit,
    required this.dpReported,
    required this.media,
    required this.overallStatus,
  })  : ok = true,
        error = null;
  final bool ok;
  final String? error;
  final int units, numMedia, dpReported;
  final String timeUnit;
  final List<MediaStageResult> media;
  final String? overallStatus;

  Map<String, dynamic> toJson() => ok
      ? {
          'ok': true,
          'units': units,
          'numMedia': numMedia,
          'timeUnit': timeUnit,
          'dpReported': dpReported,
          'media': media.map((m) => m.toJson()).toList(),
          'overallStatus': overallStatus,
        }
      : {'ok': false, 'error': error};
}

const int maxUnits = 24;

const String statusL1Pass = 'Complies (L1)';
const String statusL1Fail = 'L1 not met';
const String overallL1Fail = 'L1 not met - test 6 more units (L2) as per USP <711>';

double _ratioRsd(List<double> v) {
  final s = meanSd(v);
  return s.mean != 0 ? (s.sd / s.mean) * 100 : 0.0;
}

/// Working-standard concentration, mg/mL, or null when the standard cannot be calculated. Weight, first dilution
/// and potency are required; a molecular weight that is entered must be positive (empty counts as 1); each
/// further dilution step is skipped when both its cells are empty and otherwise needs both to be positive.
double? stageStandardConc(MediaStageInput s) {
  if (!_positive(s.stdWt) || !_positive(s.stdDil1) || !_positive(s.potency)) return null;
  if ((_isNum(s.mwBase) && s.mwBase! <= 0) || (_isNum(s.mwSalt) && s.mwSalt! <= 0)) return null;
  var c = (s.stdWt! * (s.potency! / 100) * (_isNum(s.mwBase) ? s.mwBase! : 1.0)) / (_isNum(s.mwSalt) ? s.mwSalt! : 1.0) / s.stdDil1!;
  for (final step in [
    [s.stdMl2, s.stdDil2],
    [s.stdMl3, s.stdDil3],
    [s.stdMl4, s.stdDil4],
  ]) {
    final ml = step[0], dil = step[1];
    if (!_isNum(ml) && !_isNum(dil)) continue;
    if (!_positive(ml) || !_positive(dil)) return null;
    c *= ml! / dil!;
  }
  return c;
}

int _clampInt(double? x, int lo, int hi, int dflt) {
  final v = (_isNum(x) ? x! : dflt.toDouble()).truncateToDouble();
  return math.min(hi.toDouble(), math.max(lo.toDouble(), v)).toInt();
}

class _Stats {
  const _Stats(this.mean, this.sd, this.rsd, this.min, this.max);
  final double? mean, sd, rsd, min, max;
}

_Stats _nullableStats(List<double> v) {
  final n = v.length;
  if (n == 0) return const _Stats(null, null, null, null, null);
  final s = meanSd(v);
  return _Stats(
    s.mean,
    n > 1 ? s.sd : null,
    n > 1 && s.mean != 0 ? (s.sd / s.mean) * 100 : null,
    v.reduce(math.min),
    v.reduce(math.max),
  );
}

class _Own {
  _Own(this.conc, this.areas, this.stats);
  final double? conc;
  final List<double> areas;
  final _Stats? stats;
}

MediaResult calculateMedia(MediaInput input) {
  if (!_positive(input.labelClaim)) return const MediaResult.error('Label claim (mg) must be greater than zero.');
  final units = _clampInt(input.units, 1, maxUnits, 6);
  final numMedia = _clampInt(input.numMedia, 2, 3, 3);
  if (input.media.length < numMedia) return MediaResult.error('Expected $numMedia media sections.');
  final lc = input.labelClaim!;
  final addition = input.mode == modeAddition;
  final dp = () {
    final n = jsNumber(input.dpReported);
    return input.dpReported.trim() != '' && n.isFinite ? _clampInt(n, 0, 4, 0) : 0;
  }();

  // Each medium's own standard first, because any medium can be quantified against any other.
  final stages = input.media.take(numMedia).toList();
  final own = stages.map((s) {
    final areas = s.stdAreas.where(_positive).map((x) => x!).toList();
    return _Own(stageStandardConc(s), areas, areas.isNotEmpty ? _nullableStats(areas) : null);
  }).toList();

  final media = <MediaStageResult>[];
  double? prevFinalVol;
  var cumMg = List<double>.filled(units, 0);
  var cumPct = List<double?>.filled(units, null);

  // Total time of the last time point of the medium before: where a medium without a start time begins.
  double prevEnd = 0;

  for (var mi = 0; mi < stages.length; mi++) {
    final s = stages[mi];
    final volInput = _isNum(s.volumeMl) ? s.volumeMl : null;
    final double? volInVessel = _positive(volInput) ? (addition ? (prevFinalVol ?? 0) + volInput! : volInput) : null;
    final w = _isNum(s.withdrawnMl) ? s.withdrawnMl! : 0.0;
    final factor = _positive(s.sampleDilMlTaken) && _positive(s.sampleDilToMl) ? s.sampleDilToMl! / s.sampleDilMlTaken! : 1.0;
    final calcAgainst = _clampInt(s.calcAgainstMedia, 1, numMedia, mi + 1);
    final ref = own[calcAgainst - 1];
    final mine = own[mi];
    final mgFactor = ref.conc != null && ref.stats != null && ref.stats!.mean != null && ref.stats!.mean! > 0
        ? (ref.conc! * factor) / ref.stats!.mean!
        : null;
    final ownBkt = s.bktAreas.map((b) => _positive(b) && mine.areas.isNotEmpty ? _ratioRsd([...mine.areas, b!]) : null).toList();
    final carryEarlier = !addition && mi > 0 && s.addEarlierRelease;

    final rows = s.timePoints.where((t) => _isNum(t.timeInMedia)).toList();
    final carried = List<double>.filled(units, 0);
    final withdrawnMg = List<double>.filled(units, 0);
    final startTime = _isNum(s.startTotalTime) ? s.startTotalTime! : prevEnd;

    final timePoints = <TimePointResult>[];
    for (var k = 0; k < rows.length; k++) {
      final row = rows[k];
      final double? vAt = volInVessel == null ? null : (s.replaceVol ? volInVessel : volInVessel - w * k);
      final releases = <double?>[];
      final stageReleases = <double?>[];
      for (var u = 0; u < units; u++) {
        final a = u < row.areas.length ? row.areas[u] : null;
        final conc = mgFactor != null && _positive(a) ? a! * mgFactor : null;
        final ready = mgFactor != null && vAt != null;
        double? rel;
        double? stageRel;
        if (ready && conc != null) {
          final mgNow = conc * vAt + w * carried[u];
          if (addition) {
            rel = ((mgNow + cumMg[u]) / lc) * 100;
          } else {
            stageRel = (mgNow / lc) * 100;
            rel = stageRel + (carryEarlier ? (cumPct[u] ?? 0) : 0);
          }
        }
        if (ready && conc != null) {
          carried[u] += conc;
          withdrawnMg[u] += w * conc;
        }
        releases.add(rel);
        stageReleases.add(stageRel);
      }
      final got = releases.where(_isNum).map((x) => x!).toList();
      final st = _nullableStats(got);
      final limitNlt = _isNum(row.limitNlt) ? row.limitNlt : null;
      final limitNmt = _isNum(row.limitNmt) ? row.limitNmt : null;
      String? status;
      if (got.isNotEmpty && (limitNlt != null || limitNmt != null)) {
        final ok = got.every((x) => (limitNlt == null || x >= limitNlt) && (limitNmt == null || x <= limitNmt));
        status = ok ? statusL1Pass : statusL1Fail;
      }
      timePoints.add(TimePointResult(
        timeInMedia: row.timeInMedia!,
        totalTime: startTime + row.timeInMedia!,
        volumeAtSampling: vAt,
        releases: releases,
        stageReleases: addition ? null : stageReleases,
        count: got.length,
        mean: st.mean,
        sd: st.sd,
        rsd: st.rsd,
        min: st.min,
        max: st.max,
        reportedMean: st.mean == null ? null : toFixedJs(st.mean!, dp),
        limitNlt: limitNlt,
        limitNmt: limitNmt,
        status: status,
      ));
    }

    final double? finalVol = volInVessel == null ? null : (s.replaceVol ? volInVessel : volInVessel - w * rows.length);
    List<double>? cumWithdrawn;
    List<double?>? mediaTotal, cumToEnd;
    double? cumToEndMean;
    if (addition) {
      cumMg = [for (var u = 0; u < units; u++) cumMg[u] + withdrawnMg[u]];
      cumWithdrawn = List<double>.of(cumMg);
      prevFinalVol = finalVol;
    } else {
      // The medium's total is what its last time point reached; a vessel with nothing there has no total.
      final lastRow = timePoints.isNotEmpty ? timePoints.last : null;
      final total = lastRow != null && lastRow.stageReleases != null
          ? List<double?>.of(lastRow.stageReleases!)
          : List<double?>.filled(units, null);
      mediaTotal = total;
      cumPct = [
        for (var u = 0; u < total.length; u++) total[u] == null && cumPct[u] == null ? null : (total[u] ?? 0) + (cumPct[u] ?? 0),
      ];
      cumToEnd = List<double?>.of(cumPct);
      final got = cumPct.where(_isNum).map((x) => x!).toList();
      cumToEndMean = got.isNotEmpty ? meanSd(got).mean : null;
    }
    prevEnd = timePoints.isNotEmpty ? timePoints.last.totalTime : startTime;
    media.add(MediaStageResult(
      index: mi + 1,
      name: s.name,
      volInput: volInput,
      volInVessel: volInVessel,
      finalVesselVol: addition ? finalVol : null,
      startTotalTime: startTime,
      addEarlierRelease: addition ? null : carryEarlier,
      sampleDilFactor: factor,
      calcAgainstMedia: calcAgainst,
      ownStdConc: mine.conc,
      ownStdMean: mine.stats?.mean,
      ownStdSd: mine.stats?.sd,
      ownStdRsd: mine.stats?.rsd,
      ownBktRsds: ownBkt,
      refStdConc: ref.conc,
      refStdMean: ref.stats?.mean,
      mgFactor: mgFactor,
      timePoints: timePoints,
      cumWithdrawnMg: cumWithdrawn,
      mediaTotalPct: mediaTotal,
      cumToEndPct: cumToEnd,
      cumToEndMean: cumToEndMean,
      isAddition: addition,
    ));
  }

  final all = media.expand((m) => m.timePoints.map((t) => t.status)).toList();
  final overallStatus = all.contains(statusL1Fail) ? overallL1Fail : (all.contains(statusL1Pass) ? statusL1Pass : null);
  return MediaResult.success(units: units, numMedia: numMedia, timeUnit: input.timeUnit, dpReported: dp, media: media, overallStatus: overallStatus);
}
