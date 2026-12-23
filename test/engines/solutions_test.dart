import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/solutions.dart';

import 'group_a_helpers.dart';

void main() {
  test('solution_prep matches the captured corpus', () {
    final cases = loadFixture('solution_prep');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final r = prepareSolution(
        (req['name'] ?? '').toString(),
        toNum(req['molarity']),
        toNum(req['mw']),
        toNum(req['volume']),
      );
      t.check(i, (cases[i]['response'] as Map)['result'], r.toJson(), req);
    }
    expect(t.matched, t.total, reason: t.summary);
  });

  test('solution_select matches the captured corpus', () {
    final cases = loadFixture('solution_select');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final r = selectSolution((req['name'] ?? '').toString(), toNum(req['molarity']));
      t.check(i, (cases[i]['response'] as Map)['result'], r, req);
    }
    expect(t.matched, t.total, reason: t.summary);
  });

  test('solution_std matches the captured corpus', () {
    final cases = loadFixture('solution_std');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final r = standardizeSolution(
        purity: toNum(req['purity']),
        blank: toNum(req['blank']),
        factor: toNum(req['factor']),
        mass: toNumList(req['mass']),
        vol: toNumList(req['vol']),
      );
      t.check(i, (cases[i]['response'] as Map)['result'], r.toJson(), req);
    }
    expect(t.matched, t.total, reason: t.summary);
  });

  test('59-solution catalogue grid (select + prep sample) matches', () {
    final catalogue = loadFixture('solution_catalog');
    final t = Tally();
    var idx = 0;
    expect(catalogue.length, 59);
    for (final entry in catalogue) {
      final name = entry['name'] as String;
      (entry['byMolarity'] as Map<String, dynamic>).forEach((m, expected) {
        t.check(idx++, expected, selectSolution(name, double.parse(m)), {'name': name, 'molarity': m});
      });
    }
    // 826 catalogue-grid points in the TypeScript verification.
    expect(t.total, greaterThanOrEqualTo(826));
    expect(t.matched, t.total, reason: t.summary);

    final structured = loadFixture('solution_catalog_structured');
    final s = Tally();
    for (var i = 0; i < structured.length; i++) {
      final e = structured[i];
      final name = e['name'] as String;
      final sol = solutionByName(name)!;
      s.check(i, e['mw'], sol.mw);
      s.check(i, e['primaryName'], sol.primaryName);
      s.check(i, e['primaryFactor'], sol.primaryFactor);
      final sample = e['sample'] as Map<String, dynamic>;
      final prep = prepareSolution(name, 0.1, double.parse(sol.mw), 1000).toJson();
      s.check(i, sample['wt'], prep['wt']);
      s.check(i, sample['suggestion'], prep['suggestion']);
      s.check(i, sample['primaryWt'], prep['primaryWt']);
    }
    expect(s.matched, s.total, reason: s.summary);
  });
}
