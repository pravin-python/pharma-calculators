// Related-substances validation calculators ported from LabQuants: rs_method_precision,
// rs_sample_stability, rs_std_stability, rs_loq_precision, rs_recovery, rs_linearity_rrf,
// rs_multiple_std.
//
// Ported 1:1 from the TypeScript engine rsValidation.ts (ChemBrain repo).
// Source corpus: labquants_capture/corpus/rs_{method_precision, sample_stability, std_stability,
// loq_precision, recovery, linearity_rrf, multiple_std}.json (151 live records each, errors included).
// Verification: test/engines/rs_validation_test.dart - 151/151 for six endpoints and 149/151 for
// rs_linearity_rrf (2 float-noise cases at ~1e-12 on residuals), identical to the TS port.
//
// Inputs are the request maps exactly as the screen holds them; each function returns the
// result map LabQuants answered with.
import 'dart:math' as math;

import 'rs_shared.dart';

String? fix(double? n, int dp, [String? na = 'Not applicable']) => n == null ? na : jsToFixed(n, dp);

String _js(dynamic v) => v == null ? 'undefined' : v.toString();

bool _truthyNum(double? v) => v != null && v != 0 && !v.isNaN;

/// Overall verdict of several checks: any failure fails, otherwise any pass passes, otherwise nothing was judged.
String? overall(List<String?> parts) {
  if (parts.any((p) => p == doesNotComply)) return doesNotComply;
  if (parts.any((p) => p == complies)) return complies;
  return null;
}

double? _meanOrNull(List<double> v) => v.isNotEmpty ? mean(v) : null;
double _max(Iterable<double> v) => v.reduce(math.max);
double _sum(Iterable<double> v) => v.fold<double>(0, (a, b) => a + b);

const Map<String, String> stdErrors = {
  'potency': 'Enter a positive Standard Potency (%).',
  'mw': 'Enter positive MW-I and MW-II values.',
  'chain': 'Check standard weight and dilution steps (complete or clear pairs).',
  'formulation': 'Enter positive Average Weight and Label Claim for Formulation mode.',
};

/// Validates the standard block the way the related-substances calculators do; returns the error result or null.
Map<String, dynamic>? stdBlockErrors(StdPrep sp, [Map<String, String> errs = stdErrors]) {
  if (!sp.potencyOk) return {'ok': false, 'error': errs['potency']};
  if (sp.mwFactor == null) return {'ok': false, 'error': errs['mw']};
  if (sp.stdConc == null) return {'ok': false, 'error': errs['chain'], 'stdStageConcs': sp.stdStageConcs};
  return null;
}

Map<String, dynamic> _stdFields(StdPrep sp) => {
      'mwFactor': sp.mwFactor,
      'stdConc': sp.stdConc,
      'stdStageConcs': sp.stdStageConcs,
      'stdMean': sp.stdMean,
      'stdSd': sp.stdSd,
      'stdRsd': sp.stdRsd,
      'bktRsds': sp.bktRsds,
    };

/// Level (% of label) above which an impurity is judged by %RSD instead of |diff| when none is typed.
const double defaultCriteria = 0.2;

double? sampleConc(dynamic wt, dynamic dil1, dynamic ml2, dynamic dil2) {
  final w = numOf(wt);
  final d1 = numOf(dil1);
  if (!pos(w) || !pos(d1)) return null;
  double c = (w! / d1!) * 1000;
  final a = numOf(ml2);
  final b = numOf(dil2);
  if (a != null || b != null) {
    if (!pos(a) || !pos(b)) return null;
    c = (c * a!) / b!;
  }
  return c;
}

/// Scale applied to an impurity % for a formulation: amount per unit as % of label claim.
double? formulationFactor(dynamic type, dynamic avgWt, dynamic claim) {
  if (type != 'Formulation') return 1;
  final a = numOf(avgWt);
  final c = numOf(claim);
  return pos(a) && pos(c) ? a! / c! : null;
}

// -- method precision ----------------------------------------------------------

Map<String, dynamic> computeMethodPrecision(Map<String, dynamic> inp) {
  final ff = formulationFactor(inp['productType'], inp['avgWt'], inp['labelClaim']);
  if (ff == null) return {'ok': false, 'error': stdErrors['formulation']};
  final sp = stdPrep(inp, 1000);
  final err = stdBlockErrors(sp);
  if (err != null) return err;
  final critLevel = numOf(inp['criteriaLevelPct']) ?? defaultCriteria;
  final diffLimit = numOf(inp['diffLimit']);
  final impRsdLimit = numOf(inp['impRsdLimit']);
  final totalRsdLimit = numOf(inp['totalRsdLimit']);

  final prepList = listOf(inp['preparations']);
  final prepConcs = <Map<String, dynamic>>[];
  for (var i = 0; i < prepList.length; i++) {
    final p = mapOf(prepList[i]);
    prepConcs.add({
      'prepNo': i + 1,
      'sampleWt': numOf(p['sampleWt']),
      'sampleConc': sampleConc(p['sampleWt'], p['sampleDil1'], p['sampleMl2'], p['sampleDil2']),
      'rt': numOf(p['rt']),
    });
  }
  final impurities = listOf(inp['impurities']).map((ii) {
    final imp = mapOf(ii);
    final rf = numOf(imp['rf']);
    final loq = numOf(imp['loqPct']);
    final cells = <Map<String, dynamic>>[];
    for (var k = 0; k < prepConcs.length; k++) {
      final c = impurityCell(
        at(imp['areas'], k),
        stdMean: sp.stdMean,
        stdConc: sp.stdConc,
        sampleConc: prepConcs[k]['sampleConc'] as double?,
        factor: rf == null ? 1 : (pos(rf) ? rf : null),
        type: inp['factorType'],
        loq: loq,
        scale: ff,
      );
      cells.add({'tag': c.tag, 'value': c.pct});
    }
    final vals = <double>[for (final c in cells) if (c['value'] != null) c['value'] as double];
    final n = vals.length;
    final m = n > 0 ? mean(vals) : null;
    final rsd = rsdPct(vals);
    final double? maxDiff = m == null ? null : _max(vals.map((v) => (v - m).abs()));
    final byRsd = n > 0 && m! >= critLevel;
    final String? judgedBy = n == 0 ? null : (byRsd ? '% RSD' : '|diff|');
    String? status;
    if (judgedBy == '|diff|') {
      status = !pos(diffLimit) || maxDiff == null ? null : (maxDiff <= diffLimit! ? complies : doesNotComply);
    } else if (judgedBy == '% RSD') {
      status = !pos(impRsdLimit) || rsd == null ? null : (rsd <= impRsdLimit! ? complies : doesNotComply);
    }
    final rrt = numOf(imp['rrt']);
    return <String, dynamic>{
      'srNo': imp['srNo'],
      'category': imp['category'],
      'name': imp['name'],
      'displayName': !pos(rrt) ? imp['name'] : '${_js(imp['name'])} (RRT ${jsToFixed(rrt!, 2)})',
      'rrt': rrt,
      'rf': rf ?? 1,
      'loqPct': loq,
      'n': n,
      'cells': cells,
      'mean': m,
      'sd': n > 0 ? (n > 1 ? sd(vals) : null) : null,
      'rsd': rsd,
      'maxDiff': maxDiff,
      'judgedBy': judgedBy,
      'status': status,
    };
  }).toList();

  List<double?> perPrep(bool Function(dynamic c) cat, bool sum) {
    final out = <double?>[];
    for (var k = 0; k < prepConcs.length; k++) {
      if (prepConcs[k]['sampleConc'] == null) {
        out.add(null);
        continue;
      }
      final v = <double>[
        for (final i in impurities)
          if (cat(i['category']) && (i['cells'] as List)[k]['value'] != null) (i['cells'] as List)[k]['value'] as double,
      ];
      if (v.isEmpty) {
        out.add(null);
      } else {
        out.add(sum ? _sum(v) : _max(v));
      }
    }
    return out;
  }

  final totalPerPrep = perPrep((_) => true, true);
  final singleMaxKnownPerPrep = perPrep((c) => c == 'known', false);
  final singleMaxUnknownPerPrep = perPrep((c) => c != 'known', false);
  final totals = <double>[for (final t in totalPerPrep) if (t != null) t];
  final totalMean = _meanOrNull(totals);
  final totalRsd = rsdPct(totals);
  final double? totalMaxDiff = totalMean == null ? null : _max(totals.map((t) => (t - totalMean).abs()));
  final String? totalStatus = !pos(totalRsdLimit) || totalRsd == null ? null : (totalRsd <= totalRsdLimit! ? complies : doesNotComply);
  final diffs = <double>[
    for (final i in impurities)
      if (i['judgedBy'] == '|diff|' && i['maxDiff'] != null) i['maxDiff'] as double,
  ];
  final double? highestDiff = diffs.isNotEmpty ? _max(diffs) : null;
  final String? highestDiffStatus = highestDiff == null || !pos(diffLimit) ? null : (highestDiff <= diffLimit! ? complies : doesNotComply);
  final rsds = <double>[
    for (final i in impurities)
      if (i['judgedBy'] == '% RSD' && i['rsd'] != null) i['rsd'] as double,
  ];
  final double? highestImpRsd = rsds.isNotEmpty ? _max(rsds) : null;
  final String? highestImpRsdStatus = highestImpRsd == null || !pos(impRsdLimit) ? null : (highestImpRsd <= impRsdLimit! ? complies : doesNotComply);
  return {
    'ok': true,
    ..._stdFields(sp),
    'prepConcs': prepConcs,
    'impurities': impurities,
    'totalPerPrep': totalPerPrep,
    'singleMaxKnownPerPrep': singleMaxKnownPerPrep,
    'singleMaxUnknownPerPrep': singleMaxUnknownPerPrep,
    'totalMean': totalMean,
    'totalSd': totals.length > 1 ? sd(totals) : null,
    'totalRsd': totalRsd,
    'totalMaxDiff': totalMaxDiff,
    'totalStatus': totalStatus,
    'highestDiff': highestDiff,
    'highestDiffStatus': highestDiffStatus,
    'highestImpRsd': highestImpRsd,
    'highestImpRsdStatus': highestImpRsdStatus,
    'reportedTotalMean': fix(totalMean, decimals(inp['dpTotalMean'], 2), null),
    'reportedTotalRsd': fix(totalRsd, decimals(inp['dpTotalRsd'], 1), null),
    'reportedHighestDiff': fix(highestDiff, decimals(inp['dpMaxDiff'], 3)),
    'reportedHighestImpRsd': fix(highestImpRsd, decimals(inp['dpMaxRsd'], 1)),
    'overallStatus': overall([totalStatus, highestDiffStatus, highestImpRsdStatus]),
  };
}

// -- standard solution stability -----------------------------------------------

/// Hours of each time point after the first, from the date / time typed ('YYYY-MM-DD HH:MM'); the typed hours are the fallback.
List<double?> elapsedHours(List<dynamic> tps) {
  final re = RegExp(r'^\s*(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})');
  final t = tps.map((pp) {
    final p = mapOf(pp);
    final m = re.firstMatch((p['dateTime'] ?? '').toString());
    if (m == null) return null;
    var y = int.parse(m.group(1)!);
    if (y >= 0 && y <= 99) y += 1900; // JS Date.UTC maps years 0..99 to 1900..1999
    return DateTime.utc(y, int.parse(m.group(2)!), int.parse(m.group(3)!), int.parse(m.group(4)!), int.parse(m.group(5)!))
        .millisecondsSinceEpoch
        .toDouble();
  }).toList();
  final out = <double?>[];
  for (var i = 0; i < tps.length; i++) {
    if (t[i] != null && t[0] != null) {
      out.add((t[i]! - t[0]!) / 3600000);
    } else {
      out.add(numOf(mapOf(tps[i])['elapsedHours']));
    }
  }
  return out;
}

/// The hours the solution is stable up to: the last time point before the first one that fails (or the last, if none).
double? stableUpTo(List<double?> hours, List<String?> tpStatuses) {
  if (tpStatuses.every((x) => x == null)) return null;
  double? last = hours.isNotEmpty ? hours[0] : null;
  for (var k = 0; k < tpStatuses.length; k++) {
    if (tpStatuses[k] == doesNotComply) return last;
    if (tpStatuses[k] == complies) last = k + 1 < hours.length ? hours[k + 1] : null;
  }
  return last;
}

Map<String, dynamic> computeStdStability(Map<String, dynamic> inp) {
  final sp = stdPrep({...inp, 'stdAreas': [], 'bktAreas': []}, 1000);
  final limit = numOf(inp['diffLimit']);
  final tps = listOf(inp['timePoints']);
  final hours = elapsedHours(tps);
  final compList = listOf(inp['compounds']);
  final compounds = <Map<String, dynamic>>[];
  for (var i = 0; i < compList.length; i++) {
    final c = mapOf(compList[i]);
    final areasRaw = c['areas'];
    final nameStr = (c['name'] ?? '').toString();
    if (!(nameStr.trim() != '' || pos(numOf(at(areasRaw, 0))))) continue;
    final a = listOf(areasRaw).map(numOf).toList();
    final double? init = a.isNotEmpty ? a[0] : null;
    final tpDiffs = List<double?>.generate(math.max(0, tps.length - 1), (k) {
      final v = k + 1 < a.length ? a[k + 1] : null;
      return v == null || !pos(v) || !pos(init) ? null : ((v - init!) / init) * 100;
    });
    final abs = <double>[for (final x in tpDiffs) if (x != null) x.abs()];
    final double? maxAbsDiff = abs.isNotEmpty ? _max(abs) : null;
    final String? status = maxAbsDiff == null || !pos(limit) ? null : (maxAbsDiff <= limit! ? complies : doesNotComply);
    compounds.add({
      'srNo': i + 1,
      'name': nameStr.trim() == '' ? 'Compound ${i + 1}' : c['name'],
      'initialArea': init,
      'tpDiffs': tpDiffs,
      'maxAbsDiff': maxAbsDiff,
      'status': status,
    });
  }
  final nTp = math.max(0, tps.length - 1);
  final tpStatuses = List<String?>.generate(nTp, (k) {
    final ds = <double>[
      for (final c in compounds)
        if ((c['tpDiffs'] as List<double?>)[k] != null) (c['tpDiffs'] as List<double?>)[k]!,
    ];
    if (!pos(limit) || ds.isEmpty) return null;
    return ds.every((d) => d.abs() <= limit!) ? complies : doesNotComply;
  });
  final stable = stableUpTo(hours, tpStatuses);
  final highest = <double>[for (final c in compounds) if (c['maxAbsDiff'] != null) c['maxAbsDiff'] as double];
  final double? highestAbsDiff = highest.isNotEmpty ? _max(highest) : null;
  return {
    'ok': true,
    'mwFactor': sp.mwFactor,
    'stdConc': sp.stdConc,
    'stdStageConcs': sp.stdStageConcs,
    'elapsedHours': hours,
    'compounds': compounds,
    'tpStatuses': tpStatuses,
    'stableUpTo': stable,
    'reportedStableUpTo': fix(stable, decimals(inp['dpHours'], 1), null),
    'highestAbsDiff': highestAbsDiff,
    'reportedHighestDiff': fix(highestAbsDiff, decimals(inp['dpDiff'], 1)),
    'overallStatus': overall(compounds.map((c) => c['status'] as String?).toList()),
  };
}

// -- sample solution stability ---------------------------------------------------

/// %RSD of an initial and a later value (a missing value counts as 0).
double _pairRsd(double a, double b) => rsdPct([a, b]) ?? 0;

Map<String, dynamic> computeSampleStability(Map<String, dynamic> inp) {
  final ff = formulationFactor(inp['productType'], inp['avgWt'], inp['labelClaim']);
  if (ff == null) return {'ok': false, 'error': stdErrors['formulation']};
  final sp = stdPrep(inp, 1000);
  final err = stdBlockErrors(sp);
  if (err != null) return err;
  final conc = sampleConc(inp['sampleWt'], inp['sampleDil1'], inp['sampleMl2'], inp['sampleDil2']);
  if (conc == null) return {'ok': false, 'error': 'Enter valid Sample Wt, Dilution-1, and optional Dilution-2 pair.'};
  final crit = numOf(inp['criteriaLevelPct']) ?? defaultCriteria;
  final indLimit = numOf(inp['indivDiffLimit']);
  final totLimit = numOf(inp['totalDiffLimit']);
  final rsdLimit = numOf(inp['aboveRsdLimit']);
  final tps = listOf(inp['timePoints']);
  final hours = elapsedHours(tps);
  final nTp = tps.length;
  String judge(double? initial) => initial != null && initial >= crit ? '% RSD' : '|diff|';

  final impurities = listOf(inp['impurities']).map((ii) {
    final imp = mapOf(ii);
    final rf = numOf(imp['rf']);
    final loq = numOf(imp['loqPct']);
    final cells = List<Map<String, dynamic>>.generate(nTp, (k) {
      final c = impurityCell(
        at(imp['areas'], k),
        stdMean: sp.stdMean,
        stdConc: sp.stdConc,
        sampleConc: conc,
        factor: rf == null ? 1 : (pos(rf) ? rf : null),
        type: inp['factorType'],
        loq: loq,
        scale: ff,
      );
      return {'tag': c.tag, 'value': c.pct};
    });
    final double? v0n = cells.isNotEmpty ? cells[0]['value'] as double? : null;
    final double v0 = v0n ?? 0;
    final judgedBy = judge(v0n);
    final changes = <double>[
      for (final c in cells.skip(1)) judgedBy == '% RSD' ? _pairRsd(v0, (c['value'] as double?) ?? 0) : (((c['value'] as double?) ?? 0) - v0).abs(),
    ];
    final double? maxChange = changes.isNotEmpty ? _max(changes) : null;
    final newPeak = cells.isNotEmpty && cells[0]['tag'] == 'ND' && cells.skip(1).any((c) => c['tag'] == 'VAL');
    final limit = judgedBy == '% RSD' ? rsdLimit : indLimit;
    final String? status = newPeak ? doesNotComply : (!pos(limit) || maxChange == null ? null : (maxChange <= limit! ? complies : doesNotComply));
    final rrt = numOf(imp['rrt']);
    return <String, dynamic>{
      'srNo': imp['srNo'],
      'name': imp['name'],
      'displayName': !pos(rrt) ? imp['name'] : '${_js(imp['name'])} (RRT ${jsToFixed(rrt!, 2)})',
      'rrt': rrt,
      'rf': rf ?? 1,
      'loqPct': loq,
      'judgedBy': judgedBy,
      'cells': cells,
      'changes': changes,
      'maxChange': maxChange,
      'newPeak': newPeak,
      'status': status,
    };
  }).toList();

  final totalPerTp = List<double>.generate(nTp, (k) {
    double a = 0;
    for (final i in impurities) {
      a += ((i['cells'] as List)[k]['value'] as double?) ?? 0;
    }
    return a;
  });
  final double t0 = totalPerTp.isNotEmpty ? totalPerTp[0] : 0;
  final totalJudgedBy = judge(t0 > 0 ? t0 : null);
  final totalChanges = <double>[for (final t in totalPerTp.skip(1)) totalJudgedBy == '% RSD' ? _pairRsd(t0, t) : (t - t0).abs()];
  final double? totalMaxChange = totalChanges.isNotEmpty ? _max(totalChanges) : null;
  final totalLimit = totalJudgedBy == '% RSD' ? rsdLimit : totLimit;
  final String? totalStatus = !pos(totalLimit) || totalMaxChange == null ? null : (totalMaxChange <= totalLimit! ? complies : doesNotComply);
  final nExtra = math.max(0, nTp - 1);
  final additionalPeaksPerTp = List<int>.generate(
    nExtra,
    (k) => impurities.where((i) => (i['cells'] as List)[0]['tag'] == 'ND' && (i['cells'] as List)[k + 1]['tag'] == 'VAL').length,
  );
  final tpStatuses = List<String?>.generate(nExtra, (k) {
    final checks = <bool>[];
    for (final i in impurities) {
      final lim = i['judgedBy'] == '% RSD' ? rsdLimit : indLimit;
      final cells = i['cells'] as List;
      if (pos(lim)) checks.add((i['changes'] as List<double>)[k] <= lim!);
      checks.add(!(cells[0]['tag'] == 'ND' && cells[k + 1]['tag'] == 'VAL'));
    }
    if (pos(totalLimit)) checks.add(totalChanges[k] <= totalLimit!);
    return checks.every((b) => b) ? complies : doesNotComply;
  });
  final stable = stableUpTo(hours, tpStatuses);
  final diffMax = <double>[
    for (final i in impurities)
      if (i['judgedBy'] == '|diff|' && i['maxChange'] != null) i['maxChange'] as double,
  ];
  final double? highestDiff = diffMax.isNotEmpty ? _max(diffMax) : null;
  final diffNew = impurities.any((i) => i['judgedBy'] == '|diff|' && i['newPeak'] == true);
  final String? highestDiffStatus = diffNew ? doesNotComply : (highestDiff == null || !pos(indLimit) ? null : (highestDiff <= indLimit! ? complies : doesNotComply));
  final rsdMax = <double>[
    for (final i in impurities)
      if (i['judgedBy'] == '% RSD' && i['maxChange'] != null) i['maxChange'] as double,
  ];
  final double? highestRsd = rsdMax.isNotEmpty ? _max(rsdMax) : null;
  final String? highestRsdStatus = highestRsd == null || !pos(rsdLimit) ? null : (highestRsd <= rsdLimit! ? complies : doesNotComply);
  return {
    'ok': true,
    ..._stdFields(sp),
    'sampleConc': conc,
    'elapsedHours': hours,
    'impurities': impurities,
    'totalPerTp': totalPerTp,
    'totalJudgedBy': totalJudgedBy,
    'totalChanges': totalChanges,
    'totalMaxChange': totalMaxChange,
    'totalStatus': totalStatus,
    'additionalPeaksPerTp': additionalPeaksPerTp,
    'tpStatuses': tpStatuses,
    'stableUpTo': stable,
    'reportedStableUpTo': fix(stable, decimals(inp['dpHours'], 1), null),
    'highestDiff': highestDiff,
    'highestDiffStatus': highestDiffStatus,
    'highestRsd': highestRsd,
    'highestRsdStatus': highestRsdStatus,
    'reportedHighestDiff': fix(highestDiff, decimals(inp['dpDiff'], 3)),
    'reportedHighestRsd': fix(highestRsd, decimals(inp['dpRsd'], 1)),
    'reportedTotalMaxChange': fix(totalMaxChange, decimals(inp['dpTotal'], 3), null),
    'overallStatus': overall([...tpStatuses, totalStatus, highestDiffStatus, highestRsdStatus]),
  };
}

// -- LOQ precision -----------------------------------------------------------------

Map<String, dynamic> computeLoqPrecision(Map<String, dynamic> inp) {
  final dflt = numOf(inp['defaultRsdNmt']);
  final snNlt = numOf(inp['snNlt']);
  final list = listOf(inp['compounds']);
  final compounds = <Map<String, dynamic>>[];
  for (var i = 0; i < list.length; i++) {
    final c = mapOf(list[i]);
    final a = <double>[for (final x in listOf(c['areas'])) if (numOf(x) != null) numOf(x)!];
    if (!((c['name'] ?? '').toString().trim() != '' || a.isNotEmpty)) continue;
    final sn = numOf(c['snLowest']);
    final own = numOf(c['rsdNmt']);
    final double? limit = pos(own) ? own : (pos(dflt) ? dflt : null);
    final rsd = rsdPct(a);
    final String? snStatus = sn == null || !pos(snNlt) ? null : (sn >= snNlt! ? complies : doesNotComply);
    final String? rsdStatus = rsd == null || !pos(limit) ? null : (rsd <= limit! ? complies : doesNotComply);
    compounds.add({
      'srNo': i + 1,
      'name': c['name'],
      'nInj': a.length,
      'meanArea': a.isNotEmpty ? mean(a) : null,
      'snLowest': sn,
      'snStatus': snStatus,
      'rsd': rsd,
      'effectiveRsdLimit': limit,
      'status': rsdStatus == null ? null : overall([snStatus, rsdStatus]),
    });
  }
  final rs = <double>[for (final c in compounds) if (c['rsd'] != null) c['rsd'] as double];
  final double? highestRsd = rs.isNotEmpty ? _max(rs) : null;
  return {
    'ok': true,
    'compounds': compounds,
    'highestRsd': highestRsd,
    'reportedHighestRsd': fix(highestRsd, decimals(inp['dpRsd'], 1), null),
    'overallStatus': overall(compounds.map((c) => c['status'] as String?).toList()),
  };
}

// -- multiple standards --------------------------------------------------------------

Map<String, dynamic> _stdBlock(Map<String, dynamic> b, double? rsdLimit) {
  final sp = stdPrep(
    {
      'potency': b['potency'],
      'mwBase': b['mwBase'],
      'mwSalt': b['mwSalt'],
      'stdWt': b['wt'],
      'stdDil1': b['dil1'],
      'stdMl2': b['ml2'],
      'stdDil2': b['dil2'],
      'stdMl3': b['ml3'],
      'stdDil3': b['dil3'],
      'stdMl4': b['ml4'],
      'stdDil4': b['dil4'],
      'stdAreas': b['areas'],
      'bktAreas': b['bktAreas'],
    },
    1000,
    false,
    true,
  );
  final few = listOf(b['areas']).where((a) => pos(numOf(a))).length < 2;
  final List<double?> bktRsds = few ? sp.bktRsds.map<double?>((_) => null).toList() : sp.bktRsds;
  final valid = <double>[for (final x in bktRsds) if (x != null) x];
  final double? maxBkt = valid.isNotEmpty ? _max(valid) : null;
  return {
    'name': b['name'],
    'concUgMl': sp.stdConc,
    'meanArea': sp.stdMean,
    'sd': few ? null : sp.stdSd,
    'rsd': sp.stdRsd,
    'bktRsds': bktRsds,
    'maxBktRsd': maxBkt,
    'rsdComplies': sp.stdRsd == null || !pos(rsdLimit) ? null : (sp.stdRsd! <= rsdLimit! && (valid.isEmpty || maxBkt! <= rsdLimit)),
  };
}

Map<String, dynamic> computeMultipleStd(Map<String, dynamic> inp) {
  final ff = formulationFactor(inp['productType'], inp['avgWt'], inp['labelClaim']);
  final conc = sampleConc(inp['sampleWt'], inp['sampleDil1'], inp['sampleMl2'], inp['sampleDil2']);
  final rsdLimit = numOf(inp['rsdLimit']);
  final standards = listOf(inp['standards']).map((b) => _stdBlock(mapOf(b), rsdLimit)).toList();
  final apiStd = _stdBlock(mapOf(inp['apiStd']), rsdLimit);
  final mainRt = numOf(inp['mainPeakRt']);
  final dKnown = numOf(inp['defaultKnownLimit']);
  final dUnknown = numOf(inp['defaultUnknownLimit']);
  final dTotal = numOf(inp['defaultTotalLimit']);
  double? pct(double? area, Map<String, dynamic> std, double factor) =>
      !pos(area) || ff == null || conc == null || std['concUgMl'] == null || std['meanArea'] == null
          ? null
          : impurityPct(area!, std['meanArea'] as double, std['concUgMl'] as double, conc, factor, inp['factorType']) * ff;
  double? limitOf(dynamic own, double? dflt) {
    if ((own ?? '').toString().trim() == '') return pos(dflt) ? dflt : null;
    final o = numOf(own);
    return pos(o) ? o : null;
  }

  double? rrtOf(double? rt) => pos(rt) && pos(mainRt) ? rt! / mainRt! : null;

  final knownImpurities = listOf(inp['knownImpurities']).map((kk) {
    final k = mapOf(kk);
    final factor = numOf(k['factor']);
    final f = pos(factor) ? factor! : 1.0;
    final rt = numOf(k['rt']);
    final area = numOf(k['area']);
    final api = k['calcAgainst'] == 'API Std';
    Map<String, dynamic>? std;
    if (api) {
      std = apiStd;
    } else {
      final idx = jsTrunc(numOf(k['stdIndex']) ?? 0);
      if (idx >= 0 && idx < standards.length) std = standards[idx.toInt()];
    }
    final own = !api;
    final p = std != null ? pct(area, std, own ? 1 : f) : null;
    final limit = limitOf(k['limit'], dKnown);
    return <String, dynamic>{
      'name': k['name'],
      'calcAgainst': k['calcAgainst'],
      'factor': f,
      'rt': rt,
      'rrt': rrtOf(rt),
      'area': area,
      'stdMeanArea': std?['meanArea'],
      'stdConcUgMl': std?['concUgMl'],
      'pct': p,
      'isNd': std != null && std['concUgMl'] != null && std['meanArea'] != null && conc != null && ff != null && !pos(area),
      'effectiveLimit': limit,
      'exceedsLimit': p != null && limit != null && p > limit,
    };
  }).toList();
  final unknownImpurities = listOf(inp['unknownImpurities']).map((uu) {
    final u = mapOf(uu);
    final factor = numOf(u['factor']);
    final f = pos(factor) ? factor! : 1.0;
    final rt = numOf(u['rt']);
    final area = numOf(u['area']);
    final p = pct(area, apiStd, f);
    final limit = limitOf(u['limit'], dUnknown);
    return <String, dynamic>{
      'name': u['name'],
      'factor': f,
      'rt': rt,
      'rrt': rrtOf(rt),
      'area': area,
      'stdMeanArea': apiStd['meanArea'],
      'stdConcUgMl': apiStd['concUgMl'],
      'pct': p,
      'effectiveLimit': limit,
      'exceedsLimit': p != null && limit != null && p > limit,
    };
  }).toList();
  final kp = <double>[for (final k in knownImpurities) if (k['pct'] != null) k['pct'] as double];
  final up = <double>[for (final k in unknownImpurities) if (k['pct'] != null) k['pct'] as double];
  final double? maxKnownPct = kp.isNotEmpty ? _max(kp) : null;
  final double? maxUnknownPct = up.isNotEmpty ? _max(up) : null;
  final double? total = kp.length + up.length > 0 ? _sum([...kp, ...up]) : null;
  final knownExceedCount = knownImpurities.where((k) => k['exceedsLimit'] == true).length;
  final unknownExceedCount = unknownImpurities.where((k) => k['exceedsLimit'] == true).length;
  final String? knownStatus = maxKnownPct == null ? null : (knownExceedCount == 0 ? complies : doesNotComply);
  final String? unknownStatus = maxUnknownPct == null ? null : (unknownExceedCount == 0 ? complies : doesNotComply);
  final String? totalStatus = total == null || !pos(dTotal) ? null : (total <= dTotal! ? complies : doesNotComply);
  return {
    'ok': true,
    'productType': inp['productType'],
    'factorType': inp['factorType'],
    'formulationFactor': ff,
    'sampleConcUgMl': conc,
    'standards': standards,
    'apiStd': apiStd,
    'knownImpurities': knownImpurities,
    'unknownImpurities': unknownImpurities,
    'maxKnownPct': maxKnownPct,
    'reportedMaxKnown': fix(maxKnownPct, decimals(inp['dpKnown'], 2), null),
    'knownExceedCount': knownExceedCount,
    'maxUnknownPct': maxUnknownPct,
    'reportedMaxUnknown': fix(maxUnknownPct, decimals(inp['dpUnknown'], 2), null),
    'unknownExceedCount': unknownExceedCount,
    'totalImpuritiesPct': total,
    'reportedTotal': fix(total, decimals(inp['dpTotal'], 2), null),
    'knownStatus': knownStatus,
    'unknownStatus': unknownStatus,
    'totalStatus': totalStatus,
    'overallStatus': overall([knownStatus, unknownStatus, totalStatus]),
  };
}

// -- recovery (accuracy) -------------------------------------------------------------

Map<String, dynamic> _emptyStock(int i) => {'stockNo': i + 1, 'conc1': null, 'conc2': null, 'finalConc': null};

/// Spiking / linearity stock preparation shared by recovery and linearity (weight, potency, MW factor, 2 dilutions).
Map<String, dynamic> _stock(Map<String, dynamic> s, int i, double potency, double mwf) {
  final w = numOf(s['wt']);
  final d = numOf(s['dil1']);
  if (!pos(w) || !pos(d)) return _emptyStock(i);
  final c1 = ((((w! * potency) / 100) * mwf) / d!) * 1000;
  final ch = chainConcs(c1, [
    [s['ml2'], s['dil2']],
    [s['ml3'], s['dil3']],
  ]);
  if (!ch.ok) return _emptyStock(i);
  return {'stockNo': i + 1, 'conc1': c1, 'conc2': ch.concs[0], 'finalConc': ch.concs[1] ?? ch.concs[0] ?? c1};
}

Map<String, dynamic>? _stockAt(List<Map<String, dynamic>> stocks, double sn) {
  final idx = sn - 1;
  return idx >= 0 && idx < stocks.length ? stocks[idx.toInt()] : null;
}

bool _truthy(dynamic v) => v != null && v != false && v != 0 && v != '';

Map<String, dynamic> computeRecovery(Map<String, dynamic> inp) {
  final ff = formulationFactor(inp['productType'], inp['avgWt'], inp['labelClaim']);
  if (ff == null) return {'ok': false, 'error': stdErrors['formulation']};
  final sp = stdPrep(inp, 1000);
  final err = stdBlockErrors(sp, {...stdErrors, 'mw': 'Enter positive Standard MW-I and MW-II values.'});
  if (err != null) return err;
  final d1 = numOf(inp['sampleDil1']);
  final sm2 = numOf(inp['sampleMl2']);
  final sd2 = numOf(inp['sampleDil2']);
  final pairBad = (sm2 != null || sd2 != null) && (!pos(sm2) || !pos(sd2));
  if (!pos(d1) || pairBad) return {'ok': false, 'error': 'Check Sample Dilution-1 and optional Dilution-2 pair.'};
  final double overallDil = pos(sm2) && pos(sd2) ? (d1! * sd2!) / sm2! : d1!;
  final impPot = numOf(inp['impPotency']);
  if (!pos(impPot)) return {'ok': false, 'error': 'Enter a positive Impurity Potency (%).'};
  final imw = mwFactor(inp['impMwBase'], inp['impMwSalt']);
  if (!imw.ok) return {'ok': false, 'error': 'Enter positive Impurity MW-I and MW-II values.'};

  final stockList = listOf(inp['stocks']);
  final stocks = <Map<String, dynamic>>[];
  for (var i = 0; i < stockList.length; i++) {
    stocks.add(_stock(mapOf(stockList[i]), i, impPot!, imw.factor));
  }
  if (!stocks.any((s) => s['finalConc'] != null)) {
    return {'ok': false, 'error': 'Enter valid stock preparation and at least one spiked sample preparation.'};
  }

  final rfn = numOf(inp['rf']);
  final double rf = pos(rfn) ? rfn! : 1;
  double foundOf(double area, double wt) => impurityPct(area, sp.stdMean ?? 0, sp.stdConc!, (wt * 1000) / overallDil, rf, inp['factorType']) * ff;

  final unspiked = <Map<String, dynamic>>[];
  final uList = listOf(inp['unspiked']);
  for (var i = 0; i < uList.length; i++) {
    final u = mapOf(uList[i]);
    final w = numOf(u['sampleWt']);
    final a = numOf(u['area']);
    unspiked.add({
      'setNo': i + 1,
      'sampleWt': w,
      'area': a,
      'sampleConc': pos(w) ? (w! * 1000) / overallDil / ff : null,
      'impPct': pos(w) && a != null ? foundOf(a, w!) : null,
    });
  }
  final up = <double>[for (final u in unspiked) if (u['impPct'] != null) u['impPct'] as double];
  final unspikedMeanPct = up.isNotEmpty ? mean(up) : 0.0;

  // The LOQ level falls back to the usual 70 - 130 % / 10 % when its limits are not typed; the other levels only judge what is typed.
  double? orDefault(dynamic v, double? d) {
    final n = numOf(v);
    return pos(n) ? n : d;
  }

  ({double? nlt, double? nmt, double? rsd}) lim(bool loq) => (
        nlt: orDefault(loq ? inp['loqNlt'] : inp['recNlt'], loq ? 70 : null),
        nmt: orDefault(loq ? inp['loqNmt'] : inp['recNmt'], loq ? 130 : null),
        rsd: orDefault(loq ? inp['loqRsdNmt'] : inp['rsdNmt'], loq ? 10 : null),
      );
  final levels = listOf(inp['levels']).map((ll) {
    final lv = mapOf(ll);
    final prepList = listOf(lv['preps']);
    final preps = <Map<String, dynamic>>[];
    for (var i = 0; i < prepList.length; i++) {
      final p = mapOf(prepList[i]);
      final w = numOf(p['sampleWt']);
      final sn = jsTrunc(numOf(p['stockNo']) ?? 0);
      final ml = numOf(p['mlAdded']);
      final a = numOf(p['area']);
      final stock = _stockAt(stocks, sn);
      final double? added = pos(w) && pos(ml) && stock != null && stock['finalConc'] != null
          ? (((stock['finalConc'] as double) * ml!) / (w! * 1000)) * 100 * ff
          : null;
      final double? found = pos(w) && a != null ? foundOf(a, w!) - unspikedMeanPct : null;
      preps.add({
        'setNo': i + 1,
        'sampleWt': w,
        'stockNo': sn,
        'mlAdded': ml,
        'area': a,
        'sampleConc': pos(w) ? (w! * 1000) / overallDil / ff : null,
        'addedPct': added,
        'foundPct': found,
        'recoveryPct': added != null && found != null ? (found / added) * 100 : null,
      });
    }
    final rec = <double>[for (final p in preps) if (p['recoveryPct'] != null) p['recoveryPct'] as double];
    final double? meanRecovery = rec.isNotEmpty ? mean(rec) : null;
    final l = lim(_truthy(lv['isLoq']));
    final rsdRecovery = rsdPct(rec);
    final meanOk = meanRecovery != null && (!pos(l.nlt) || meanRecovery >= l.nlt!) && (!pos(l.nmt) || meanRecovery <= l.nmt!);
    final rsdOk = rsdRecovery == null || !pos(l.rsd) || rsdRecovery <= l.rsd!;
    final String? status = meanRecovery == null ? null : (meanOk && rsdOk ? complies : doesNotComply);
    return <String, dynamic>{
      'label': lv['label'],
      'isLoq': lv['isLoq'],
      'preps': preps,
      'meanRecovery': meanRecovery,
      'sdRecovery': rec.length > 1 ? sd(rec) : null,
      'rsdRecovery': rsdRecovery,
      'reportedMean': fix(meanRecovery, decimals(inp['dpLevel'], 1), null),
      'status': status,
    };
  }).toList();
  final all = <double>[
    for (final l in levels)
      if (!_truthy(l['isLoq']))
        for (final p in (l['preps'] as List))
          if ((p as Map)['recoveryPct'] != null) p['recoveryPct'] as double,
  ];
  final double? overallMean = all.isNotEmpty ? mean(all) : null;
  final overallRsd = rsdPct(all);
  return {
    'ok': true,
    'mwFactor': sp.mwFactor,
    'impMwFactor': imw.factor,
    'stdConc': sp.stdConc,
    'stdStageConcs': sp.stdStageConcs,
    'stdMean': sp.stdMean,
    'stdSd': sp.stdSd,
    'stdRsd': sp.stdRsd,
    'bktRsds': sp.bktRsds,
    'overallSampleDilFactor': overallDil,
    'stocks': stocks,
    'unspiked': unspiked,
    'unspikedMeanPct': up.isNotEmpty ? unspikedMeanPct : null,
    'levels': levels,
    'overallMeanExclLoq': overallMean,
    'overallSdExclLoq': all.length > 1 ? sd(all) : null,
    'overallRsdExclLoq': overallRsd,
    'reportedOverallMean': fix(overallMean, decimals(inp['dpOverallMean'], 1), null),
    'reportedOverallRsd': fix(overallRsd, decimals(inp['dpOverallRsd'], 2), null),
    'overallStatus': overall(levels.map((l) => l['status'] as String?).toList()),
  };
}

// -- linearity, RRF and LOD / LOQ ------------------------------------------------------

class _Reg {
  final int n;
  final double slope, intercept, r, r2;
  final double? rss, syx;
  _Reg(this.n, this.slope, this.intercept, this.r, this.r2, this.rss, this.syx);
}

/// Least-squares line y = a + b x with r, r2, the standard error of the estimate and the residual sum of squares.
_Reg _regress(List<double> x, List<double> y) {
  final n = x.length;
  final mx = mean(x);
  final my = mean(y);
  double sxx = 0, sxy = 0, syy = 0;
  for (var i = 0; i < n; i++) {
    sxx += (x[i] - mx) * (x[i] - mx);
    sxy += (x[i] - mx) * (y[i] - my);
    syy += (y[i] - my) * (y[i] - my);
  }
  final slope = sxy / sxx;
  final intercept = (_sum(y) - slope * _sum(x)) / n;
  final r = sxy / math.sqrt(sxx * syy);
  double rss = 0;
  for (var i = 0; i < n; i++) {
    final e = y[i] - (intercept + slope * x[i]);
    rss += e * e;
  }
  return _Reg(n, slope, intercept, r, r * r, n > 2 ? rss : null, n > 2 ? math.sqrt(rss / (n - 2)) : null);
}

Map<String, dynamic> computeLinearityRrf(Map<String, dynamic> inp) {
  final sw = numOf(inp['sampleWt']);
  final sd1 = numOf(inp['sampleDil1']);
  final sm = numOf(inp['sampleMl2']);
  final sdl = numOf(inp['sampleDil2']);
  if (pos(sw) && pos(sd1) && (sm != null || sdl != null) && (!pos(sm) || !pos(sdl))) {
    return {'ok': false, 'error': 'Complete both mL Taken and Dilution-2 for Test Concentration, or clear both.'};
  }
  final potency = numOf(inp['potency']);
  if (!pos(potency)) return {'ok': false, 'error': 'Enter a positive Impurity Potency (%).'};
  final mw = mwFactor(inp['mwBase'], inp['mwSalt']);
  if (!mw.ok) return {'ok': false, 'error': 'Enter positive MW-I and MW-II values.'};
  final a = numOf(inp['avgWt']);
  final c = numOf(inp['labelClaim']);
  final double ff = pos(a) && pos(c) ? a! / c! : 1;
  final double? sampleUg = pos(sw) && pos(sd1) ? ((sw! / sd1!) * 1000 * (pos(sm) && pos(sdl) ? sm! / sdl! : 1)) : null;
  final double? testConc = sampleUg == null ? null : sampleUg / ff;
  final spec = numOf(inp['specLimitPct']);
  final double? specLevelConc = testConc != null && pos(spec) ? (testConc * spec!) / 100 : null;

  final stockList = listOf(inp['stocks']);
  final stocks = <Map<String, dynamic>>[];
  for (var i = 0; i < stockList.length; i++) {
    stocks.add(_stock(mapOf(stockList[i]), i, potency!, mw.factor));
  }

  final lvList = listOf(inp['levels']);
  final rows = <Map<String, dynamic>>[];
  for (var i = 0; i < lvList.length; i++) {
    final lv = mapOf(lvList[i]);
    final sn = jsTrunc(numOf(lv['stockNo']) ?? 0);
    final ml = numOf(lv['mlTaken']);
    final dl = numOf(lv['dilutionMl']);
    final st = _stockAt(stocks, sn);
    final double? conc = st != null && st['finalConc'] != null && pos(ml) && pos(dl) ? ((st['finalConc'] as double) * ml!) / dl! : null;
    final areas = readings(lv['areas']);
    rows.add({
      'levelNo': i + 1,
      'stockNo': sn,
      'mlTaken': ml,
      'dilutionMl': dl,
      'conc': conc,
      'meanArea': conc != null && areas.isNotEmpty ? mean(areas) : null,
    });
  }
  final used = rows.where((r) => r['conc'] != null && r['meanArea'] != null).toList();
  if (!stocks.any((s) => s['finalConc'] != null) || used.length < 2) {
    return {'ok': false, 'error': 'Enter valid stock preparation and at least 2 linearity levels with areas.'};
  }

  final reg = _regress(used.map((r) => r['conc'] as double).toList(), used.map((r) => r['meanArea'] as double).toList());
  final levels = rows.map((r) {
    final double? predicted = r['conc'] == null || r['meanArea'] == null ? null : reg.intercept + reg.slope * (r['conc'] as double);
    final double? residual = predicted == null || r['meanArea'] == null ? null : (r['meanArea'] as double) - predicted;
    return <String, dynamic>{
      ...r,
      'pctOfSpecLevel': r['conc'] != null && specLevelConc != null ? ((r['conc'] as double) / specLevelConc) * 100 : null,
      'predictedArea': predicted,
      'residual': residual,
      'residualPct': residual != null && _truthyNum(predicted) ? (residual / predicted!) * 100 : null,
    };
  }).toList();
  final typed = numOf(inp['level100Index']);
  int? used100;
  Map<String, dynamic>? typedLevel;
  if (pos(typed)) {
    final ti = jsTrunc(typed!) - 1;
    if (ti >= 0 && ti < levels.length) typedLevel = levels[ti.toInt()];
  }
  if (pos(typed) && typedLevel != null && typedLevel['meanArea'] != null) {
    used100 = jsTrunc(typed!).toInt();
  } else {
    double best = double.infinity;
    for (final l in levels) {
      if (l['pctOfSpecLevel'] == null || l['meanArea'] == null) continue;
      final d = ((l['pctOfSpecLevel'] as double) - 100).abs();
      if (d < best) {
        best = d;
        used100 = l['levelNo'] as int;
      }
    }
  }
  final double? meanArea100 = used100 == null ? null : levels[used100 - 1]['meanArea'] as double?;
  final double? yInterceptPct = _truthyNum(meanArea100) ? (reg.intercept / meanArea100!) * 100 : null;
  final double? lodUg = reg.syx == null ? null : (3.3 * reg.syx!) / reg.slope;
  final double? loqUg = reg.syx == null ? null : (10 * reg.syx!) / reg.slope;
  final apiSlope = numOf(inp['apiSlope']);
  final double? rrf = pos(apiSlope) ? reg.slope / apiSlope! : null;
  final rNlt = numOf(inp['rNlt']);
  final r2Nlt = numOf(inp['r2Nlt']);
  final yNmt = numOf(inp['yInterceptNmt']);
  final String? rStatus = !pos(rNlt) ? null : (reg.r >= rNlt! ? complies : doesNotComply);
  final String? r2Status = !pos(r2Nlt) ? null : (reg.r2 >= r2Nlt! ? complies : doesNotComply);
  final String? yIntStatus = !pos(yNmt) || yInterceptPct == null ? null : (yInterceptPct.abs() <= yNmt! ? complies : doesNotComply);
  int d(dynamic v, int dflt) => decimals(v, dflt);
  return {
    'ok': true,
    'testConc': testConc,
    'specLevelConc': specLevelConc,
    'mwFactor': mw.factor,
    'stocks': stocks,
    'levels': levels,
    'nLevels': used.length,
    'slope': reg.slope,
    'intercept': reg.intercept,
    'r': reg.r,
    'r2': reg.r2,
    'syx': reg.syx,
    'rss': reg.rss,
    'level100Used': used100,
    'meanArea100': meanArea100,
    'yInterceptPct': yInterceptPct,
    'lodUgMl': lodUg,
    'loqUgMl': loqUg,
    'lodPct': lodUg != null && _truthyNum(testConc) ? (lodUg / testConc!) * 100 : null,
    'loqPct': loqUg != null && _truthyNum(testConc) ? (loqUg / testConc!) * 100 : null,
    'rrf': rrf,
    'cf': _truthyNum(rrf) ? 1 / rrf! : null,
    'rStatus': rStatus,
    'r2Status': r2Status,
    'yIntStatus': yIntStatus,
    'reportedSlope': jsToFixed(reg.slope, d(inp['dpSlope'], 2)),
    'reportedIntercept': jsToFixed(reg.intercept, d(inp['dpIntercept'], 2)),
    'reportedR': jsToFixed(reg.r, d(inp['dpR'], 4)),
    'reportedR2': jsToFixed(reg.r2, d(inp['dpR2'], 4)),
    'reportedYIntPct': fix(yInterceptPct, d(inp['dpYInt'], 2), null),
    'reportedRss': fix(reg.rss, d(inp['dpRss'], 0), null),
    'reportedLodUgMl': fix(lodUg, d(inp['dpLodLoq'], 3), null),
    'reportedLoqUgMl': fix(loqUg, d(inp['dpLodLoq'], 3), null),
    'reportedRrf': fix(rrf, d(inp['dpRrfCf'], 2), null),
    'reportedCf': fix(_truthyNum(rrf) ? 1 / rrf! : null, d(inp['dpRrfCf'], 2), null),
    'overallStatus': overall([rStatus, r2Status, yIntStatus]),
  };
}
