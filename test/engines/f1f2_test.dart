// Parity of lib/engines/f1f2.dart with the captured live LabQuants f1f2 responses
// (1195 records: random profiles in every mode / unit, RSD and >85 % exclusions, empty and odd inputs).
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/f1f2.dart';

import 'group_c_compare.dart';

void main() {
  test('f1f2 matches the captured corpus', () {
    final r = runCorpus('f1f2', computeF1F2Server);
    // ignore: avoid_print
    print('f1f2: ${r.match}/${r.total}\n${r.misses.take(5).join('\n')}');
    expect(r.total, 1195);
    expect(r.match, r.total);
  });
}
