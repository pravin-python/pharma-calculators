// Regulatory shelf life (ICH Q1E regression) and Arrhenius (ASAP) shelf-life predictor.
// Dart port of the TypeScript engine `shelfLife.ts` (itself pinned against the LabQuants `q1e_shelf_life` and
// `arrhenius` calculators). Pure Dart, no Flutter imports.
//
// Source corpus: labquants_capture/corpus/q1e_shelf_life.json (120 cases), arrhenius.json (140 cases)
//   -> test_fixtures/q1e_shelf_life.json, test_fixtures/arrhenius.json
// Verification: see test/engines/shelf_life_test.dart (Q1E 120/120; Arrhenius 139/140 - the one degenerate case,
// a moisture model with constant RH and an exactly-zero pivot, where LabQuants returns garbage and we return zeros,
// exactly as the TypeScript port).
import 'dart:math' as math;

import 'js_compat_b.dart';

// ---------------------------------------------------------------------------------------------------------
// Q1E
// ---------------------------------------------------------------------------------------------------------

/// One-sided 95 % t quantile, df 1..20 from the table, 1.7 above (the original's coarse table).
const List<double> _t95 = [
  6.314, 2.92, 2.353, 2.132, 2.015, 1.943, 1.895, 1.86, 1.833, 1.812,
  1.796, 1.782, 1.771, 1.761, 1.753, 1.746, 1.74, 1.734, 1.729, 1.725,
];

double tOneSided95(int df) => (df >= 1 && df <= 20) ? _t95[df - 1] : 1.7;

/// A typed value (String, num or null) as JS `num()` read it: non-numbers and non-finite become 0.
double _num0(Object? s) {
  if (s is num) return s.isFinite ? s.toDouble() : 0;
  final n = jsNumber((s ?? '').toString());
  return n.isFinite ? n : 0;
}

/// One (time, value) pair; both may be a String, a num or null.
class Q1ePoint {
  const Q1ePoint(this.t, this.v);
  final Object? t;
  final Object? v;
}

class Q1eInput {
  const Q1eInput({required this.limit, required this.limitType, required this.scenario, required this.points});
  final Object? limit;

  /// 'lower' | 'upper'
  final String limitType;

  /// 'accelPass' | 'interPass' | 'noExtrapolate'
  final String scenario;
  final List<Q1ePoint> points;

  factory Q1eInput.fromJson(Map<String, dynamic> j) => Q1eInput(
        limit: j['limit'],
        limitType: (j['limitType'] ?? 'lower').toString(),
        scenario: (j['scenario'] ?? 'accelPass').toString(),
        points: ((j['points'] as List?) ?? const [])
            .map((p) => Q1ePoint((p as Map)['t'], p['v']))
            .toList(),
      );
}

class Q1eResult {
  const Q1eResult.failed()
      : ok = false,
        b0 = 0,
        b1 = 0,
        r2 = 0,
        syx = 0,
        intersectX = null,
        capped = null,
        scatter = const [],
        line = const [],
        ciUpper = const [],
        ciLower = const [];
  const Q1eResult({
    required this.b0,
    required this.b1,
    required this.r2,
    required this.syx,
    required this.intersectX,
    required this.capped,
    required this.scatter,
    required this.line,
    required this.ciUpper,
    required this.ciLower,
  }) : ok = true;

  final bool ok;
  final double b0, b1, r2, syx;

  /// First time the 95 % bound reaches the limit (months), or null when it never does in range.
  final double? intersectX;

  /// intersectX limited by the extrapolation rule of the scenario.
  final double? capped;
  final List<List<double>> scatter, line, ciUpper, ciLower;

  Map<String, dynamic> toJson() => ok
      ? {
          'ok': true,
          'b0': b0,
          'b1': b1,
          'r2': r2,
          'syx': syx,
          'intersectX': intersectX,
          'capped': capped,
          'scatter': scatter,
          'line': line,
          'ciUpper': ciUpper,
          'ciLower': ciLower,
        }
      : {'ok': false};
}

Q1eResult computeQ1e(Q1eInput input) {
  final limitText = (input.limit ?? '').toString().trim();
  final limit = input.limit is num ? (input.limit as num).toDouble() : jsNumber(limitText);
  if (limitText == '' || !limit.isFinite) return const Q1eResult.failed();
  final pts = input.points.map((p) => [_num0(p.t), _num0(p.v)]).toList();
  final n = pts.length;
  if (n < 3) return const Q1eResult.failed();
  final xb = pts.fold<double>(0, (s, p) => s + p[0]) / n;
  final yb = pts.fold<double>(0, (s, p) => s + p[1]) / n;
  double sxx = 0, sxy = 0, syy = 0;
  for (final p in pts) {
    final x = p[0], y = p[1];
    sxx += (x - xb) * (x - xb);
    sxy += (x - xb) * (y - yb);
    syy += (y - yb) * (y - yb);
  }
  if (sxx == 0) return const Q1eResult.failed();
  final b1 = sxy / sxx;
  final b0 = yb - b1 * xb;
  double sse = 0;
  for (final p in pts) {
    final e = p[1] - (b0 + b1 * p[0]);
    sse += e * e;
  }
  final r2 = syy == 0 ? 0.0 : 1 - sse / syy;
  final syx = math.sqrt(sse / (n - 2));
  final tq = tOneSided95(n - 2);
  final maxT = pts.map((p) => p[0]).reduce(math.max);
  final xmax = math.max(60.0, 3 * maxT);
  double half(double x) => tq * syx * math.sqrt(1 / n + ((x - xb) * (x - xb)) / sxx);
  final line = <List<double>>[];
  final ciUpper = <List<double>>[];
  final ciLower = <List<double>>[];
  for (double x = 0; x <= xmax; x += 0.5) {
    final y = b0 + b1 * x;
    line.add([x, y]);
    ciUpper.add([x, y + half(x)]);
    ciLower.add([x, y - half(x)]);
  }
  final upper = input.limitType == 'upper';
  double? intersectX;
  for (double x = 0; x <= xmax + 1e-9; x += 0.1) {
    final y = b0 + b1 * x;
    final bound = upper ? y + half(x) : y - half(x);
    if (upper ? bound >= limit : bound <= limit) {
      intersectX = x;
      break;
    }
  }
  double? capped;
  if (intersectX != null) {
    final double cap;
    if (input.scenario == 'accelPass') {
      cap = math.min(2 * maxT, maxT + 12);
    } else if (input.scenario == 'interPass') {
      cap = math.min(1.5 * maxT, maxT + 6);
    } else {
      cap = maxT;
    }
    capped = math.min(intersectX, cap);
  }
  return Q1eResult(
    b0: b0,
    b1: b1,
    r2: r2,
    syx: syx,
    intersectX: intersectX,
    capped: capped,
    scatter: pts,
    line: line,
    ciUpper: ciUpper,
    ciLower: ciLower,
  );
}

// ---------------------------------------------------------------------------------------------------------
// Arrhenius (ASAP)
// ---------------------------------------------------------------------------------------------------------

class ArrheniusPoint {
  const ArrheniusPoint(this.t, this.v);
  final Object? t;
  final Object? v;
}

class ArrheniusStation {
  const ArrheniusStation({required this.tempC, required this.rh, required this.points});
  final Object? tempC;
  final Object? rh;
  final List<ArrheniusPoint> points;
}

class ArrheniusInput {
  const ArrheniusInput({
    required this.model,
    required this.order,
    required this.limit,
    required this.initial,
    required this.targetTemp,
    required this.targetRh,
    required this.stations,
  });

  /// 'standard' | 'moistureModified'
  final String model;

  /// 'zero' | 'first'
  final String order;
  final Object? limit, initial, targetTemp, targetRh;
  final List<ArrheniusStation> stations;

  factory ArrheniusInput.fromJson(Map<String, dynamic> j) => ArrheniusInput(
        model: (j['model'] ?? 'standard').toString(),
        order: (j['order'] ?? 'zero').toString(),
        limit: j['limit'],
        initial: j['initial'],
        targetTemp: j['targetTemp'],
        targetRh: j['targetRh'],
        stations: ((j['stations'] as List?) ?? const []).map((s) {
          final m = s as Map;
          return ArrheniusStation(
            tempC: m['tempC'],
            rh: m['rh'],
            points: ((m['points'] as List?) ?? const []).map((p) => ArrheniusPoint((p as Map)['t'], p['v'])).toList(),
          );
        }).toList(),
      );
}

class ArrheniusRate {
  const ArrheniusRate(this.i, this.k, this.r2);

  /// Index of the station in the input.
  final int i;
  final double k, r2;
  Map<String, dynamic> toJson() => {'i': i, 'k': k, 'r2': r2};
}

class ArrheniusGlobal {
  const ArrheniusGlobal({required this.r2, required this.ea, this.humidity, required this.shelfLife, required this.spots});
  final double r2;

  /// Activation energy, J/mol.
  final double ea;

  /// Humidity coefficient (moisture-modified model only).
  final double? humidity;
  final double shelfLife;

  /// Two end points of the fitted line in (1000/T, ln k).
  final List<List<double>> spots;
  Map<String, dynamic> toJson() => {
        'r2': r2,
        'ea': ea,
        if (humidity != null) 'humidity': humidity,
        'shelfLife': shelfLife,
        'spots': spots,
      };
}

class ArrheniusResult {
  const ArrheniusResult(this.rates, this.global);
  final List<ArrheniusRate> rates;
  final ArrheniusGlobal? global;
  Map<String, dynamic> toJson() => {'rates': rates.map((r) => r.toJson()).toList(), 'global': global?.toJson()};
}

const double _gasConstant = 8.3144;

/// JS numOrNaN: numbers pass through, null/blank -> NaN, text -> Number(text).
double _numOrNaN(Object? s) {
  if (s is num) return s.toDouble();
  final t = (s ?? '').toString().trim();
  return t == '' ? double.nan : jsNumber(t);
}

class _Fit {
  _Fit(this.a, this.b, this.r2);
  final double a, b, r2;
}

/// Least squares from raw sums (matches the original's rounding behaviour, which matters for r2).
_Fit _sumsFit(List<double> xs, List<double> ys) {
  final m = xs.length;
  double sx = 0, sy = 0, sxx = 0, sxy = 0, syy = 0;
  for (var i = 0; i < m; i++) {
    sx += xs[i];
    sy += ys[i];
    sxx += xs[i] * xs[i];
    sxy += xs[i] * ys[i];
    syy += ys[i] * ys[i];
  }
  final b = (m * sxy - sx * sy) / (m * sxx - sx * sx);
  final a = (sy - b * sx) / m;
  double sse = 0;
  for (var i = 0; i < m; i++) {
    final e = ys[i] - a - b * xs[i];
    sse += e * e;
  }
  return _Fit(a, b, 1 - sse / (syy - (sy * sy) / m));
}

/// Solves a 3x3 system by Gaussian elimination with partial pivoting; null when it is singular.
List<double>? _solve3(List<List<double>> a, List<double> b) {
  final m = [for (var i = 0; i < 3; i++) [...a[i], b[i]]];
  for (var i = 0; i < 3; i++) {
    var p = i;
    for (var j = i + 1; j < 3; j++) {
      if (m[j][i].abs() > m[p][i].abs()) p = j;
    }
    if (m[p][i].abs() < 1e-9) return null;
    final tmp = m[i];
    m[i] = m[p];
    m[p] = tmp;
    for (var j = i + 1; j < 3; j++) {
      final f = m[j][i] / m[i][i];
      for (var k = i; k < 4; k++) {
        m[j][k] -= f * m[i][k];
      }
    }
  }
  final x = [0.0, 0.0, 0.0];
  for (var i = 2; i >= 0; i--) {
    var s = m[i][3];
    for (var k = i + 1; k < 3; k++) {
      s -= m[i][k] * x[k];
    }
    x[i] = s / m[i][i];
  }
  return x;
}

ArrheniusResult computeArrhenius(ArrheniusInput q) {
  final first = q.order == 'first';
  final rates = <ArrheniusRate>[];
  final used = <List<double>>[]; // [k, T, rh]
  for (var i = 0; i < q.stations.length; i++) {
    final s = q.stations[i];
    final pts = s.points
        .map((p) => [_numOrNaN(p.t), _numOrNaN(p.v)])
        .where((p) => p[0].isFinite && p[1].isFinite)
        .toList();
    if (pts.length < 2) continue;
    final ys = pts.map((p) => first ? jsLog(p[1]) : p[1]).toList();
    if (ys.any((y) => !y.isFinite)) continue;
    final f = _sumsFit(pts.map((p) => p[0]).toList(), ys);
    final k = f.b.abs();
    rates.add(ArrheniusRate(i, k, f.r2));
    used.add([k, _numOrNaN(s.tempC), _numOrNaN(s.rh)]);
  }

  final moist = q.model == 'moistureModified';
  final st = used.where((s) => s[0] > 0).toList();
  if (st.length < (moist ? 3 : 2)) return ArrheniusResult(rates, null);
  final xs = st.map((s) => 1000 / (s[1] + 273.15)).toList();
  final ys = st.map((s) => jsLog(s[0])).toList();
  final rhMean = st.fold<double>(0, (u, s) => u + s[2]) / st.length;
  final targetRh = _numOrNaN(q.targetRh);
  double a, b, c = 0, r2;
  if (!moist) {
    final f = _sumsFit(xs, ys);
    a = f.a;
    b = f.b;
    r2 = f.r2;
  } else {
    final x = [for (var i = 0; i < st.length; i++) [1.0, xs[i], st[i][2]]];
    final xtx = [for (var i = 0; i < 3; i++) [0.0, 0.0, 0.0]];
    final xty = [0.0, 0.0, 0.0];
    for (var i = 0; i < x.length; i++) {
      final row = x[i];
      for (var p = 0; p < 3; p++) {
        xty[p] += row[p] * ys[i];
        for (var r = 0; r < 3; r++) {
          xtx[p][r] += row[p] * row[r];
        }
      }
    }
    final sol = _solve3(xtx, xty);
    if (sol == null) {
      // Humidity is constant across the stations: the model cannot be separated; the original reports zeros.
      a = 0;
      b = 0;
      c = 0;
      r2 = 0;
    } else {
      a = sol[0];
      b = sol[1];
      c = sol[2];
      final yb = ys.fold<double>(0, (u, v) => u + v) / ys.length;
      double sse = 0, sst = 0;
      for (var i = 0; i < x.length; i++) {
        final e = ys[i] - (a + b * x[i][1] + c * x[i][2]);
        sse += e * e;
        sst += (ys[i] - yb) * (ys[i] - yb);
      }
      r2 = sst == 0 ? 1 : 1 - sse / sst;
    }
  }
  final ea = -b * _gasConstant * 1000;
  final xT = 1000 / (_numOrNaN(q.targetTemp) + 273.15);
  final kT = math.exp(a + b * xT + (moist ? c * targetRh : 0));
  final limit = _numOrNaN(q.limit);
  final initial = _numOrNaN(q.initial);
  final shelfLife = first ? jsLog(initial / limit) / kT : (initial - limit) / kT;
  final xmin = xs.reduce(math.min);
  final xmax = xs.reduce(math.max);
  final pad = (xmax - xmin) * 0.1;
  double line(double x) => a + b * x + (moist ? c * rhMean : 0);
  return ArrheniusResult(
    rates,
    ArrheniusGlobal(
      r2: r2,
      ea: ea,
      humidity: moist ? c : null,
      shelfLife: shelfLife,
      spots: [
        [xmin - pad, line(xmin - pad)],
        [xmax + pad, line(xmax + pad)],
      ],
    ),
  );
}
