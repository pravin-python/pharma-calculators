import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/titration.dart';

import 'group_a_helpers.dart';

void main() {
  test('titration assay matches the captured corpus (166/166)', () {
    final cases = loadFixture('titration_assay');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final batches = ((req['batches'] as List?) ?? const [])
          .map((b) => TitrationBatch(
                factor: toNum((b as Map)['factor']),
                blank: toNum(b['blank']),
                samples: ((b['samples'] as List?) ?? const [])
                    .map((s) => TitrationSample(wt: toNum((s as Map)['wt']), reading: toNum(s['reading'])))
                    .toList(),
              ))
          .toList();
      final r = titrationAssay(toNum(req['actualM']), toNum(req['theoM']), batches);
      final actual = {'batches': r.map((e) => e.toJson()).toList()};
      t.check(i, (cases[i]['response'] as Map)['result'], actual, req);
    }
    expect(t.total, 166);
    expect(t.matched, 166, reason: t.summary);
  });
}
