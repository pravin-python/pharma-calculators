// Parity test for lib/engines/ich_q3c.dart against the captured LabQuants corpus (test_fixtures/ich_q3c.json).
// Expected (as the TypeScript port): 100 % of the cases.
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/ich_q3c.dart';

import 'group_b_support.dart';

void main() {
  test('ICH Q3C matches the corpus', () {
    final rows = loadFixture('ich_q3c');
    var match = 0;
    final bad = <String>[];
    for (var i = 0; i < rows.length; i++) {
      final q = rows[i]['request'] as Map<String, dynamic>;
      final got = calcQ3c(Q3cInput.fromJson(q)).toJson();
      final d = diff((rows[i]['response'] as Map)['result'], got);
      d == null ? match++ : bad.add('#$i $d');
    }
    // ignore: avoid_print
    print('Q3C: $match/${rows.length} match');
    if (bad.isNotEmpty) {
      // ignore: avoid_print
      print(bad.take(10).join('\n'));
    }
    expect(rows.length, 220);
    expect(match, rows.length);
  });
}
