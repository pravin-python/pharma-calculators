import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/design/gchs_design_solver.dart';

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

(int, int) _measure(List<Map<String, dynamic>> cases) {
  var whole = 0, raw = 0;
  for (final c in cases) {
    final out = normalize(solveGchs(GchsDesignRequest.fromJson(c['request'] as Map)).toJson()) as Map<String, dynamic>;
    final m = _compareLive(c['live'] as Map<String, dynamic>, out);
    if (m.$1) whole++;
    if (m.$2) raw++;
  }
  return (whole, raw);
}

void main() {
  final cases = loadCases('gchs'); // the original 420 captured requests
  final more = loadCases('gchs_live'); // one-factor-at-a-time and random requests

  // The server's optimiser is not fully reproduced: these are floors (the measured counts), so that a change which
  // loses a match is noticed. Raise them when the solver improves.
  test('matches against the live server, original corpus', () {
    final (whole, raw) = _measure(cases);
    // ignore: avoid_print
    print('original corpus: whole solutions $whole/${cases.length}, raw stocks $raw/${cases.length}');
    expect(cases.length, 420);
    expect(whole, greaterThanOrEqualTo(42));
    expect(raw, greaterThanOrEqualTo(400));
  });

  test('matches against the live server, systematic corpus', () {
    final (whole, raw) = _measure(more);
    // ignore: avoid_print
    print('systematic corpus: whole solutions $whole/${more.length}, raw stocks $raw/${more.length}');
    expect(whole, greaterThanOrEqualTo(232));
    expect(raw, greaterThanOrEqualTo(987));
  });

  test('validation errors', () {
    final req = Map<String, dynamic>.from(normalize(cases[0]['request']) as Map);
    req['solvents'] = [];
    expect(() => solveGchs(GchsDesignRequest.fromJson(req)), throwsException);
  });
}
