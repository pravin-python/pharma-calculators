// Live-server parity test for the Assay design solver.
// Fixture: test_fixtures/assay_design_cases.json.gz = [{set, request, live, ts}] where `live` is the captured
// api.labquants.com response. Sets: 'main' (120), 'v2' (12), 'more' (captures used while porting, the scorers
// were fitted on these three) and 'holdout' (random requests captured afterwards, never used for tuning).
// `ts` belonged to the older TypeScript port and is no longer asserted: the server is the reference.
//
// Parity is partial. The numbers below are measured counts of identical cases; if a change raises them,
// raise the numbers here.
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/design/assay_design_solver.dart';

import 'support.dart';

const _minWhole = {'main': 40, 'v2': 6, 'more': 871, 'holdout': 71};
const _minSolutions = {'main': 48, 'v2': 6, 'more': 897, 'holdout': 80};

void main() {
  final cases = loadCases('assay');
  final total = <String, int>{};
  final whole = <String, int>{};
  final solutions = <String, int>{};

  setUpAll(() {
    for (final c in cases) {
      final set = c['set'] as String;
      final got = normalize(solveAssayDesign(AssayDesignRequest.fromJson(c['request'] as Map)).toJson()) as Map;
      final live = c['live'] as Map;
      total[set] = (total[set] ?? 0) + 1;
      if (deepEq(got['solutions'], live['solutions'])) solutions[set] = (solutions[set] ?? 0) + 1;
      if (got.keys.every((k) => deepEq(got[k], live[k]))) whole[set] = (whole[set] ?? 0) + 1;
    }
    // ignore: avoid_print
    print('cases $total\nwhole result identical $whole\nsolution list identical $solutions');
  });

  test('fixture holds every set', () {
    expect(total['main'], 120);
    expect(total['v2'], 12);
    expect(total.keys, containsAll(_minWhole.keys));
  });

  test('whole result identical to the server', () {
    for (final e in _minWhole.entries) {
      expect(whole[e.key] ?? 0, greaterThanOrEqualTo(e.value), reason: e.key);
    }
  });

  test('solution list identical to the server', () {
    for (final e in _minSolutions.entries) {
      expect(solutions[e.key] ?? 0, greaterThanOrEqualTo(e.value), reason: e.key);
    }
  });
}
