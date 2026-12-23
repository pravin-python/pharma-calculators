// Tests lib/engines/design/rs_design_solver.dart against responses captured from the live server
// (POST /v1/rs/design). The server is the reference; the earlier TypeScript port is no longer compared.
//   test_fixtures/rs_design_server_cases.json.gz : {set, exact, request, live}; `exact` marks the cases whose
//       whole response (all nine sections, 1e-9 relative on numbers) the solver reproduces.
//   test_fixtures/rs_design_cases.json.gz        : the original 147 cases, scored with the older looser metric.
// The match is partial: the floors below are what is reproduced today and must not drop.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/design/js_compat.dart';
import 'package:pharma_calculators/engines/design/rs_design_solver.dart';

import 'support.dart';

bool _close(Object? a, Object? b) {
  final double x = a is num ? a.toDouble() : double.nan;
  final double y = b is num ? b.toDouble() : double.nan;
  return (x - y).abs() <= 1e-9 * [1.0, x.abs(), y.abs()].reduce((p, q) => p > q ? p : q);
}

String _numStr(Object? v) => v is num ? jsNum(v) : '$v';

/// Port of rsui/diff.js: compares one result (got) against the live API result (exp).
void _accumulate(Map<String, int> st, Map exp, Map got) {
  st['n'] = st['n']! + 1;
  final es = (exp['solutions'] as List).cast<Map>();
  final gs = (got['solutions'] as List).cast<Map>();
  final el = es.map((s) => s['code']).join(',');
  final gl = gs.map((s) => s['code']).join(',');
  final okList = el == gl;
  if (okList) st['list'] = st['list']! + 1;
  final byc = <String, Map>{for (final s in gs) s['code'] as String: s};
  var fv = true, cp = true, nm = true;
  for (final s in es) {
    final g = byc[s['code']];
    if (g == null) {
      fv = cp = nm = false;
      continue;
    }
    if (!(g['finalVolume'] == s['finalVolume'])) fv = false;
    if (g['name'] != s['name']) nm = false;
    String comps(Map x) => (x['components'] as List).map((c) => '${_numStr(c['volume'])}|${c['isGraduated']}').join(',');
    if (comps(s) != comps(g)) cp = false;
  }
  if (okList && fv) st['fv'] = st['fv']! + 1;
  if (okList && cp) st['comps'] = st['comps']! + 1;
  if (okList && nm) st['names'] = st['names']! + 1;

  var sk = true;
  (exp['updatedImpurityStocks'] as Map).forEach((k, e) {
    final g = (got['updatedImpurityStocks'] as Map)[k];
    if (g == null || !_close(g['weightMg'], e['weightMg']) || g['volumeMl'] != e['volumeMl'] || g['makeTimes'] != e['makeTimes']) sk = false;
  });
  if (sk) st['stocks'] = st['stocks']! + 1;

  var cc = okList && fv && cp;
  if (cc) {
    for (final s in es) {
      final e = (exp['resolvedConcentrations'] as Map)[s['id']] as Map;
      final gsol = gs.firstWhere((y) => y['code'] == s['code']);
      final g = (got['resolvedConcentrations'] as Map)[gsol['id']] as Map?;
      for (final a in e.keys) {
        final gv = g == null ? null : g[a];
        final gnum = (gv is num && gv != 0 && !gv.isNaN) ? gv : 0; // JS `g[a] || 0`
        if (!_close(e[a], gnum)) cc = false;
      }
    }
  }
  if (cc) st['conc'] = st['conc']! + 1;

  var ub = okList;
  final eb = (exp['benchInstructions'] as List).cast<Map>();
  final gb = (got['benchInstructions'] as List).cast<Map>();
  if (okList) {
    for (final b in eb) {
      final g = gb.cast<Map?>().firstWhere((y) => y!['code'] == b['code'], orElse: () => null);
      final bu = (b['expandedUncertaintyPct'] as num).toDouble();
      if (g == null || ((g['expandedUncertaintyPct'] as num).toDouble() - bu).abs() > 1e-6 * (bu > 1 ? bu : 1)) ub = false;
    }
  }
  if (ub) st['unc'] = st['unc']! + 1;

  final em = (exp['materialRequirements'] as List).cast<Map>();
  final gm = (got['materialRequirements'] as List).cast<Map>();
  var mk = okList && em.length == gm.length;
  if (mk) {
    for (var i = 0; i < em.length; i++) {
      final m = em[i], g = gm[i];
      if (!(g['totalVolumeNeeded'] == m['totalVolumeNeeded'] && g['flaskVolume'] == m['flaskVolume'] && g['makeTimes'] == m['makeTimes'])) mk = false;
    }
  }
  if (mk) st['mat'] = st['mat']! + 1;

  var bk = okList;
  if (okList) {
    for (final b in eb) {
      final g = gb.cast<Map?>().firstWhere((y) => y!['code'] == b['code'], orElse: () => null);
      if (g == null || jsonEncode(g['steps']) != jsonEncode(b['steps']) || g['resultingSummary'] != b['resultingSummary']) bk = false;
    }
  }
  if (bk) st['bench'] = st['bench']! + 1;
  if (jsonEncode(exp['warnings']) == jsonEncode(got['warnings'])) st['warn'] = st['warn']! + 1;
  if (okList && fv && cp && sk && mk) st['all'] = st['all']! + 1;
}

Map<String, int> _emptyStats() => {for (final k in ['n', 'list', 'fv', 'comps', 'stocks', 'unc', 'conc', 'names', 'mat', 'bench', 'all', 'warn']) k: 0};

Map _solve(Map request) => normalize(solveRs(RsRequest.fromJson(request)).toJson()) as Map;

void main() {
  test('server corpus: every case marked exact is still reproduced', () {
    final bytes = File('test_fixtures/rs_design_server_cases.json.gz').readAsBytesSync();
    final cases = (jsonDecode(utf8.decode(gzip.decode(bytes))) as List).cast<Map<String, dynamic>>();
    var exact = 0;
    final lost = <String>[];
    for (var i = 0; i < cases.length; i++) {
      final c = cases[i];
      final out = _solve(c['request'] as Map);
      final live = c['live'] as Map;
      final d = firstDiff({for (final k in live.keys) k: out[k]}, live);
      if (d == null) {
        exact++;
      } else if (c['exact'] == true) {
        lost.add('case $i (${c['set']}): $d');
      }
    }
    // ignore: avoid_print
    print('RS server parity (whole response): $exact/${cases.length}');
    expect(lost, isEmpty);
    expect(exact, greaterThanOrEqualTo(299));
  });

  test('original 147-case corpus does not regress', () {
    final st = _emptyStats();
    for (final c in loadCases('rs')) {
      final live = c['live'];
      if (live != null) _accumulate(st, live as Map, _solve(c['request'] as Map));
    }
    // ignore: avoid_print
    print('RS original corpus metrics: ${jsonEncode(st)}');
    expect(st['n'], 147);
    const floors = {'list': 81, 'fv': 16, 'comps': 7, 'stocks': 68, 'unc': 8, 'conc': 7, 'names': 63, 'mat': 7, 'bench': 4, 'all': 7, 'warn': 35};
    for (final e in floors.entries) {
      expect(st[e.key], greaterThanOrEqualTo(e.value), reason: e.key);
    }
  });

  test('defaultRsRequest solves and is self-consistent', () {
    final res = solveRs(defaultRsRequest());
    expect(res.solutions.isNotEmpty, isTrue);
    final j = normalize(res.toJson()) as Map;
    expect((j['notes'] as List).last, startsWith('Glassware used'));
  });
}
