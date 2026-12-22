// Linearity of an assay or dissolution method (LabQuants endpoint linearity_assay_diss):
// up to three stock solutions (weight, potency and salt corrected, up to three dilution
// stages); each linearity level takes a volume of a stock made up to a volume and is
// injected in replicate; peak area is regressed on concentration.
//
// Ported 1:1 from the TypeScript engine linearityAssay.ts (ChemBrain repo).
// Source corpus: labquants_capture/corpus/linearity_assay_diss.json (151 live records,
// 67 ok + 84 validation errors).
// Verification: test/engines/linearity_assay_test.dart - 149/151 match, identical to the TS port (2 server-side float-noise cases).
import 'dart:math' as math;

import 'assay_std.dart';
import 'assay_validation.dart' show complies, doesNotComply;

class Regression {
  final int n;
  final double slope;
  final double intercept;
  final double r;
  final double r2;
  final double? syx;
  final double rss;
  Regression(this.n, this.slope, this.intercept, this.r, this.r2, this.syx, this.rss);
}

/// Least squares of y on x from raw sums. Null when there are fewer than two distinct x.
Regression? regress(List<double> x, List<double> y) {
  final n = x.length;
  if (n < 2) return null;
  double sx = 0, sy = 0, sxx = 0, syy = 0, sxy = 0;
  for (final v in x) {
    sx += v;
  }
  for (final v in y) {
    sy += v;
  }
  for (final v in x) {
    sxx += v * v;
  }
  for (final v in y) {
    syy += v * v;
  }
  for (var i = 0; i < n; i++) {
    sxy += x[i] * y[i];
  }
  final den = n * sxx - sx * sx;
  if (den == 0) return null;
  final slope = (n * sxy - sx * sy) / den;
  final intercept = (sy - slope * sx) / n;
  final rden = math.sqrt(den * (n * syy - sy * sy));
  final r = rden == 0 ? 0.0 : (n * sxy - sx * sy) / rden;
  double rss = 0;
  for (var i = 0; i < n; i++) {
    final e = y[i] - (slope * x[i] + intercept);
    rss += e * e;
  }
  return Regression(n, slope, intercept, r, r * r, n > 2 ? math.sqrt(rss / (n - 2)) : null, rss);
}

Map<String, dynamic> _fail(String error) => {'ok': false, 'error': error};

List<Map<String, dynamic>> _stockPreps(List<dynamic> list, double potency, double mw) {
  final out = <Map<String, dynamic>>[];
  for (var i = 0; i < list.length; i++) {
    final s = mapOf(list[i]);
    final wt = numOf(s['wt']);
    final sd1 = numOf(s['dil1']);
    double? conc1, conc2, fin;
    if (pos(wt) && pos(sd1)) {
      conc1 = (((wt! * potency) / 100) * mw * 1000) / sd1!;
      final a = stage(s['ml2'], s['dil2']);
      if (a == 'skip') {
        conc2 = conc1;
      } else if (a == 'ok') {
        conc2 = (conc1 * numOf(s['ml2'])!) / numOf(s['dil2'])!;
      }
      if (conc2 != null) {
        final b = stage(s['ml3'], s['dil3']);
        if (b == 'skip') {
          fin = conc2;
        } else if (b == 'ok') {
          fin = (conc2 * numOf(s['ml3'])!) / numOf(s['dil3'])!;
        }
      }
    }
    out.add({'stockNo': i + 1, 'conc1': conc1, 'conc2': conc2, 'finalConc': fin});
  }
  return out;
}

double _dp(dynamic v, double d) {
  final n = numOf(v);
  return n == null ? d : n.floorToDouble();
}

Map<String, dynamic> linearityAssayDiss(Map<String, dynamic> r) {
  // test concentration, ug/mL: the sample at 100 % of label
  final avgWt = numOf(r['avgWt']);
  final label = numOf(r['labelClaim']);
  final sampleWt = numOf(r['sampleWt']);
  final d1 = numOf(r['sampleDil1']);
  final ml2 = numOf(r['sampleMl2']);
  final dil2 = numOf(r['sampleDil2']);
  final k2 = stage(r['sampleMl2'], r['sampleDil2']);
  double? testConc;
  if (pos(sampleWt) && pos(d1)) {
    if (k2 == 'bad') return _fail('Complete both mL Taken and Dilution-2 for Test Concentration, or clear both.');
    // with no usable label claim / average weight the sample is taken as one unit at label
    final ratio = pos(avgWt) && pos(label) ? label! / avgWt! : 1.0;
    testConc = (ratio * sampleWt! * 1000) / d1!;
    if (k2 == 'ok') testConc = (testConc * ml2!) / dil2!;
  }

  final potency = numOf(r['potency']);
  if (!pos(potency)) return _fail('Enter a positive Analyte Potency (%).');
  final mw = mwFactorLenient(r['mwBase'], r['mwSalt']);
  if (mw == null) return _fail('Enter positive MW-I and MW-II values.');

  final stocks = _stockPreps(listOf(r['stocks']), potency!, mw);

  final levelList = listOf(r['levels']);
  final levels = <Map<String, dynamic>>[];
  for (var i = 0; i < levelList.length; i++) {
    final lv = mapOf(levelList[i]);
    final sn = numOf(lv['stockNo']);
    final stockNo = sn == null ? 0.0 : jsTrunc(sn);
    final si = stockNo - 1;
    Map<String, dynamic>? st;
    if (si >= 0 && si < stocks.length) st = stocks[si.toInt()];
    final ml = numOf(lv['mlTaken']);
    final dm = numOf(lv['dilutionMl']);
    final areas = <double>[
      for (final a in listOf(lv['areas']))
        if (numOf(a) != null) numOf(a)!,
    ];
    final double? conc = st != null && st['finalConc'] != null && pos(ml) && pos(dm) ? ((st['finalConc'] as double) * ml!) / dm! : null;
    levels.add({
      'levelNo': i + 1,
      'stockNo': stockNo,
      'mlTaken': ml,
      'dilutionMl': dm,
      'conc': conc,
      'pctOfTestConc': null,
      'meanArea': conc != null && areas.isNotEmpty ? mean(areas) : null,
      'fitted': null,
    });
  }
  final usable = levels.where((l) => l['conc'] != null && l['meanArea'] != null).toList();
  const noData = 'Enter valid stock preparation and at least 2 linearity levels with areas.';
  if (usable.length < 2) return _fail(noData);
  final reg = regress(usable.map((l) => l['conc'] as double).toList(), usable.map((l) => l['meanArea'] as double).toList());
  if (reg == null) return _fail(noData);
  for (final l in usable) {
    l['fitted'] = reg.slope * (l['conc'] as double) + reg.intercept;
  }
  for (final l in levels) {
    if (testConc != null && l['conc'] != null) l['pctOfTestConc'] = ((l['conc'] as double) / testConc) * 100;
  }

  // the 100 % level: the one chosen, or the level closest to 100 % of the test concentration
  int? used;
  final pick = numOf(r['level100Index']);
  if (pick != null && usable.any((l) => (l['levelNo'] as int).toDouble() == jsTrunc(pick))) {
    used = jsTrunc(pick).toInt();
  } else if (testConc != null) {
    double best = double.infinity;
    for (final l in usable) {
      final d = ((l['pctOfTestConc'] as double) - 100).abs();
      if (d < best) {
        best = d;
        used = l['levelNo'] as int;
      }
    }
  }
  final double? meanArea100 = used != null ? levels[used - 1]['meanArea'] as double? : null;
  final double? yIntPct = pos(meanArea100) ? (reg.intercept / meanArea100!) * 100 : null;
  final pcts = <double>[
    for (final l in usable)
      if (l['pctOfTestConc'] != null) l['pctOfTestConc'] as double,
  ];

  final rLim = numOf(r['rNlt']);
  final r2Lim = numOf(r['r2Nlt']);
  final yLim = numOf(r['yInterceptNmt']);
  final String? rStatus = pos(rLim) ? (reg.r >= rLim! ? complies : doesNotComply) : null;
  final String? r2Status = pos(r2Lim) ? (reg.r2 >= r2Lim! ? complies : doesNotComply) : null;
  final String? yIntStatus = pos(yLim) && yIntPct != null ? (yIntPct.abs() <= yLim! ? complies : doesNotComply) : null;
  final all = [rStatus, r2Status, yIntStatus].where((x) => x != null).toList();
  final String? overallStatus = all.isEmpty ? null : all.every((x) => x == complies) ? complies : doesNotComply;
  return {
    'ok': true,
    'testConc': testConc,
    'mwFactor': mw,
    'stocks': stocks,
    'levels': levels,
    'nLevels': usable.length,
    'slope': reg.slope,
    'intercept': reg.intercept,
    'r': reg.r,
    'r2': reg.r2,
    'syx': reg.syx,
    'rss': reg.n > 2 ? reg.rss : null,
    'level100Used': used,
    'meanArea100': meanArea100,
    'yInterceptPct': yIntPct,
    'rangeMinPct': pcts.isNotEmpty ? pcts.reduce(math.min) : null,
    'rangeMaxPct': pcts.isNotEmpty ? pcts.reduce(math.max) : null,
    'rStatus': rStatus,
    'r2Status': r2Status,
    'yIntStatus': yIntStatus,
    'reportedSlope': fixed(reg.slope, _dp(r['dpSlope'], 2)),
    'reportedIntercept': fixed(reg.intercept, _dp(r['dpIntercept'], 2)),
    'reportedR': fixed(reg.r, _dp(r['dpR'], 4)),
    'reportedR2': fixed(reg.r2, _dp(r['dpR2'], 4)),
    'reportedYIntPct': fixed(yIntPct, _dp(r['dpYInt'], 2)),
    'reportedRss': fixed(reg.n > 2 ? reg.rss : null, _dp(r['dpRss'], 0)),
    'overallStatus': overallStatus,
  };
}
