// Method precision and recovery calculators for assay and dissolution
// (LabQuants endpoints assay_method_precision, assay_mp_recovery, assay_recovery_solid,
// dissolution_recovery_solid, dissolution_recovery_liquid).
//
// Ported 1:1 from the TypeScript engine assayValidation.ts (ChemBrain repo).
// Source corpus: labquants_capture/corpus/{assay_method_precision, assay_mp_recovery,
// assay_recovery_solid, dissolution_recovery_solid, dissolution_recovery_liquid}.json
// (151 live API request/response pairs each).
// Verification: test/engines/assay_validation_test.dart - all cases match the live
// responses (same tolerance as the TS port: 1e-9 relative, exact strings / statuses).
//
// Each function takes the request map exactly as the screen holds it and returns the
// result map LabQuants answered with.
import 'dart:math' as math;

import 'assay_std.dart';

const String complies = 'Complies';
const String doesNotComply = 'Does Not Comply';

/// A limit only applies when it is a positive number.
double? limitOf(dynamic v) {
  final n = numOf(v);
  return pos(n) ? n : null;
}

/// Inside a window with either end optional; null when neither limit is given or there is no value.
String? windowStatus(double? v, dynamic nlt, dynamic nmt) {
  final lo = limitOf(nlt);
  final hi = limitOf(nmt);
  if (v == null || (lo == null && hi == null)) return null;
  if (lo != null && v < lo) return doesNotComply;
  if (hi != null && v > hi) return doesNotComply;
  return complies;
}

String? maxStatus(double? v, dynamic nmt) {
  final hi = limitOf(nmt);
  if (v == null || hi == null) return null;
  return v <= hi ? complies : doesNotComply;
}

String? overall(List<String?> parts) {
  if (parts.any((p) => p == doesNotComply)) return doesNotComply;
  if (parts.any((p) => p == complies)) return complies;
  return null;
}

double? _meanArea(dynamic a, dynamic b) {
  final v = <double>[];
  for (final x in [numOf(a), numOf(b)]) {
    if (pos(x)) v.add(x!);
  }
  return v.isNotEmpty ? mean(v) : null;
}

class Summary {
  final double? mean;
  final double? sd;
  final double? rsd;
  final double? ciLower;
  final double? ciUpper;
  Summary(this.mean, this.sd, this.rsd, this.ciLower, this.ciUpper);
}

Summary summarise(List<double?> values) {
  final v = <double>[for (final x in values) if (x != null) x];
  if (v.isEmpty) return Summary(null, null, null, null, null);
  final m = mean(v);
  final s = sd(v);
  final double? half = v.length > 1 ? (t95(v.length - 1) * s) / math.sqrt(v.length.toDouble()) : null;
  return Summary(
    m,
    v.length > 1 ? s : null,
    v.length > 1 ? rsdOf(v) : null,
    half == null ? null : m - half,
    half == null ? null : m + half,
  );
}

// -- method precision --------------------------------------------------------

Map<String, dynamic> methodPrecision(Map<String, dynamic> r) {
  final std = standardPrep(r);
  final factor = sampleFactor(r['sampleDil1'], [[r['sampleMl2'], r['sampleDil2']]]);
  final avgWt = numOf(r['avgWt']);
  final label = numOf(r['labelClaim']);
  final preps = listOf(r['preps']).map((pp) {
    final p = mapOf(pp);
    final area = _meanArea(p['area1'], p['area2']);
    final wt = numOf(p['wt']);
    double? mgPerUnit;
    double? assayPct;
    if (area != null && std.stdConc != null && std.stdMean != null && factor != null && pos(wt) && pos(avgWt)) {
      final mg = (area / std.stdMean!) * std.stdConc! * factor;
      mgPerUnit = (mg / wt!) * avgWt!;
      if (pos(label)) assayPct = (mgPerUnit / label!) * 100;
    }
    return <String, dynamic>{
      'meanArea': area,
      'mgPerUnit': mgPerUnit,
      'assayPct': assayPct,
      'status': windowStatus(assayPct, r['assayNlt'], r['assayNmt']),
    };
  }).toList();
  final s = summarise(preps.map((p) => p['assayPct'] as double?).toList());
  final rsdStatus = maxStatus(s.rsd, r['rsdNmt']);
  return {
    'ok': true,
    ...std.toJson(),
    'sampleDilFactor': factor,
    'preps': preps,
    'meanAssay': s.mean,
    'sdAssay': s.sd,
    'rsdAssay': s.rsd,
    'ciLower': s.ciLower,
    'ciUpper': s.ciUpper,
    'rsdStatus': rsdStatus,
    'overallStatus': overall([...preps.map((p) => p['status'] as String?), rsdStatus]),
    'reportedMean': fixed(s.mean, numOf(r['dpMean'])),
    'reportedRsd': fixed(s.rsd, numOf(r['dpRsd']), 2),
  };
}

// -- recovery (shared) -------------------------------------------------------

class _Spike {
  final double? potency;
  final double? mw;
  _Spike(this.potency, this.mw);
}

_Spike _spikeFactor(Map<String, dynamic> r) => _Spike(numOf(r['spikePotency']), mwFactorOf(r['spikeMwBase'], r['spikeMwSalt']));

/// mg of drug found from the mean area of one spiked preparation, against the working standard.
double? _foundMg(double? area, StdPrepResult std, double? factor) {
  if (area == null || std.stdConc == null || std.stdMean == null || factor == null) return null;
  return (area / std.stdMean!) * std.stdConc! * factor;
}

double? _drugAt100(Map<String, dynamic> r) {
  final avg = numOf(r['avgWt']);
  final label = numOf(r['labelClaim']);
  final theo = numOf(r['theoSampleWt']);
  return pos(avg) && pos(label) && pos(theo) ? (label! / avg!) * theo! : null;
}

Map<String, dynamic> _recoveryRow(dynamic added, double? area, StdPrepResult std, double? factor, _Spike spike, double? at100) {
  final a = numOf(added);
  final double? addedCorrected = pos(a) && pos(spike.potency) && spike.mw != null ? (a! * spike.potency! * spike.mw!) / 100 : null;
  final double? levelPct = addedCorrected != null && at100 != null ? (addedCorrected / at100) * 100 : null;
  final mgFound = _foundMg(area, std, factor);
  final double? recoveryPct = mgFound != null && addedCorrected != null ? (mgFound / addedCorrected) * 100 : null;
  return {'addedCorrected': addedCorrected, 'levelPct': levelPct, 'meanArea': area, 'mgFound': mgFound, 'recoveryPct': recoveryPct};
}

Map<String, dynamic> assayMpRecovery(Map<String, dynamic> r) {
  final std = standardPrep(r);
  final factor = sampleFactor(r['sampleDil1'], [[r['sampleMl2'], r['sampleDil2']]]);
  final spike = _spikeFactor(r);
  final at100 = _drugAt100(r);
  final preps = listOf(r['preps']).map((pp) {
    final p = mapOf(pp);
    final row = _recoveryRow(p['apiAdded'], _meanArea(p['area1'], p['area2']), std, factor, spike, at100);
    return <String, dynamic>{...row, 'status': windowStatus(row['recoveryPct'] as double?, r['recNlt'], r['recNmt'])};
  }).toList();
  final s = summarise(preps.map((p) => p['recoveryPct'] as double?).toList());
  final rsdStatus = maxStatus(s.rsd, r['rsdNmt']);
  return {
    'ok': true,
    ...std.toJson(),
    'sampleDilFactor': factor,
    'drugAt100': at100,
    'spikeMwFactor': spike.mw,
    'preps': preps,
    'overallMean': s.mean,
    'overallSd': s.sd,
    'overallRsd': s.rsd,
    'ciLower': s.ciLower,
    'ciUpper': s.ciUpper,
    'rsdStatus': rsdStatus,
    'overallStatus': overall([...preps.map((p) => p['status'] as String?), rsdStatus]),
    'reportedMean': fixed(s.mean, numOf(r['dpMean'])),
    'reportedRsd': fixed(s.rsd, numOf(r['dpRsd']), 2),
  };
}

// -- recovery at levels (solid spike) ----------------------------------------

Map<String, dynamic> assayRecoverySolid(Map<String, dynamic> r) {
  final std = standardPrep(r);
  final factor = sampleFactor(r['sampleDil1'], [[r['sampleMl2'], r['sampleDil2']]]);
  final spike = _spikeFactor(r);
  final at100 = _drugAt100(r);
  final levels = listOf(r['levels']).map((l) {
    final lv = mapOf(l);
    final sets = listOf(lv['sets']).map((pp) {
      final p = mapOf(pp);
      return _recoveryRow(p['apiAdded'], _meanArea(p['area1'], p['area2']), std, factor, spike, at100);
    }).toList();
    final s = summarise(sets.map((x) => x['recoveryPct'] as double?).toList());
    return <String, dynamic>{
      'label': lv['label'],
      'sets': sets,
      'meanRecovery': s.mean,
      'rsd': s.rsd,
      'status': overall([windowStatus(s.mean, r['recNlt'], r['recNmt']), maxStatus(s.rsd, r['rsdNmt'])]),
      'reportedMean': fixed(s.mean, numOf(r['dpMean'])),
    };
  }).toList();
  final all = <double?>[
    for (final l in levels) for (final x in (l['sets'] as List)) (x as Map)['recoveryPct'] as double?,
  ];
  final s = summarise(all);
  final overallRsdStatus = maxStatus(s.rsd, r['rsdNmt']);
  return {
    'ok': true,
    ...std.toJson(),
    'sampleDilFactor': factor,
    'drugAt100': at100,
    'spikeMwFactor': spike.mw,
    'levels': levels,
    'overallMean': s.mean,
    'overallSd': s.sd,
    'overallRsd': s.rsd,
    'ciLower': s.ciLower,
    'ciUpper': s.ciUpper,
    'overallRsdStatus': overallRsdStatus,
    'overallStatus': overall([...levels.map((l) => l['status'] as String?), overallRsdStatus]),
    'reportedMean': fixed(s.mean, numOf(r['dpMean'])),
    'reportedRsd': fixed(s.rsd, numOf(r['dpRsd']), 2),
  };
}

// -- recovery in dissolution (solid and liquid spike) -------------------------

/// Dissolution sample factor: the media volume, times the dilution of the withdrawn aliquot when one is given.
double? _dissolutionFactor(Map<String, dynamic> r) => sampleFactor(r['mediaVol'], [[r['sampleMl2'], r['sampleDil2']]]);

Map<String, dynamic> _dissolutionRow(double? added, double? area, StdPrepResult std, double? factor, double? label) {
  final double? levelPct = added != null && pos(label) ? (added / label!) * 100 : null;
  final mgFound = _foundMg(area, std, factor);
  final double? recoveryPct = mgFound != null && added != null ? (mgFound / added) * 100 : null;
  return {'addedCorrected': added, 'levelPct': levelPct, 'meanArea': area, 'mgFound': mgFound, 'recoveryPct': recoveryPct};
}

/// The stock number as a whole number (a fraction is cut off).
double? _stockIndex(dynamic v) {
  final n = numOf(v);
  return n == null ? null : jsTrunc(n);
}

List<Map<String, dynamic>> _dissolutionLevels(
  Map<String, dynamic> r,
  List<dynamic> levels,
  Map<String, dynamic> Function(Map<String, dynamic> s, Map<String, dynamic> lv) rowOf,
) {
  return levels.map((l) {
    final lv = mapOf(l);
    final sets = listOf(lv['sets']).map((s) => rowOf(mapOf(s), lv)).toList();
    final sm = summarise(sets.map((x) => x['recoveryPct'] as double?).toList());
    final out = <String, dynamic>{'label': lv['label']};
    if (lv.containsKey('stockNo')) out['stockNo'] = _stockIndex(lv['stockNo']);
    out['sets'] = sets;
    out['meanRecovery'] = sm.mean;
    out['rsd'] = sm.rsd;
    out['status'] = overall([windowStatus(sm.mean, r['recNlt'], r['recNmt']), maxStatus(sm.rsd, r['rsdNmt'])]);
    out['reportedMean'] = fixed(sm.mean, numOf(r['dpMean']));
    return out;
  }).toList();
}

Map<String, dynamic> _dissolutionTail(Map<String, dynamic> r, List<Map<String, dynamic>> levels) {
  final s = summarise([
    for (final l in levels) for (final x in (l['sets'] as List)) (x as Map)['recoveryPct'] as double?,
  ]);
  final overallRsdStatus = maxStatus(s.rsd, r['rsdNmt']);
  return {
    'overallMean': s.mean,
    'overallSd': s.sd,
    'overallRsd': s.rsd,
    'overallRsdStatus': overallRsdStatus,
    'overallStatus': overall([...levels.map((l) => l['status'] as String?), overallRsdStatus]),
    'reportedMean': fixed(s.mean, numOf(r['dpMean'])),
    'reportedRsd': fixed(s.rsd, numOf(r['dpRsd']), 2),
  };
}

double? _concAt100(Map<String, dynamic> r) {
  final label = numOf(r['labelClaim']);
  final factor = _dissolutionFactor(r);
  return pos(label) && pos(factor) ? label! / factor! : null;
}

Map<String, dynamic> dissolutionRecoverySolid(Map<String, dynamic> r) {
  final std = standardPrep(r);
  final factor = _dissolutionFactor(r);
  final spike = _spikeFactor(r);
  final label = numOf(r['labelClaim']);
  final levels = _dissolutionLevels(r, listOf(r['levels']), (p, lv) {
    final a = numOf(p['apiAdded']);
    final double? added = pos(a) && pos(spike.potency) && spike.mw != null ? (a! * spike.potency! * spike.mw!) / 100 : null;
    return _dissolutionRow(added, _meanArea(p['area1'], p['area2']), std, factor, label);
  });
  return {
    'ok': true,
    ...std.toJson(),
    'concAt100': _concAt100(r),
    'sampleDilFactor': factor,
    'spikeMwFactor': spike.mw,
    'levels': levels,
    ..._dissolutionTail(r, levels),
  };
}

Map<String, dynamic> dissolutionRecoveryLiquid(Map<String, dynamic> r) {
  final std = standardPrep(r);
  final factor = _dissolutionFactor(r);
  final spike = _spikeFactor(r);
  final label = numOf(r['labelClaim']);
  final stockList = listOf(r['stocks']);
  final stocks = <Map<String, dynamic>>[];
  for (var i = 0; i < stockList.length; i++) {
    final s = mapOf(stockList[i]);
    final wt = numOf(s['wt']);
    final d1 = numOf(s['dil1']);
    double? conc;
    if (pos(wt) && pos(d1)) {
      conc = wt! / d1!;
      final k = stage(s['ml2'], s['dil2']);
      if (k == 'bad') {
        conc = null;
      } else if (k == 'ok') {
        conc = (conc * numOf(s['ml2'])!) / numOf(s['dil2'])!;
      }
    }
    final double? corrected = conc != null && pos(spike.potency) && spike.mw != null ? (conc * spike.potency! * spike.mw!) / 100 : null;
    stocks.add({'stockNo': i + 1, 'concAsIs': conc, 'concCorrected': corrected});
  }
  final levels = _dissolutionLevels(r, listOf(r['levels']), (p, lv) {
    final si = (_stockIndex(lv['stockNo']) ?? 0) - 1;
    Map<String, dynamic>? st;
    if (si >= 0 && si < stocks.length && si == si.truncateToDouble()) st = stocks[si.toInt()];
    final ml = numOf(p['mlSpiked']);
    final double? added = st != null && st['concCorrected'] != null && pos(ml) ? ml! * (st['concCorrected'] as double) : null;
    return _dissolutionRow(added, _meanArea(p['area1'], p['area2']), std, factor, label);
  });
  return {
    'ok': true,
    ...std.toJson(),
    'concAt100': _concAt100(r),
    'sampleDilFactor': factor,
    'spikeMwFactor': spike.mw,
    'stocks': stocks,
    'levels': levels,
    ..._dissolutionTail(r, levels),
  };
}
