// Parity + corpus test for the Assay design solver port.
// Fixture: test_fixtures/assay_design_cases.json.gz (132 cases: 120 'main' live-API + 12 'v2').
import 'package:flutter_test/flutter_test.dart';
import 'package:labquants/engines/design/assay_design_solver.dart';

import 'support.dart';

bool rel(num a, num b) => (a - b).abs() <= 1e-9 * [1.0, a.abs(), b.abs()].reduce((x, y) => x > y ? x : y);

/// Port of the legacy cmp.js "case fully matching" metric (solution list, per-solution fields).
bool fullyMatches(Map got, Map exp) {
  final gs = (got['solutions'] as List).cast<Map>();
  final es = (exp['solutions'] as List).cast<Map>();
  if (gs.map((s) => s['id']).join('|') != es.map((s) => s['id']).join('|')) return false;
  final gm = {for (final s in gs) s['id']: s};
  for (final e in es) {
    final g = gm[e['id']];
    if (g == null) return false;
    if (g['finalVolumeMl'] != e['finalVolumeMl'] && !(g['finalVolumeMl'] is num && e['finalVolumeMl'] is num && g['finalVolumeMl'] == e['finalVolumeMl'])) return false;
    if (g['reps'] != e['reps'] || g['thenDilute'] != e['thenDilute'] || g['makeTimes'] != e['makeTimes']) return false;
    if (((g['prepNote'] ?? '') as String) != ((e['prepNote'] ?? '') as String)) return false;
    final gc = (g['components'] as List).cast<Map>();
    final ec = (e['components'] as List).cast<Map>();
    if (gc.length != ec.length) return false;
    for (var i = 0; i < ec.length; i++) {
      for (final k in ['src', 'weighAnalyte', 'matrix', 'strengthId']) {
        if (ec[i][k] != gc[i][k]) return false;
      }
      for (final k in ['vol', 'weighMg', 'matrixMg', 'eqMg', 'units']) {
        final x = ec[i][k], y = gc[i][k];
        if (x == null ? y != null : (y == null || !rel(x as num, y as num))) return false;
      }
    }
    final et = (e['targets'] as Map), gt = (g['targets'] as Map);
    if (et.keys.join() != gt.keys.join()) return false;
    for (final k in et.keys) {
      if (!rel(et[k] as num, gt[k] as num)) return false;
    }
  }
  return true;
}

void main() {
  final cases = loadCases('assay');
  final dart = <Map<String, dynamic>>[];
  for (final c in cases) {
    final res = solveAssayDesign(AssayDesignRequest.fromJson(c['request'] as Map));
    dart.add(normalize(res.toJson()) as Map<String, dynamic>);
  }

  test('Dart output equals the TypeScript port on every case', () {
    var ok = 0;
    for (var i = 0; i < cases.length; i++) {
      final d = firstDiff(dart[i], cases[i]['ts']);
      if (d == null) {
        ok++;
      } else {
        fail('case $i differs: $d');
      }
    }
    expect(ok, cases.length);
    expect(cases.length, 132);
  });

  test('corpus: same number of fully identical cases as the TS port (15/120 main)', () {
    var tsOk = 0, dartOk = 0, n = 0;
    for (var i = 0; i < cases.length; i++) {
      if (cases[i]['set'] != 'main') continue;
      n++;
      if (fullyMatches(cases[i]['ts'] as Map, cases[i]['live'] as Map)) tsOk++;
      if (fullyMatches(dart[i], cases[i]['live'] as Map)) dartOk++;
    }
    expect(n, 120);
    expect(dartOk, tsOk);
    expect(dartOk, 15);
  });
}
