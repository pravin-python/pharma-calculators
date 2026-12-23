import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/statistics.dart';

import 'group_a_helpers.dart';

void main() {
  test('statistics matches the captured corpus (158/158)', () {
    final cases = loadFixture('statistics');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final r = statistics(
        toNumList(req['points']),
        bkt: toNumList(req['bkt']),
        confidence: toNum(req['confidence']),
        skip: ((req['skip'] as List?) ?? const []).map((e) => e == true).toList(),
      );
      final expected = Map<String, dynamic>.from((cases[i]['response'] as Map)['result'] as Map);
      final actual = r.toJson()..remove('n');
      // The service serialises its undefined RSD (mean 0) as the string "NaN"; the engine reports null.
      if (r.ok && actual['rsd'] == null) actual['rsd'] = 'NaN';
      t.check(i, expected, actual, req);
    }
    expect(t.total, 158);
    expect(t.matched, 158, reason: t.summary);
  });
}
