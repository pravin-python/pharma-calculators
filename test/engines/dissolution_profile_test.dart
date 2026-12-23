// Parity test for lib/engines/dissolution_profile.dart against test_fixtures/dissolution_profile.json
// (200 captured LabQuants cases). Expected (as the TypeScript port): 200/200.
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/dissolution_profile.dart';

import 'group_b_support.dart';

void main() {
  test('dissolution profile matches the corpus', () {
    final rows = loadFixture('dissolution_profile');
    var match = 0;
    final bad = <String>[];
    for (var i = 0; i < rows.length; i++) {
      final q = rows[i]['request'] as Map<String, dynamic>;
      final got = dissolutionProfile(DissolutionProfileInput.fromJson(q)).toJson();
      final d = diff((rows[i]['response'] as Map)['result'], got);
      d == null ? match++ : bad.add('#$i $d');
    }
    // ignore: avoid_print
    print('dissolution_profile: $match/${rows.length} match');
    if (bad.isNotEmpty) {
      // ignore: avoid_print
      print(bad.take(10).join('\n'));
    }
    expect(rows.length, 200);
    expect(match, 200);
  });
}
