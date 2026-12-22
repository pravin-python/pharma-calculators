// Filter compatibility (LabQuants endpoints filter_compat_assay, filter_compat_dissolution,
// filter_compat_rs). A filter is compared with the centrifuged reference and passes when the
// difference is within the limit; the calculators never refuse an input, they leave what cannot
// be worked out as null.
//
// Ported 1:1 from the TypeScript engine filterCompat.ts (ChemBrain repo).
// Source corpus: labquants_capture/corpus/filter_compat_{assay,dissolution,rs}.json
// (151 live records each).
// Verification: test/engines/filter_compat_test.dart - 151/151 for all three, same as the TS port.
import 'dart:math' as math;

import 'rs_shared.dart';

/// JS-style string of a value (integral doubles print without ".0").
String _js(dynamic v) {
  if (v == null) return 'undefined';
  if (v is double && v.isFinite && v == v.truncateToDouble() && v.abs() < 1e21) return v.toInt().toString();
  return v.toString();
}

/// Sample concentration: weight over the first volume, then an optional dilution. Null when a step is incomplete.
double? sampleConcentration(dynamic wt, dynamic dil1, dynamic ml2, dynamic dil2, [double scale = 1]) {
  final w = numOf(wt);
  final d1 = numOf(dil1);
  if (!pos(w) || !pos(d1)) return null;
  final ch = chainConcs((w! / d1!) * scale, [
    [ml2, dil2],
  ]);
  if (!ch.ok) return null;
  return ch.concs[0] ?? (w / d1) * scale;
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

// -- assay -------------------------------------------------------------------

Map<String, dynamic> computeFilterAssay(Map<String, dynamic> inp) {
  final sp = stdPrep(inp, 1, true);
  final sampleConc = sampleConcentration(inp['sampleWt'], inp['sampleDil1'], inp['sampleMl2'], inp['sampleDil2']);
  final avgWt = numOf(inp['avgWt']);
  final claim = numOf(inp['labelClaim']);
  final limit = numOf(inp['diffLimit']);
  final dp = decimals(inp['dpDiff'], 2);
  final cent = readings([inp['centArea1'], inp['centArea2']], true);
  final double? centMeanArea = cent.isNotEmpty ? mean(cent) : null;
  double? assay(double? area) => area == null || sp.stdMean == null || sp.stdConc == null || sampleConc == null
      ? null
      : (((area / sp.stdMean!) * sp.stdConc!) / sampleConc) * (pos(avgWt) && pos(claim) ? avgWt! / claim! : 1) * 100;
  final centAssayPct = assay(centMeanArea);
  final filters = listOf(inp['filters']).map((ff) {
    final f = mapOf(ff);
    final discards = listOf(f['discards']).map((dd) {
      final d = mapOf(dd);
      final a = readings([d['area1'], d['area2']], true);
      final double? meanArea = a.isNotEmpty ? mean(a) : null;
      final assayPct = assay(meanArea);
      final double? diffPct = meanArea != null && centMeanArea != null && centMeanArea != 0 ? (meanArea / centMeanArea - 1) * 100 : null;
      final String? status = diffPct == null || !pos(limit) ? null : (diffPct.abs() <= limit! ? complies : doesNotComply);
      return <String, dynamic>{
        'discardMl': d['discardMl'],
        'meanArea': meanArea,
        'assayPct': assayPct,
        'diffPct': diffPct,
        'reportedDiff': diffPct == null ? null : jsToFixed(diffPct, dp),
        'status': status,
      };
    }).toList();
    Map<String, dynamic>? suit;
    for (final d in discards) {
      if (d['status'] == complies) {
        suit = d;
        break;
      }
    }
    return <String, dynamic>{
      'name': f['name'],
      'discards': discards,
      'suitableDiscard': suit != null ? ((suit['discardMl'] ?? '').toString().trim() == '' ? '0' : suit['discardMl']) : null,
    };
  }).toList();
  final suitable = <String>[
    for (final f in filters)
      if (f['suitableDiscard'] != null) '${_js(f['name'])} (${_js(f['suitableDiscard'])} mL)',
  ];
  final judged = filters.any((f) => (f['discards'] as List).any((d) => (d as Map)['status'] != null));
  final String? overallStatus = !judged ? null : (suitable.isNotEmpty ? complies : doesNotComply);
  final String? conclusion = overallStatus == null
      ? null
      : (suitable.isNotEmpty ? 'Complies - suitable: ${suitable.join('; ')}' : 'Does Not Comply - no filter within the limit (centrifuge)');
  return {
    'ok': true,
    ..._stdFields(sp),
    'sampleConc': sampleConc,
    'centMeanArea': centMeanArea,
    'centAssayPct': centAssayPct,
    'filters': filters,
    'suitable': suitable,
    'overallStatus': overallStatus,
    'conclusion': conclusion,
  };
}

// -- dissolution -------------------------------------------------------------------

List<String> _suitableList(List<({dynamic name, dynamic discard, bool ok})> filters) =>
    [for (final f in filters) if (f.ok) '${_js(f.name)}${!pos(numOf(f.discard)) ? '' : ' - discard ${_js(f.discard)} mL'}'];

Map<String, dynamic> _conclude(List<String> suitable, bool judged) {
  final String? overallStatus = !judged ? null : (suitable.isNotEmpty ? complies : doesNotComply);
  final String? conclusion = overallStatus == null
      ? null
      : (suitable.isNotEmpty ? 'Complies - suitable: ${suitable.join('; ')}' : 'Does Not Comply - no filter within the limit (centrifuge)');
  return {'overallStatus': overallStatus, 'conclusion': conclusion};
}

Map<String, dynamic> computeFilterDissolution(Map<String, dynamic> inp) {
  final sp = stdPrep(inp, 1, true);
  final claim = numOf(inp['labelClaim']);
  final media = numOf(inp['mediaVol']);
  final ml2 = numOf(inp['sampleMl2']);
  final dil2 = numOf(inp['sampleDil2']);
  final double? dilFactor = ml2 == null && dil2 == null ? 1 : (pos(ml2) && pos(dil2) ? dil2! / ml2! : null);
  final meanLimit = numOf(inp['meanDiffLimit']);
  final indLimit = numOf(inp['indDiffLimit']);
  final dp = decimals(inp['dpDiff'], 2);
  final relative = inp['diffMode'] != 'absolute';
  double? dissolved(double? area) => area == null || sp.stdMean == null || sp.stdConc == null || dilFactor == null || !pos(media) || !pos(claim)
      ? null
      : (((((area / sp.stdMean!) * sp.stdConc!) * dilFactor) * media!) / claim!) * 100;
  double? diff(double? f, double? c) => f == null || c == null ? null : (relative ? (c == 0 ? null : ((f - c) / c) * 100) : f - c);
  double? area1(dynamic v) {
    final r = readings([v], true);
    return r.isNotEmpty ? r[0] : null;
  }

  final filterList = listOf(inp['filters']).map(mapOf).toList();
  final samples = listOf(inp['samples']).map((ss) {
    final s = mapOf(ss);
    final centDissolved = dissolved(area1(s['centArea']));
    final filterDissolved = <double?>[for (var j = 0; j < filterList.length; j++) dissolved(area1(at(s['filterAreas'], j)))];
    return <String, dynamic>{
      'centDissolved': centDissolved,
      'filterDissolved': filterDissolved,
      'filterDiff': filterDissolved.map((f) => diff(f, centDissolved)).toList(),
    };
  }).toList();
  final centVals = <double>[for (final s in samples) if (s['centDissolved'] != null) s['centDissolved'] as double];
  final double? centMeanDissolved = centVals.isNotEmpty ? mean(centVals) : null;
  final centRsd = rsdPct(centVals);
  final filters = <Map<String, dynamic>>[];
  for (var j = 0; j < filterList.length; j++) {
    final f = filterList[j];
    final vals = <double>[for (final s in samples) if ((s['filterDissolved'] as List<double?>)[j] != null) (s['filterDissolved'] as List<double?>)[j]!];
    final double? meanDissolved = vals.isNotEmpty ? mean(vals) : null;
    final diffOfMeans = diff(meanDissolved, centMeanDissolved);
    final inds = <double>[for (final s in samples) if ((s['filterDiff'] as List<double?>)[j] != null) (s['filterDiff'] as List<double?>)[j]!];
    final double? maxAbsIndDiff = inds.isNotEmpty ? inds.map((x) => x.abs()).reduce(math.max) : null;
    final String? status = diffOfMeans == null || !pos(meanLimit)
        ? null
        : (diffOfMeans.abs() <= meanLimit! && (!pos(indLimit) || (maxAbsIndDiff != null && maxAbsIndDiff <= indLimit!)) ? complies : doesNotComply);
    filters.add({
      'name': f['name'],
      'discardMl': f['discardMl'],
      'meanDissolved': meanDissolved,
      'rsd': rsdPct(vals),
      'diffOfMeans': diffOfMeans,
      'reportedDiff': diffOfMeans == null ? null : jsToFixed(diffOfMeans, dp),
      'maxAbsIndDiff': maxAbsIndDiff,
      'status': status,
    });
  }
  final suitable = _suitableList([for (final f in filters) (name: f['name'], discard: f['discardMl'], ok: f['status'] == complies)]);
  return {
    'ok': true,
    ..._stdFields(sp),
    'dilFactor': dilFactor,
    'samples': samples,
    'centMeanDissolved': centMeanDissolved,
    'centRsd': centRsd,
    'filters': filters,
    'suitable': suitable,
    ..._conclude(suitable, filters.any((f) => f['status'] != null)),
  };
}

// -- related substances ----------------------------------------------------------------

Map<String, dynamic> computeFilterRs(Map<String, dynamic> inp) {
  final sp = stdPrep(inp, 1000, true);
  final sampleConc = sampleConcentration(inp['sampleWt'], inp['sampleDil1'], inp['sampleMl2'], inp['sampleDil2'], 1000);
  final impLimit = numOf(inp['impDiffLimit']);
  final totLimit = numOf(inp['totalDiffLimit']);
  final dp = decimals(inp['dpDiff'], 3);
  final filterList = listOf(inp['filters']).map(mapOf).toList();
  final rows = listOf(inp['impurities']).map((ii) {
    final imp = mapOf(ii);
    final rf = numOf(imp['rf']);
    final factor = pos(rf) ? rf! : 1.0;
    final loq = numOf(imp['loqPct']);
    ({String tag, double? pct}) cell(dynamic area) =>
        impurityCell(area, stdMean: sp.stdMean, stdConc: sp.stdConc, sampleConc: sampleConc, factor: factor, type: inp['factorType'], loq: loq);
    final cent = cell(imp['centArea']);
    final filters = <Map<String, dynamic>>[];
    for (var j = 0; j < filterList.length; j++) {
      final f = cell(at(imp['filterAreas'], j));
      var diffTag = '';
      double? absDiff;
      if (f.tag != '' && cent.tag != '') {
        if (f.tag == 'VAL' && cent.tag == 'VAL') {
          diffTag = 'VAL';
          absDiff = (f.pct! - cent.pct!).abs();
        } else if (f.tag == 'VAL') {
          diffTag = 'New peak';
        } else if (cent.tag == 'VAL') {
          diffTag = 'VAL';
          absDiff = cent.pct;
        } else {
          diffTag = '-';
        }
      }
      filters.add({'tag': f.tag, 'pct': f.pct, 'diffTag': diffTag, 'absDiff': absDiff});
    }
    return <String, dynamic>{'name': imp['name'], 'rrt': imp['rrt'], 'centTag': cent.tag, 'centPct': cent.pct, 'filters': filters};
  }).toList();
  final comparable = sp.stdConc != null && sp.stdMean != null && sampleConc != null;
  double sum(Iterable<double?> v) => v.fold<double>(0, (a, b) => a + (b ?? 0));
  final double? centTotal = comparable ? sum(rows.map((r) => r['centPct'] as double?)) : null;
  final filters = <Map<String, dynamic>>[];
  for (var j = 0; j < filterList.length; j++) {
    final f = filterList[j];
    if (!comparable) {
      filters.add({
        'name': f['name'],
        'discardMl': f['discardMl'],
        'totalImp': null,
        'totalDiff': null,
        'maxImpDiff': null,
        'reportedMaxDiff': null,
        'newPeaks': 0,
        'status': null,
      });
      continue;
    }
    List<Map<String, dynamic>> fr(Map<String, dynamic> r) => (r['filters'] as List).cast<Map<String, dynamic>>();
    final totalImp = sum(rows.map((r) => fr(r)[j]['pct'] as double?));
    final totalDiff = (totalImp - centTotal!).abs();
    final diffs = <double>[for (final r in rows) if (fr(r)[j]['absDiff'] != null) fr(r)[j]['absDiff'] as double];
    final double maxImpDiff = diffs.isNotEmpty ? diffs.reduce(math.max) : 0;
    final newPeaks = rows.where((r) => fr(r)[j]['diffTag'] == 'New peak').length;
    final String? status = !pos(impLimit)
        ? null
        : (maxImpDiff <= impLimit! && (!pos(totLimit) || totalDiff <= totLimit!) && newPeaks == 0 ? complies : doesNotComply);
    filters.add({
      'name': f['name'],
      'discardMl': f['discardMl'],
      'totalImp': totalImp,
      'totalDiff': totalDiff,
      'maxImpDiff': maxImpDiff,
      'reportedMaxDiff': jsToFixed(maxImpDiff, dp),
      'newPeaks': newPeaks,
      'status': status,
    });
  }
  final suitable = _suitableList([for (final f in filters) (name: f['name'], discard: f['discardMl'], ok: f['status'] == complies)]);
  return {
    'ok': true,
    ..._stdFields(sp),
    'sampleConc': sampleConc,
    'centTotal': centTotal,
    'rows': rows,
    'filters': filters,
    'suitable': suitable,
    ..._conclude(suitable, filters.any((f) => f['status'] != null)),
  };
}
