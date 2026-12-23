// Tests for the Dissolution design solver against recorded results of the live LabQuants server.
//
// Fixture: test_fixtures/diss_design_cases.json.gz = JSON array of
//   {set: 'main'|'v2'|'more', same: bool, request: <design request>, live: <server result>}.
// `same` marks the cases whose whole result the Dart solver reproduces. The others are known gaps (mainly the
// server's linearity stock selection and accuracy pipette / second-stock choice on unusual glassware); the test
// keeps the matching ones matching and reports the total, so an improvement can be recorded by setting `same`.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/design/diss_design_solver.dart';

import 'support.dart';

Object? _solve(Map<String, dynamic> c) => normalize(solveDissDesign(DissDesignRequest.fromJson(c['request'] as Map)).toJson());

void main() {
  final cases = loadCases('diss');

  test('fixture sanity', () {
    expect(cases.length, 826);
  });

  test('whole result equals the server for every case recorded as matching', () {
    final matched = <String, int>{};
    final total = <String, int>{};
    final broken = <String>[];
    final fixed = <int>[];
    for (var i = 0; i < cases.length; i++) {
      final c = cases[i];
      final set = c['set'] as String;
      total[set] = (total[set] ?? 0) + 1;
      final out = _solve(c);
      final ok = deepEq(out, c['live']);
      if (ok) matched[set] = (matched[set] ?? 0) + 1;
      if (c['same'] == true && !ok) broken.add('case $i ($set): ${firstDiff(out, c['live'])}');
      if (c['same'] != true && ok) fixed.add(i);
    }
    // ignore: avoid_print
    print('DISS whole result identical to server: ${[for (final s in total.keys) '$s ${matched[s] ?? 0}/${total[s]}'].join(', ')}'
        '${fixed.isEmpty ? '' : ' (now matching but not marked: $fixed)'}');
    expect(broken, isEmpty);
  });

  test('every result is JSON encodable (NaN/Infinity become null)', () {
    for (final c in cases) {
      expect(() => jsonEncode(solveDissDesign(DissDesignRequest.fromJson(c['request'] as Map)).toJson()), returnsNormally);
    }
  });
}
