// HPLC gradient program: composition and flow at a time point, and the mobile-phase volumes a run sequence
// needs - pure Dart engine (no Flutter imports).
//
// Purpose: port of the LabQuants `gradient_ratio` / `gradient_volume` calculators.
// Source corpus: test_fixtures/{gradient_ratio,gradient_volume}.json (320 captured LabQuants API pairs).
// Verification: test/engines/gradient_test.dart - 319/320 cases match, exactly as the TypeScript port (the one
// mismatch is the degenerate case of 3 rows sharing one time, which LabQuants itself resolves inconsistently).

enum GradientCurve { na, linear, isocratic }

class GradientRow {
  /// Time, min.
  final double? t;

  /// Flow, mL/min.
  final double? f;

  /// Percent of mobile phase A and B at that time.
  final double? a;
  final double? b;

  /// How the composition arrives at this row from the previous one.
  final GradientCurve curve;

  const GradientRow({this.t, this.f, this.a, this.b, this.curve = GradientCurve.na});
}

class GradientFailure {
  final String message;
  const GradientFailure(this.message);
  Map<String, dynamic> toJson() => {'message': message};
}

double _n(double? x) => (x != null && x.isFinite) ? x : 0.0;

class _R {
  final double t, f, a, b;
  final GradientCurve curve;
  const _R(this.t, this.f, this.a, this.b, this.curve);
}

class _Sample {
  final double a, b, flow;
  const _Sample(this.a, this.b, this.flow);
}

/// Stable sort by time (JavaScript Array.sort is stable).
List<_R> _sorted(List<GradientRow> rows) {
  final r = rows.map((x) => _R(_n(x.t), _n(x.f), _n(x.a), _n(x.b), x.curve)).toList();
  final indexed = [for (var i = 0; i < r.length; i++) (i, r[i])];
  indexed.sort((x, y) {
    final c = x.$2.t.compareTo(y.$2.t);
    return c != 0 ? c : x.$1.compareTo(y.$1);
  });
  return indexed.map((e) => e.$2).toList();
}

class RatioResult {
  final double a;
  final double b;
  final double flow;
  const RatioResult(this.a, this.b, this.flow);
  Map<String, dynamic> toJson() => {'a': a, 'b': b, 'flow': flow};
}

/// Composition and flow at [time]. Flow always ramps linearly between rows; the curve decides the composition.
/// Returns a [RatioResult] or a [GradientFailure].
Object gradientAt(List<GradientRow> rows, double? time) {
  if (rows.length < 2) return const GradientFailure('Add at least 2 rows.');
  if (time == null || !time.isFinite || time < 0) {
    return const GradientFailure('Enter a valid query time ≥ 0.');
  }
  final r = _sorted(rows);
  final last = r.last;
  // From the last row on, the program stays at it.
  if (time >= last.t) return RatioResult(last.a, last.b, last.f);
  final s = _sample(r, time);
  return RatioResult(s.a, s.b, s.flow);
}

/// The program at [time] (rows already sorted, at least two).
_Sample _sample(List<_R> r, double time) {
  final last = r.last;
  if (time > last.t) return _Sample(last.a, last.b, last.f);
  if (time == last.t) {
    final first = r.firstWhere((x) => x.t == time, orElse: () => last);
    return _Sample(first.a, first.b, first.f);
  }
  if (time < r[0].t) return _Sample(r[0].a, r[0].b, r[0].f);
  // First segment [p, q] that holds the time, ends included; a zero-length one gives its first row.
  var i = 0;
  while (i < r.length - 2 && !(r[i].t <= time && time <= r[i + 1].t)) {
    i++;
  }
  final p = r[i];
  final q = r[i + 1];
  final k = q.t > p.t ? (time - p.t) / (q.t - p.t) : 0.0;
  final flow = p.f + (q.f - p.f) * k;
  if (q.curve == GradientCurve.isocratic) return _Sample(p.a, p.b, flow);
  return _Sample(p.a + (q.a - p.a) * k, p.b + (q.b - p.b) * k, flow);
}

class VolumeResult {
  /// Per run, mL.
  final double volA;
  final double volB;
  final double total;
  final double avgFlow;

  /// For all runs, mL.
  final double totalA;
  final double totalB;
  final double grandTotal;

  /// Runs that 1 L of phase A lasts, and the phase B needed for them, mL.
  final int runsWith1LA;
  final double volBFor1LA;
  final int totalRunMins;

  const VolumeResult({
    required this.volA,
    required this.volB,
    required this.total,
    required this.avgFlow,
    required this.totalA,
    required this.totalB,
    required this.grandTotal,
    required this.runsWith1LA,
    required this.volBFor1LA,
    required this.totalRunMins,
  });

  Map<String, dynamic> toJson() => {
        'volA': volA,
        'volB': volB,
        'total': total,
        'avgFlow': avgFlow,
        'totalA': totalA,
        'totalB': totalB,
        'grandTotal': grandTotal,
        'runsWith1LA': runsWith1LA,
        'volBFor1LA': volBFor1LA,
        'totalRunMins': totalRunMins,
      };
}

int _jsRoundInt(double x) {
  final f = x.floorToDouble();
  return ((x - f) >= 0.5 ? f + 1 : f).toInt();
}

/// Mobile phase needed: trapezoid of composition x flow over each segment; beyond the program the last row
/// holds. Returns a [VolumeResult] or a [GradientFailure].
Object gradientVolumes(List<GradientRow> rows, double? runTime, double? runs) {
  if (rows.length < 2) return const GradientFailure('Add at least 2 rows to calculate volumes.');
  if (runTime == null || !runTime.isFinite || runTime <= 0) {
    return const GradientFailure('Enter a valid run time > 0.');
  }
  if (runs == null || !runs.isFinite || runs != runs.truncateToDouble() || runs < 1) {
    return const GradientFailure('Number of runs must be ≥ 1.');
  }
  final r = _sorted(rows);
  // Trapezoid between the program's time points (and the run time), each read from the program itself.
  final times = <double>{0, ...r.map((x) => x.t), runTime}.where((t) => t >= 0 && t <= runTime).toList()..sort();
  var a = 0.0;
  var b = 0.0;
  for (var i = 0; i < times.length - 1; i++) {
    final s = _sample(r, times[i]);
    final e = _sample(r, times[i + 1]);
    final dt = times[i + 1] - times[i];
    final flow = ((s.flow + e.flow) / 2) * dt;
    a += (((s.a + e.a) / 2) / 100) * flow;
    b += (((s.b + e.b) / 2) / 100) * flow;
  }
  final total = a + b;
  final runsWith1LA = a > 0 ? (1000 / a).floor() : 0;
  return VolumeResult(
    volA: a,
    volB: b,
    total: total,
    avgFlow: total / runTime,
    totalA: a * runs,
    totalB: b * runs,
    grandTotal: total * runs,
    runsWith1LA: runsWith1LA,
    volBFor1LA: runsWith1LA * b,
    totalRunMins: _jsRoundInt(runTime * runs),
  );
}
