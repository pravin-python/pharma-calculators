// Related Substances (LabQuants endpoint related_substances): known and unknown impurities (% of the
// test concentration) from peak areas against one working standard, with RRF correction and the
// BDL / BQL flags from the LOD / LOQ limits.
//
// Reverse engineered from labquants_capture/corpus/related_substances.json (live records captured 2026-12-22).
// Verification: test/engines/related_substances_test.dart.
//
// Pure Dart, no Flutter imports. The request is the map the web client posts:
//   {std: {wt, dil1, ml1, dil2, ml2, dil3, ml3, dil4, potency, mw1, mw2}, injections, stdReadings: [..],
//    factorType: 'RRF' | other, known: [{factor, lod, loq}], unknown: {factor, lod, loq}, nKnown, nUnknown,
//    sampleDil1, sampleMl, sampleDil2, samples: [{sampleWt, avgWt, labelClaim, knownAreas: [..], unknownAreas: [..]}]}
import 'dart:math' as math;

import 'assay_std.dart' show jsToFixed;

final RegExp _numberText = RegExp(r'^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$');

/// A typed value as a number: numbers as they are, text that is a plain decimal number (blanks around it
/// allowed), anything else (blank, booleans, lists, hex text) 0.
double rsNum(dynamic v) => _parse(v) ?? 0;

double? _parse(dynamic v) {
  if (v is num) return v.isNaN ? null : v.toDouble();
  if (v is String) {
    final t = v.trim();
    if (_numberText.hasMatch(t)) return double.parse(t);
    if (t == 'Infinity' || t == '+Infinity') return double.infinity;
    if (t == '-Infinity') return double.negativeInfinity;
  }
  return null;
}

/// A count typed as number or text; blank, negative or not a number is 0, a fraction is cut off.
int _count(dynamic v) {
  if (v is bool) return v ? 1 : 0;
  if (v is! num && v is! String) return 0;
  final x = rsNum(v);
  if (x.isNaN || x < 0) return 0;
  if (x > 100000) return 100000;
  return x.truncate();
}

/// A limit typed as number or text; blank or not a number takes [fallback], a typed 0 stays 0.
double _limit(dynamic entry, String key, double fallback) {
  if (entry is! Map) return fallback;
  return _parse(entry[key]) ?? fallback;
}

List<dynamic> _list(dynamic v) => v is List ? v : const [];

Map<String, dynamic> computeRelatedSubstances(Map<String, dynamic> req) {
  final std = req['std'] is Map ? (req['std'] as Map) : const <dynamic, dynamic>{};
  double g(String k) => rsNum(std[k]);
  final wt = g('wt'), dil1 = g('dil1'), ml1 = g('ml1'), dil2 = g('dil2'), ml2 = g('ml2'), dil3 = g('dil3'), ml3 = g('ml3'), dil4 = g('dil4');
  final potency = g('potency'), mw1 = g('mw1'), mw2 = g('mw2');

  var stdConc = 0.0;
  if (wt > 0 && dil1 > 0) {
    stdConc = wt * potency / 100;
    if (mw1 > 0 && mw2 > 0) stdConc *= mw1 / mw2;
    stdConc = stdConc / dil1 * 1000;
    if (ml1 > 0 && dil2 > 0) {
      stdConc = stdConc * ml1 / dil2;
      if (ml2 > 0 && dil3 > 0) {
        stdConc = stdConc * ml2 / dil3;
        if (ml3 > 0 && dil4 > 0) stdConc = stdConc * ml3 / dil4;
      }
    }
  }

  final typed = _list(req['stdReadings']);
  final inj = req['injections'];
  final injParsed = inj is bool ? (inj ? 1.0 : 0.0) : _parse(inj);
  if (injParsed != null && injParsed < 0) throw ArgumentError('The calculation could not be done for these inputs.');
  final n = injParsed == null ? typed.length : (injParsed.isFinite ? math.min(injParsed.truncate(), 100000) : 100000);
  final readings = <double>[for (var i = 0; i < n; i++) i < typed.length ? rsNum(typed[i]) : 0.0];
  final positive = [for (final x in readings) if (x > 0) x];
  var avg = 0.0, sd = 0.0, rsd = 0.0;
  if (positive.isNotEmpty) {
    avg = positive.fold<double>(0, (a, b) => a + b) / positive.length;
    if (positive.length > 1) {
      final ss = positive.fold<double>(0, (a, b) => a + (b - avg) * (b - avg));
      sd = math.sqrt(ss / (positive.length - 1));
    }
    rsd = avg > 0 ? sd / avg * 100 : 0;
  }

  final rrf = req['factorType'] == null || req['factorType'] == 'RRF';
  final known = _list(req['known']);
  final unknown = req['unknown'];
  final nKnown = _count(req['nKnown']), nUnknown = _count(req['nUnknown']);
  final sampleDil1 = rsNum(req['sampleDil1']), sampleMl = rsNum(req['sampleMl']), sampleDil2 = rsNum(req['sampleDil2']);

  final samples = <Map<String, dynamic>>[];
  for (final raw in _list(req['samples'])) {
    final s = raw is Map ? raw : const <dynamic, dynamic>{};
    final sampleWt = rsNum(s['sampleWt']), avgWt = rsNum(s['avgWt']), labelClaim = rsNum(s['labelClaim']);
    var conc = sampleWt * 1000;
    if (sampleDil1 > 0) {
      conc = sampleWt / sampleDil1 * 1000;
      if (sampleMl > 0 && sampleDil2 > 0) conc = conc * sampleMl / sampleDil2;
    }
    final knownAreas = _list(s['knownAreas']), unknownAreas = _list(s['unknownAreas']);

    var total = 0.0;
    (String, double) cell(dynamic area, dynamic entry) {
      final a = rsNum(area);
      if (!(a > 0 && avg > 0 && stdConc > 0 && sampleWt > 0 && avgWt > 0 && labelClaim > 0)) return ('', 0.0);
      var v = a / avg * stdConc / conc * 100 * (avgWt / labelClaim);
      if (rrf) {
        final f = entry is Map ? (_parse(entry['factor']) ?? 1.0) : 1.0;
        v = f > 0 ? v / f : 0.0;
      }
      final lod = _limit(entry, 'lod', 0.01), loq = _limit(entry, 'loq', 0.03);
      final text = jsToFixed(v, 3);
      final shown = double.parse(text);
      if (lod > 0 && v < lod) return ('BDL ($text)', shown);
      if (loq > 0 && v < loq) return ('BQL ($text)', shown);
      return (text, shown);
    }

    final knownOut = <String>[], unknownOut = <String>[];
    for (var i = 0; i < nKnown; i++) {
      final (t, v) = cell(i < knownAreas.length ? knownAreas[i] : null, i < known.length ? known[i] : null);
      knownOut.add(t);
      total += v;
    }
    var single = 0.0;
    for (var i = 0; i < nUnknown; i++) {
      final (t, v) = cell(i < unknownAreas.length ? unknownAreas[i] : null, unknown);
      unknownOut.add(t);
      total += v;
      if (v > single) single = v;
    }
    samples.add({'known': knownOut, 'unknown': unknownOut, 'total': total, 'single': single});
  }
  return {'stdConc': stdConc, 'readings': readings, 'avg': avg, 'sd': sd, 'rsd': rsd, 'samples': samples};
}
