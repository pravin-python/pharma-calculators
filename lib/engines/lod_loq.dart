// LOD / LOQ from a stock-dilution calibration (endpoint lod_loq, "advanced" form).
//
// Reverse-engineered from the captured live corpus (test_fixtures/lod_loq.json, 151 records):
//  - number cells: blank / non-numeric -> missing; stock weight, volumes, row ml and areas default to 0 when
//    missing, stock and row dilutions default to 1 (an explicit 0 stays 0 and gives a zero concentration);
//  - potency missing or not positive -> 100 %; MW-I / MW-II give base / salt only when both are positive, else 1;
//  - stock conc = weight x potency / 100 x factor x 1000 / dilution x (mlTaken2 / dilution2), the last factor
//    applying only when both are numeric and dilution2 is not 0;
//  - row conc = stockConc x ml / dilution (0 for a zero dilution); response = mean of the injections above 0;
//    a level is used only with conc > 0 and a response; the line is fitted on n >= 3 levels;
//  - sigma = residual SD (n - 2); LOD = 3.3 sigma / slope, LOQ = 10 sigma / slope (0 when slope <= 0);
//  - test conc = testWt x potency / 100 / testDil1 x 1000 x (testMl / testDil2): 0 when testDil1 is missing or 0,
//    and the testMl / testDil2 factor applies only when both are non-zero numbers.
// Verified by test/engines/lod_loq_test.dart.
import 'dart:math' as math;

double? _n(dynamic v) {
  if (v is num) return v.isFinite ? v.toDouble() : null;
  if (v == null) return null;
  final s = v.toString().trim();
  if (s.isEmpty) return null;
  final x = double.tryParse(s);
  return x != null && x.isFinite ? x : null;
}

/// Result of [lodLoqFit]: the fitted line and the limits.
class LodLoqFit {
  const LodLoqFit(
    this.slope,
    this.intercept,
    this.correlation,
    this.residualSd,
    this.lod,
    this.loq,
    this.n,
    this.rss,
  );
  final double slope, intercept, correlation, residualSd, lod, loq, rss;
  final int n;
  double get r2 => correlation * correlation;
}

/// Least squares of [y] on [x] (raw sums, as the server does). Null for fewer than 3 points or a degenerate x.
LodLoqFit? lodLoqFit(List<double> x, List<double> y) {
  final n = x.length;
  if (n < 3) return null;
  double sx = 0, sy = 0, sxx = 0, syy = 0, sxy = 0;
  for (var i = 0; i < n; i++) {
    sx += x[i];
    sy += y[i];
    sxx += x[i] * x[i];
    syy += y[i] * y[i];
    sxy += x[i] * y[i];
  }
  final den = n * sxx - sx * sx;
  if (den == 0) return null;
  final slope = (n * sxy - sx * sy) / den;
  final intercept = (sy - slope * sx) / n;
  final rden2 = den * (n * syy - sy * sy);
  final rden = rden2 > 0 ? math.sqrt(rden2) : 0.0;
  final r = rden == 0 ? 0.0 : (n * sxy - sx * sy) / rden;
  double rss = 0;
  for (var i = 0; i < n; i++) {
    final e = y[i] - (slope * x[i] + intercept);
    rss += e * e;
  }
  final sd = math.sqrt(rss / (n - 2));
  return LodLoqFit(
    slope,
    intercept,
    r,
    sd,
    slope > 0 ? 3.3 * sd / slope : 0,
    slope > 0 ? 10 * sd / slope : 0,
    n,
    rss,
  );
}

Map<String, dynamic> computeLodLoq(Map<String, dynamic> req) {
  final pot = _n(req['potency']);
  final potency = pot != null && pot > 0 ? pot : 100.0;
  final mb = _n(req['mwBase']), ms = _n(req['mwSalt']);
  final mwf = mb != null && mb > 0 && ms != null && ms > 0 ? mb / ms : 1.0;

  final stockOut = <Map<String, dynamic>>[];
  final stockConc = <double>[];
  for (final raw in (req['stocks'] as List? ?? const [])) {
    final s = raw is Map ? raw : const {};
    final v1 = _n(s['val1']) ?? 0;
    final v2 = _n(s['val2']) ?? 1;
    final m2 = _n(s['ml2']);
    final d2 = _n(s['dil2']);
    final base = v2 != 0 ? v1 * potency / 100 * mwf * 1000 / v2 : 0.0;
    final c = base * (m2 != null && d2 != null && d2 != 0 ? m2 / d2 : 1);
    stockConc.add(c);
    stockOut.add({
      'weightOrVol': v1,
      'dilution': v2,
      'mlTaken2': m2,
      'dilution2': d2,
      'conc': c,
    });
  }

  final rowOut = <Map<String, dynamic>>[];
  final xs = <double>[], ys = <double>[];
  for (final raw in (req['rows'] as List? ?? const [])) {
    final r = raw is Map ? raw : const {};
    final si = (_n(r['stock']) ?? 0).truncate();
    final sc = si >= 0 && si < stockConc.length ? stockConc[si] : 0.0;
    final ml = _n(r['ml']) ?? 0;
    final dl = _n(r['dil']) ?? 1;
    final a1 = _n(r['a1']) ?? 0, a2 = _n(r['a2']) ?? 0;
    rowOut.add({
      'stockConc': sc,
      'mlTaken': ml,
      'dilution': dl,
      'area1': a1,
      'area2': a2,
    });
    final conc = dl != 0 ? sc * ml / dl : 0.0;
    final inj = [if (a1 > 0) a1, if (a2 > 0) a2];
    if (conc > 0 && inj.isNotEmpty) {
      xs.add(conc);
      ys.add(inj.reduce((a, b) => a + b) / inj.length);
    }
  }

  final fit = lodLoqFit(xs, ys);
  final tw = _n(req['testWt']) ?? 0;
  final td1 = _n(req['testDil1']) ?? 0;
  final tm = _n(req['testMl']);
  final td2 = _n(req['testDil2']);
  final testConc =
      (td1 != 0 ? tw * potency / 100 / td1 * 1000 : 0.0) *
      (tm != null && tm != 0 && td2 != null && td2 != 0 ? tm / td2 : 1);

  return {
    'stocks': stockOut,
    'rows': rowOut,
    'result': fit == null
        ? null
        : {
            'slope': fit.slope,
            'intercept': fit.intercept,
            'r2': fit.r2,
            'correlation': fit.correlation,
            'residualSd': fit.residualSd,
            'lod': fit.lod,
            'loq': fit.loq,
            'n': fit.n,
          },
    'testConc': testConc,
  };
}
