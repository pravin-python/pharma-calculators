// Solution stability: % difference of a standard's and a sample's peak area against its initial area over time,
// the continuous compliant duration ("stable up to") and the overall compliance - pure Dart engine (no Flutter).
//
// Purpose: port of the LabQuants `solution_stability` calculator, date parsing and rounding quirks included.
// Source corpus: test_fixtures/solution_stability.json (63 captured LabQuants API request/response pairs).
// Verification: test/engines/stability_test.dart - 63/63 cases match (same as the TypeScript port).

import 'dart:math' as math;

bool _isNum(num? x) => x != null && x.isFinite;

double? _toNum(String s) {
  final t = s.trim();
  if (t.isEmpty) return null;
  final n = double.tryParse(t);
  return (n != null && n.isFinite) ? n : null;
}

const String msgNoData =
    'Enter an Initial area and at least one subsequent time point with area for Standard or Sample.';
const String statusPass = 'Complies';
const String statusFail = 'Does Not Comply';

// -- date & time ------------------------------------------------------------------------------------------

/// Days from 1970-01-01 of a civil date; month and day may overflow (month 13, Feb 30, day 0), as Date.UTC does.
int _daysFromCivil(int year, int month, int day) {
  int fdiv(int a, int b) => (a / b).floor();
  var y = year + fdiv(month - 1, 12);
  final m = (((month - 1) % 12) + 12) % 12 + 1;
  if (m <= 2) y -= 1;
  final era = fdiv(y, 400);
  final yoe = y - era * 400;
  final doy = fdiv(153 * (m + (m > 2 ? -3 : 9)) + 2, 5) + day - 1;
  final doe = yoe * 365 + fdiv(yoe, 4) - fdiv(yoe, 100) + doy;
  return era * 146097 + doe - 719468;
}

final RegExp _iso =
    RegExp(r'^(\d{4,})-(\d{2})-(\d{2})(?:[ T](\d{2})(?::(\d{2}))?(?::(\d{2})(?:\.(\d+))?)?)?$');
final RegExp _dmy = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})(?:\s+(\d{1,2})(?::(\d{2}))?(?::(\d{2})(?:\.(\d+))?)?)?$');

/// A date/time string as hours since 1970 (UTC, ranges not validated), or null when it is not one.
double? parseDateTime(String raw) {
  final s = raw.trim();
  int year, month, day;
  List<String?> rest;
  final iso = _iso.firstMatch(s);
  if (iso != null) {
    year = int.parse(iso.group(1)!);
    month = int.parse(iso.group(2)!);
    day = int.parse(iso.group(3)!);
    rest = [for (var g = 4; g <= 7; g++) iso.group(g)];
  } else {
    final dmy = _dmy.firstMatch(s);
    if (dmy == null) return null;
    day = int.parse(dmy.group(1)!);
    month = int.parse(dmy.group(2)!);
    year = int.parse(dmy.group(3)!);
    rest = [for (var g = 4; g <= 7; g++) dmy.group(g)];
  }
  final h = int.parse(rest[0] ?? '0');
  final mi = int.parse(rest[1] ?? '0');
  final sec = int.parse(rest[2] ?? '0');
  final frac = rest[3];
  final ms = (frac != null && frac.isNotEmpty) ? double.parse('0.$frac') * 1000 : 0.0;
  final epochMs = _daysFromCivil(year, month, day) * 86400000 + h * 3600000 + mi * 60000 + sec * 1000 + ms;
  // Hours, not days: differences of hour counts reproduce the original's results to the last digit.
  return epochMs / 3600000;
}

/// Hours as "HH:MM" (minutes rounded, carried into hours); null for a negative or missing value.
String? formatHhMm(double? hours) {
  if (!_isNum(hours) || hours! < 0) return null;
  final total = _jsRound(hours * 60).toInt();
  String pad(int n) => n.toString().padLeft(2, '0');
  return '${pad(total ~/ 60)}:${pad(total % 60)}';
}

/// JavaScript Math.round: round half up (towards +infinity).
double _jsRound(double x) {
  final f = x.floorToDouble();
  return (x - f) >= 0.5 ? f + 1 : f;
}

// -- calculation ------------------------------------------------------------------------------------------

/// One time-point row as typed: date/time text, elapsed hours text, peak area text.
class StabilityRowInput {
  final String dateTime;
  final String elapsed;
  final String area;
  const StabilityRowInput({this.dateTime = '', this.elapsed = '', this.area = ''});
}

class StabilitySideInput {
  final String label;

  /// "Diff NMT (+/-%)": a positive number configures the limit; anything else leaves it unconfigured.
  final String diffLimit;

  /// Decimals of the reportable hours (default 1, limited to 0-10).
  final String dp;

  /// The first row is the initial time point.
  final List<StabilityRowInput> rows;

  const StabilitySideInput({this.label = '', this.diffLimit = '', this.dp = '', this.rows = const []});
}

class StabilityPoint {
  final int index;
  final String timePoint;
  final String dateTime;
  final double? elapsedHours;
  final String? elapsedHhMm;
  final double? area;
  final double? diffPct;
  final String? status;

  const StabilityPoint({
    required this.index,
    required this.timePoint,
    required this.dateTime,
    required this.elapsedHours,
    required this.elapsedHhMm,
    required this.area,
    required this.diffPct,
    required this.status,
  });

  Map<String, dynamic> toJson() => {
        'index': index,
        'timePoint': timePoint,
        'dateTime': dateTime,
        'elapsedHours': elapsedHours,
        'elapsedHhMm': elapsedHhMm,
        'area': area,
        'diffPct': diffPct,
        'status': status,
      };
}

class StabilitySide {
  /// A side is evaluated only when it has an initial area and a later row with an area.
  final bool active;
  final String label;
  final double? initialArea;
  final bool hasInitialRow;
  final List<StabilityPoint> points;
  final double? stableUpTo;
  final String? reportedStableUpTo;
  final String? status;

  const StabilitySide({
    required this.active,
    required this.label,
    this.initialArea,
    this.hasInitialRow = false,
    required this.points,
    this.stableUpTo,
    this.reportedStableUpTo,
    this.status,
  });

  Map<String, dynamic> toJson() => {
        'active': active,
        'label': label,
        // Present (possibly null) whenever there is an initial row, as in the service's JSON.
        if (hasInitialRow) 'initialArea': initialArea,
        'points': points.map((p) => p.toJson()).toList(),
        'stableUpTo': stableUpTo,
        'reportedStableUpTo': reportedStableUpTo,
        'status': status,
      };
}

class StabilityResult {
  final bool ok;
  final String? error;
  final StabilitySide? standard;
  final StabilitySide? sample;
  final String? overallStatus;

  const StabilityResult.failure(this.error)
      : ok = false,
        standard = null,
        sample = null,
        overallStatus = null;

  const StabilityResult.success({required StabilitySide this.standard, required StabilitySide this.sample, this.overallStatus})
      : ok = true,
        error = null;

  Map<String, dynamic> toJson() => ok
      ? {
          'ok': true,
          'standard': standard!.toJson(),
          'sample': sample!.toJson(),
          'overallStatus': overallStatus,
        }
      : {'ok': false, 'error': error};
}

StabilitySide _evaluateSide(StabilitySideInput input) {
  final rows = input.rows;
  final label = input.label.trim();
  final dpParsed = _toNum(input.dp);
  final dp = dpParsed == null ? 1 : math.min(10, math.max(0, dpParsed.floor()));
  final limitRaw = _toNum(input.diffLimit);
  final limit = (limitRaw != null && limitRaw > 0) ? limitRaw : null;

  final initialArea = rows.isNotEmpty ? _toNum(rows[0].area) : null;
  final initialValid = initialArea != null && initialArea > 0;
  final t0 = rows.isNotEmpty ? parseDateTime(rows[0].dateTime) : null;

  final points = <StabilityPoint>[];
  for (var index = 0; index < rows.length; index++) {
    final row = rows[index];
    double? elapsed;
    if (index == 0) {
      elapsed = 0;
    } else {
      final t = parseDateTime(row.dateTime);
      elapsed = (t != null && t0 != null) ? t - t0 : _toNum(row.elapsed);
    }
    final area = _toNum(row.area);
    final diff = (index > 0 && initialValid && area != null && area > 0)
        ? ((area - initialArea) / initialArea) * 100
        : null;
    points.add(StabilityPoint(
      index: index,
      timePoint: index == 0 ? 'Initial' : '$index',
      dateTime: row.dateTime.trim(),
      elapsedHours: elapsed,
      elapsedHhMm: formatHhMm(elapsed),
      area: area,
      diffPct: diff,
      status: (diff != null && limit != null) ? (diff.abs() <= limit ? statusPass : statusFail) : null,
    ));
  }

  final active = initialValid && points.any((p) => p.index > 0 && p.area != null && p.area! > 0);
  if (!active) {
    return StabilitySide(
      active: false,
      label: label,
      initialArea: initialArea,
      hasInitialRow: rows.isNotEmpty,
      points: points,
    );
  }

  // Stable up to: the elapsed time of the last compliant row (in the order entered) before the first failure.
  double stable = 0;
  var failed = false;
  for (final p in points) {
    if (p.index == 0 || p.status == null) continue;
    if (p.status == statusFail) {
      failed = true;
      break;
    }
    if (p.elapsedHours != null && p.elapsedHours! >= 0) stable = p.elapsedHours!;
  }
  final scale = math.pow(10, dp).toDouble();
  return StabilitySide(
    active: true,
    label: label,
    initialArea: initialArea,
    hasInitialRow: true,
    points: points,
    stableUpTo: stable,
    reportedStableUpTo: (_jsRound(stable * scale) / scale).toStringAsFixed(dp),
    status: limit == null ? null : (failed ? statusFail : statusPass),
  );
}

/// Evaluate the standard and sample solutions; at least one needs an initial area and a later area.
StabilityResult solutionStability(StabilitySideInput standard, StabilitySideInput sample) {
  final std = _evaluateSide(standard);
  final smp = _evaluateSide(sample);
  if (!std.active && !smp.active) return const StabilityResult.failure(msgNoData);
  final statuses = [std, smp].where((s) => s.active && s.status != null).map((s) => s.status).toList();
  final overall = statuses.isEmpty ? null : (statuses.contains(statusFail) ? statusFail : statusPass);
  return StabilityResult.success(standard: std, sample: smp, overallStatus: overall);
}
