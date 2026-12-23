// Parity test for lib/engines/dissolution_media.dart against test_fixtures/dissolution_media_addition.json and
// dissolution_media_change.json (151 captured LabQuants cases each). Expected (as the TypeScript port): 151/151 each.
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/dissolution_media.dart';

import 'group_b_support.dart';

void run(String fixture, String mode) {
  test('$fixture matches the corpus', () {
    final rows = loadFixture(fixture);
    var match = 0;
    final bad = <String>[];
    for (var i = 0; i < rows.length; i++) {
      final q = rows[i]['request'] as Map<String, dynamic>;
      final got = calculateMedia(MediaInput.fromJson(mode, q)).toJson();
      final d = diff((rows[i]['response'] as Map)['result'], got);
      d == null ? match++ : bad.add('#$i $d');
    }
    // ignore: avoid_print
    print('$fixture: $match/${rows.length} match');
    if (bad.isNotEmpty) {
      // ignore: avoid_print
      print(bad.take(10).join('\n'));
    }
    expect(rows.length, 151);
    expect(match, 151);
  });
}

void main() {
  run('dissolution_media_addition', modeAddition);
  run('dissolution_media_change', modeChange);
}
