/// f1 (difference) and f2 (similarity) factors between a reference and a test dissolution profile, with the
/// FDA similarity prerequisites (>= 12 units, >= 3 selected time points, RSD limits, at most one mean above the
/// guidance limit, final mean >= 85 %). Pure Dart, port of the ChemBrain worksheet logic.
library;

import 'dart:math' as math;

import '../../ui/ui.dart';

/// One time point: its time label, whether it takes part in the factors and the typed % dissolved per unit.
class F1F2Row {
  F1F2Row({required this.time, this.selected = true, required this.ref, required this.test});
  String time;
  bool selected;
  List<String> ref, test;
}

class RowStat {
  const RowStat(this.mean, this.rsd, this.has);
  final double mean, rsd;
  final bool has;
}

/// Mean and sample %RSD of the typed values that are numbers.
RowStat rowStat(List<String> typed) {
  final v = [for (final s in typed) if (parseNum(s) != null) parseNum(s)!];
  if (v.isEmpty) return const RowStat(0, 0, false);
  final mean = v.fold<double>(0, (a, b) => a + b) / v.length;
  if (v.length <= 1) return RowStat(mean, 0, true);
  final sd = math.sqrt(v.fold<double>(0, (a, b) => a + (b - mean) * (b - mean)) / (v.length - 1));
  return RowStat(mean, mean > 0 ? (sd / mean) * 100 : 0, true);
}

class F1F2Result {
  const F1F2Result({required this.errors, required this.warnings, required this.f1, required this.f2, required this.f1Status, required this.f2Status, required this.compared, required this.stats});
  final List<String> errors, warnings;
  final double f1, f2;

  /// 'Similar' | 'Dissimilar' | 'Non-compliant' (the prerequisites are not met).
  final String f1Status, f2Status;

  /// Number of selected time points with data on both sides.
  final int compared;
  final List<(RowStat ref, RowStat test)> stats;
  bool get compliant => errors.isEmpty;
}

F1F2Result computeF1F2({required List<F1F2Row> rows, required int units, required String guidanceLimit}) {
  final errors = <String>[], warnings = <String>[];
  if (units < 12) {
    errors.add('CRITICAL: Only $units dosage units configured. FDA/Regulatory guidelines require a minimum of 12 dosage units for both reference and test batches.');
  }
  final selected = [for (var i = 0; i < rows.length; i++) if (rows[i].selected) i];
  if (selected.length < 3) {
    errors.add('CRITICAL: Only ${selected.length} time point(s) selected. Similarity validation requires at least 3 time points (excluding time 0).');
  }
  final stats = [for (final r in rows) (rowStat(r.ref), rowStat(r.test))];

  for (var pos = 0; pos < selected.length; pos++) {
    final i = selected[pos];
    final limit = pos == 0 ? 20 : 10;
    final where = pos == 0 ? 'first selected time point' : 'subsequent selected time points';
    final (ref, test) = stats[i];
    if (ref.has && ref.rsd > limit) {
      errors.add('Reference Profile - Time point ${i + 1} (${rows[i].time} min): RSD of ${ref.rsd.toStringAsFixed(2)}% exceeds the limit of $limit% for the $where.');
    }
    if (test.has && test.rsd > limit) {
      errors.add('Test Profile - Time point ${i + 1} (${rows[i].time} min): RSD of ${test.rsd.toStringAsFixed(2)}% exceeds the limit of $limit% for the $where.');
    }
  }

  if (selected.isNotEmpty) {
    final (ref, test) = stats[selected.last];
    if (ref.has && ref.mean < 85) errors.add('Reference batch: Final mean dissolution at last selected time point (${ref.mean.toStringAsFixed(2)}%) is below the regulatory 85% requirement.');
    if (test.has && test.mean < 85) errors.add('Test batch: Final mean dissolution at last selected time point (${test.mean.toStringAsFixed(2)}%) is below the regulatory 85% requirement.');
    if (ref.has && test.has && ref.mean >= 85 && test.mean >= 85) {
      warnings.add('Both batches meet the >=85% final dissolution requirement (Reference: ${ref.mean.toStringAsFixed(2)}%, Test: ${test.mean.toStringAsFixed(2)}%).');
    }
  }

  final cutoff = (parseNum(guidanceLimit) ?? 0) == 0 ? 85.0 : parseNum(guidanceLimit)!;
  var refAbove = 0, testAbove = 0;
  for (final i in selected) {
    final (ref, test) = stats[i];
    if (ref.has && ref.mean > cutoff) refAbove++;
    if (test.has && test.mean > cutoff) testAbove++;
  }
  final above = math.max(refAbove, testAbove);
  if (above > 1) {
    errors.add('FDA Compliance: $above selected time points have mean dissolution >${_n(cutoff)}%. FDA guidelines allow a maximum of 1 mean value >85% (or custom guidance limit) in similarity factor calculation.');
  } else if (above == 1) {
    warnings.add('Note: Exactly 1 time point has mean dissolution >${_n(cutoff)}%, which is compliant with the FDA guidelines.');
  }

  var emptyRef = 0, emptyTest = 0;
  for (final i in selected) {
    emptyRef += rows[i].ref.where((v) => parseNum(v) == null).length;
    emptyTest += rows[i].test.where((v) => parseNum(v) == null).length;
  }
  final cells = selected.length * units;
  if (emptyRef > 0) warnings.add('Reference batch: $emptyRef/$cells cells are empty in selected time points.');
  if (emptyTest > 0) warnings.add('Test batch: $emptyTest/$cells cells are empty in selected time points.');
  if (emptyRef == 0 && emptyTest == 0 && selected.isNotEmpty) warnings.add('All dissolution data cells in selected time points are complete.');

  final refMeans = <double>[], testMeans = <double>[];
  for (final i in selected) {
    final (ref, test) = stats[i];
    if (ref.has && test.has) {
      refMeans.add(ref.mean);
      testMeans.add(test.mean);
    }
  }
  var f1 = 0.0, f2 = 0.0;
  var s1 = 'Non-compliant', s2 = 'Non-compliant';
  if (refMeans.isNotEmpty) {
    final n = refMeans.length;
    var num = 0.0, den = 0.0, sumSq = 0.0;
    for (var i = 0; i < n; i++) {
      num += (refMeans[i] - testMeans[i]).abs();
      den += refMeans[i];
      sumSq += math.pow(refMeans[i] - testMeans[i], 2);
    }
    f1 = den > 0 ? (num / den) * 100 : 0;
    f2 = 50 * (math.log(100 / math.sqrt(1 + sumSq / n)) / math.ln10);
    if (errors.isEmpty) {
      s1 = f1 <= 15 ? 'Similar' : 'Dissimilar';
      s2 = f2 >= 50 && f2 <= 100 ? 'Similar' : 'Dissimilar';
    }
  }
  return F1F2Result(errors: errors, warnings: warnings, f1: f1, f2: f2, f1Status: s1, f2Status: s2, compared: refMeans.length, stats: stats);
}

String _n(double v) => v == v.truncateToDouble() ? v.toInt().toString() : v.toString();

/// Default time labels (minutes) for new rows.
const defaultTimes = [5, 10, 15, 30, 45, 60, 90, 120, 180, 240, 360, 480];
String defaultTime(int i) => '${i < defaultTimes.length ? defaultTimes[i] : (i + 1) * 15}';
