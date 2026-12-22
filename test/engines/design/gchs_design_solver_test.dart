import 'package:flutter_test/flutter_test.dart';
import 'package:labquants/engines/design/gchs_design_solver.dart';

import 'support.dart';

/// Whole-solution comparison of a result (JSON shape) against the live API result.
/// Returns (wholeIdentical, rawStocksIdentical).
(bool, bool) _compareLive(Map<String, dynamic> live, Map<String, dynamic> got) {
  bool numEq(Object? a, Object? b) => (a == null || b == null) ? a == b : near(a as num, b as num);
  bool compEq(Map a, Map b) =>
      a['src'] == b['src'] && numEq(a['vol'], b['vol']) && a['weigh'] == b['weigh'] && numEq(a['mg'], b['mg']) && a['matrix'] == b['matrix'];

  final lsols = (live['solutions'] as Map).values.cast<Map>().toList();
  final gsols = (got['solutions'] as Map).values.cast<Map>().toList();
  final byCode = {for (final s in gsols) s['code']: s};
  var whole = lsols.length == gsols.length;
  if (whole) {
    for (final l in lsols) {
      final d = byCode[l['code']];
      if (d == null) {
        whole = false;
        break;
      }
      var ok = l['name'] == d['name'] &&
          l['group'] == d['group'] &&
          l['role'] == d['role'] &&
          numEq(l['finalVolume'], d['finalVolume']) &&
          numEq(l['reps'], d['reps']) &&
          numEq(l['makeTimes'], d['makeTimes']) &&
          numEq(l['vials'], d['vials']);
      final lc = (l['components'] as List).cast<Map>();
      final dc = (d['components'] as List).cast<Map>();
      ok = ok && lc.length == dc.length;
      if (ok) {
        for (var i = 0; i < lc.length; i++) {
          if (!compEq(lc[i], dc[i])) {
            ok = false;
            break;
          }
        }
      }
      if (!ok) {
        whole = false;
        break;
      }
    }
  }
  final lr = live['rawStocks'] as Map;
  final gr = got['rawStocks'] as Map;
  var rawOk = lr.length == gr.length;
  if (rawOk) {
    for (final k in lr.keys) {
      final a = lr[k] as Map?;
      final b = gr[k] as Map?;
      if (b == null || a == null) {
        rawOk = false;
        break;
      }
      final aw = a['weights'] as Map;
      final bw = b['weights'] as Map;
      var ok = a['code'] == b['code'] && a['name'] == b['name'] && numEq(a['volumeMl'], b['volumeMl']) && aw.length == bw.length;
      if (ok) {
        for (final id in aw.keys) {
          if (!bw.containsKey(id) || !numEq(aw[id], bw[id])) ok = false;
        }
      }
      if (!ok) {
        rawOk = false;
        break;
      }
    }
  }
  return (whole, rawOk);
}

void main() {
  final cases = loadCases('gchs');

  test('fixture has 420 cases', () {
    expect(cases.length, 420);
  });

  test('Dart output equals the TypeScript solver output for all cases', () {
    var pass = 0;
    final failures = <String>[];
    final got = <Map<String, dynamic>>[];
    for (var i = 0; i < cases.length; i++) {
      final c = cases[i];
      final req = GchsDesignRequest.fromJson(c['request'] as Map);
      final out = normalize(solveGchs(req).toJson()) as Map<String, dynamic>;
      got.add(out);
      final d = firstDiff(out, c['ts']);
      if (d == null && deepEq(out, c['ts'], ordered: true)) {
        pass++;
      } else if (failures.length < 10) {
        failures.add('case $i (${c['set']}): ${d ?? 'key order'}');
      }
    }
    // ignore: avoid_print
    print('parity: $pass/${cases.length}');
    expect(failures, isEmpty);
    expect(pass, cases.length);

    // Corpus metrics against the live API: Dart must equal TS.
    var wholeTs = 0, wholeDart = 0, rawTs = 0, rawDart = 0;
    for (var i = 0; i < cases.length; i++) {
      final live = cases[i]['live'] as Map<String, dynamic>;
      final t = _compareLive(live, cases[i]['ts'] as Map<String, dynamic>);
      final d = _compareLive(live, got[i]);
      if (t.$1) wholeTs++;
      if (d.$1) wholeDart++;
      if (t.$2) rawTs++;
      if (d.$2) rawDart++;
    }
    // ignore: avoid_print
    print('whole-solution identical vs live: TS $wholeTs/420, Dart $wholeDart/420; rawStocks identical: TS $rawTs/420, Dart $rawDart/420');
    expect(wholeDart, wholeTs);
    expect(rawDart, rawTs);
  });

  test('validation errors', () {
    final req = Map<String, dynamic>.from(normalize(cases[0]['request']) as Map);
    req['solvents'] = [];
    expect(() => solveGchs(GchsDesignRequest.fromJson(req)), throwsException);
  });
}
