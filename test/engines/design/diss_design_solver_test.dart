// Parity tests for the Dissolution design solver port.
//  1. Dart output must equal the fixture `ts` field (TypeScript port output) for all cases.
//  2. The legacy "cases fully identical vs live" metric (cmp.js) on the 'main' set must be the same for Dart and TS.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:labquants/engines/design/diss_design_solver.dart';

import 'support.dart';

bool _near(num a, num b) => (a - b).abs() <= 1e-9 * (b.abs() > 1 ? b.abs() : 1);

/// Port of cmp.js `deq`.
bool _deq(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is num && b is num) return a == b || _near(a, b);
  if (a == null || b == null) return a == b;
  if (a is List) {
    if (b is! List || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_deq(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map) {
    if (b is! Map || a.length != b.length) return false;
    for (final k in a.keys) {
      if (!_deq(a[k], b[k])) return false;
    }
    return true;
  }
  return a == b;
}

List<Map> _byOrder(Map sols) {
  final l = sols.values.cast<Map>().toList();
  // stable sort by order
  final idx = List<int>.generate(l.length, (i) => i);
  idx.sort((x, y) {
    final c = (l[x]['order'] as num).compareTo(l[y]['order'] as num);
    return c != 0 ? c : x.compareTo(y);
  });
  return idx.map((i) => l[i]).toList();
}

/// Port of the cmp.js per-case "all" flag: [out] = our result, [exp] = live result.
bool _fullyIdentical(Map out, Map exp) {
  var all = true;
  final solE = _byOrder(exp['solutions'] as Map), solG = _byOrder(out['solutions'] as Map);
  all = all && _deq(solE.map((s) => s['code']).toList(), solG.map((s) => s['code']).toList());
  List raw(Map m) => (m['rawStocks'] as Map).values.map((r) => [r['code'], r['kind'], r['weights'], r['volumeMl'], r['makeTimes']]).toList();
  all = all && _deq(raw(out), raw(exp));
  for (final k in ['notes', 'warnings', 'volumeCheck', 'standardMaterials', 'unitsPlacebo', 'summary']) {
    all = all && _deq(out[k], exp[k]);
  }
  List comps(List<Map> sols) => sols.map((s) => [s['code'], (s['components'] as List).map((c) => [c['src'], c['vol'], c['mg'], c['weigh']]).toList()]).toList();
  all = all && _deq(comps(solG), comps(solE));
  return all;
}

void main() {
  final cases = loadCases('diss');

  test('fixture sanity', () {
    expect(cases.length, 201);
  });

  test('Dart output equals TS output for all cases', () {
    var ok = 0;
    final fails = <String>[];
    for (var i = 0; i < cases.length; i++) {
      final c = cases[i];
      final out = normalize(solveDissDesign(DissDesignRequest.fromJson(c['request'] as Map)).toJson());
      final d = firstDiff(out, c['ts']);
      if (d == null && deepEq(out, c['ts'], ordered: true)) {
        ok++;
      } else {
        fails.add('case $i (${c['set']}): ${d ?? 'key order differs'}');
      }
    }
    // ignore: avoid_print
    print('DISS parity vs TS: $ok/${cases.length}');
    expect(fails, isEmpty);
  });

  test('corpus "fully identical vs live" count equals the TS port (main set)', () {
    var dart = 0, ts = 0, n = 0;
    for (final c in cases) {
      if (c['set'] != 'main') continue;
      n++;
      final out = normalize(solveDissDesign(DissDesignRequest.fromJson(c['request'] as Map)).toJson()) as Map;
      final live = c['live'] as Map;
      final dOk = _fullyIdentical(out, live);
      final tOk = _fullyIdentical(c['ts'] as Map, live);
      expect(dOk, tOk, reason: 'per-case metric differs');
      if (dOk) dart++;
      if (tOk) ts++;
    }
    // ignore: avoid_print
    print('DISS cases fully identical vs live (main): dart=$dart ts=$ts of $n (memory note: 12/121)');
    expect(n, 121);
    expect(dart, ts);
  });

  test('result JSON is encodable (NaN/Infinity become null)', () {
    final req = DissDesignRequest.fromJson(cases.first['request'] as Map);
    expect(() => jsonEncode(solveDissDesign(req).toJson()), returnsNormally);
  });
}
