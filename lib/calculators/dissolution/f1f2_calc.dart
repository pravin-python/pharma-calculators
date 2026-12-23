/// f1 (difference) and f2 (similarity) factors between a reference and a test dissolution profile. The typed
/// units are reduced to a mean and %RSD per time point, then the live LabQuants f1f2 service logic
/// (`engines/f1f2.dart`: FDA / EMA / manual point selection, RSD and >85 % exclusions) decides and calculates.
library;

import 'dart:math' as math;

import '../../engines/f1f2.dart';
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

/// One line of the server's compliance list (requirement, whether it is met, details, type: success / warning /
/// error / info).
class F1F2Check {
  const F1F2Check(this.requirement, this.isMet, this.details, this.type);
  final String requirement, details, type;
  final bool isMet;
}

/// Result of the f1 / f2 comparison as the live LabQuants f1f2 service reports it (engine: `engines/f1f2.dart`).
class F1F2Result {
  const F1F2Result({required this.state, required this.guideline, required this.checks, required this.included, required this.reasons, this.f1, this.f2, this.f1Status, this.f2Status, required this.stats});

  /// 'ok' | 'insufficient' | 'invalidSum'.
  final String state;

  /// 'FDA' | 'EMA' | 'Manual'.
  final String guideline;
  final List<F1F2Check> checks;

  /// Per time row: taken into the factors, and why not (null when it is).
  final List<bool> included;
  final List<String?> reasons;
  final double? f1, f2;

  /// 'Pass' | 'Fail' (only when [state] is 'ok').
  final String? f1Status, f2Status;
  final List<(RowStat ref, RowStat test)> stats;
  bool get ok => state == 'ok';

  /// Number of time points that entered the factors.
  int get compared => included.where((b) => b).length;
}

const f1f2Modes = ['fda', 'ema', 'manual'];
String f1f2ModeLabel(String m) => switch (m) { 'ema' => 'EMA', 'manual' => 'Manual (points as selected)', _ => 'US FDA' };

/// The request of the f1f2 service for the typed rows: per time point the mean and %RSD of the typed units.
Map<String, dynamic> f1f2Request(List<F1F2Row> rows, {required String mode, required bool hours}) {
  final stats = [for (final r in rows) (rowStat(r.ref), rowStat(r.test))];
  return {
    'auto': true,
    'mode': mode,
    'unit': hours ? 'hours' : 'min',
    'points': [
      for (var i = 0; i < rows.length; i++)
        {
          'time': parseNum(rows[i].time) ?? 0,
          'ref': stats[i].$1.mean,
          'test': stats[i].$2.mean,
          'refRsd': stats[i].$1.rsd,
          'testRsd': stats[i].$2.rsd,
          'included': rows[i].selected,
        },
    ],
  };
}

F1F2Result computeF1F2({required List<F1F2Row> rows, String mode = 'fda', bool hours = false}) {
  final res = computeF1F2Server(f1f2Request(rows, mode: mode, hours: hours));
  final pts = (res['points'] as List).cast<Map<String, dynamic>>();
  return F1F2Result(
    state: res['state'] as String,
    guideline: res['guideline'] as String,
    checks: [for (final c in (res['compliance'] as List).cast<Map<String, dynamic>>()) F1F2Check(c['requirement'] as String, c['isMet'] as bool, c['details'] as String, c['type'] as String)],
    included: [for (final p in pts) p['included'] as bool],
    reasons: [for (final p in pts) p['reason'] as String?],
    f1: (res['f1'] as num?)?.toDouble(),
    f2: (res['f2'] as num?)?.toDouble(),
    f1Status: res['f1Status'] as String?,
    f2Status: res['f2Status'] as String?,
    stats: [for (final r in rows) (rowStat(r.ref), rowStat(r.test))],
  );
}

/// Default time labels (minutes) for new rows.
const defaultTimes = [5, 10, 15, 30, 45, 60, 90, 120, 180, 240, 360, 480];
String defaultTime(int i) => '${i < defaultTimes.length ? defaultTimes[i] : (i + 1) * 15}';
