// f1 / f2 dissolution profile comparison (LabQuants endpoint f1f2): point filtering by guideline
// (FDA, EMA or manual selection), compliance messages, difference factor f1 and similarity factor f2.
//
// Reverse engineered from labquants_capture/corpus/f1f2.json (1195 live records captured 2026-12-22).
// Verification: test/engines/f1f2_test.dart.
//
// Pure Dart, no Flutter imports. The request is the map the web client posts:
//   {auto, mode: 'fda' | 'ema' | 'manual', unit: 'min' | 'hours',
//    points: [{time, ref, test, refRsd, testRsd, included}]}
// ref / test are the mean % dissolved of the two profiles at that time, refRsd / testRsd their %RSD.
import 'dart:math' as math;

final RegExp _numberText = RegExp(r'^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$');

/// A request value as a number the way the server reads it: numbers as they are, booleans 1 / 0,
/// text that is a plain decimal number (surrounding blanks allowed), everything else 0.
double f1f2Num(dynamic v) {
  if (v is bool) return v ? 1 : 0;
  if (v is num) return v.isNaN ? 0 : v.toDouble();
  if (v is String) {
    final t = v.trim();
    if (_numberText.hasMatch(t)) return double.parse(t);
    if (t == 'Infinity' || t == '+Infinity') return double.infinity;
    if (t == '-Infinity') return double.negativeInfinity;
  }
  return 0;
}

class _Pt {
  _Pt(this.time, this.ref, this.test, this.refRsd, this.testRsd, this.selected);
  final double time, ref, test, refRsd, testRsd;
  final bool selected;
  bool included = true;
  String? reason;
}

String _timeLabel(double t, bool hours) {
  final s = t == t.truncateToDouble() && t.abs() < 1e15 ? t.toInt().toString() : t.toStringAsFixed(2);
  return '$s ${hours ? 'hr' : 'min'}';
}

Map<String, dynamic> _check(String requirement, bool isMet, String details, String type) =>
    {'requirement': requirement, 'isMet': isMet, 'details': details, 'type': type};

/// Runs the f1 / f2 calculation for a request map; the result map is the `result` of the live response.
Map<String, dynamic> computeF1F2Server(Map<String, dynamic> req) {
  final modeRaw = req['mode'];
  final mode = modeRaw == null ? 'fda' : (modeRaw is String ? modeRaw : _jsString(modeRaw));
  final hours = req['unit'] == 'hours';
  final guideline = mode == 'ema' ? 'EMA' : (mode == 'manual' ? 'Manual' : 'FDA');
  final rawPoints = req['points'];
  final pts = <_Pt>[
    if (rawPoints is List)
      for (final p in rawPoints)
        if (p is Map)
          _Pt(f1f2Num(p['time']), f1f2Num(p['ref']), f1f2Num(p['test']), f1f2Num(p['refRsd']), f1f2Num(p['testRsd']), p['included'] != false)
        else
          _Pt(0, 0, 0, 0, 0, true),
  ];
  final compliance = <Map<String, dynamic>>[];

  String listOf(List<int> idx) => idx.map((i) => _timeLabel(pts[i].time, hours)).join(', ');

  if (guideline == 'Manual') {
    for (final p in pts) {
      p.included = p.selected;
    }
    compliance.add(_check('Guideline filters', false, 'Manual mode - points are included exactly as selected', 'info'));
  } else {
    final tag = guideline == 'EMA' ? 'EMA' : 'FDA';
    final excludedRsd = <int>[];
    for (var i = 0; i < pts.length; i++) {
      final p = pts[i];
      final limit = i == 0 ? 20 : 10;
      if (p.refRsd > limit || p.testRsd > limit) {
        p.included = false;
        p.reason = 'RSD > $limit%';
        excludedRsd.add(i);
      } else if (p.ref == 0 && p.test == 0 && p.refRsd == 0 && p.testRsd == 0) {
        p.included = false;
        p.reason = 'Empty data';
      }
    }
    compliance.add(_check('RSD constraints ($tag)', true,
        excludedRsd.isEmpty ? 'All points within limits' : '${excludedRsd.length} point(s) excluded: ${listOf(excludedRsd)}', excludedRsd.isEmpty ? 'success' : 'warning'));

    final excludedCut = <int>[];
    var seen = false;
    for (var i = 0; i < pts.length; i++) {
      final p = pts[i];
      if (!p.included) continue;
      final hit = tag == 'FDA' ? (p.ref > 85 && p.test > 85) : (p.ref > 85 || p.test > 85);
      if (!hit) continue;
      if (seen) {
        p.included = false;
        p.reason = '> 85% (Cutoff)';
        excludedCut.add(i);
      } else {
        seen = true;
      }
    }
    compliance.add(_check(tag == 'FDA' ? '> 85% in both profiles (FDA)' : '> 85% in either profile (EMA)', true,
        excludedCut.isEmpty ? 'No adjustments needed' : '${excludedCut.length} point(s) excluded: ${listOf(excludedCut)}', excludedCut.isEmpty ? 'success' : 'warning'));

    final rapid = pts.any((p) => (hours ? p.time * 60 : p.time) <= 15.01 && p.ref > 85 && p.test > 85);
    if (rapid) {
      compliance.add(_check('Very rapid dissolution', true,
          'More than 85% dissolved within 15 min - ${tag == 'EMA' ? 'EMA accepts the profiles as similar without f2.' : 'dissolution is generally not rate limiting.'}', 'info'));
    }
  }

  final use = [for (final p in pts) if (p.included) p];
  final enough = use.length >= 3;
  compliance.add(_check('Minimum 3 time points', enough, enough ? '${use.length} valid points used' : 'Only ${use.length} valid points (min 3)', enough ? 'success' : 'error'));

  final result = <String, dynamic>{
    'mode': mode,
    'guideline': guideline,
    'points': [for (final p in pts) {'included': p.included, 'reason': p.reason}],
    'compliance': compliance,
  };
  if (!enough) {
    result['state'] = 'insufficient';
    return result;
  }
  var sumRef = 0.0;
  for (final p in use) {
    sumRef += p.ref;
  }
  if (sumRef <= 0) {
    compliance.add(_check('Reference Product Data', false, 'Sum of reference release is 0%', 'error'));
    result['state'] = 'invalidSum';
    return result;
  }
  compliance.add(_check('Reference Product Data', true, 'Valid cumulative release', 'success'));
  var abs = 0.0, sq = 0.0;
  for (final p in use) {
    abs += (p.ref - p.test).abs();
    sq += (p.ref - p.test) * (p.ref - p.test);
  }
  final f1 = abs / sumRef * 100;
  final f2 = 50 * (math.log(100 / math.sqrt(1 + sq / use.length)) / math.ln10);
  result['state'] = 'ok';
  result['f1'] = f1;
  result['f2'] = f2;
  result['f1Status'] = f1 <= 15 ? 'Pass' : 'Fail';
  result['f2Status'] = f2 >= 50 && f2 <= 100 ? 'Pass' : 'Fail';
  return result;
}

String _jsString(dynamic v) {
  if (v is double && v == v.truncateToDouble() && v.abs() < 1e15) return v.toInt().toString();
  return v.toString();
}
