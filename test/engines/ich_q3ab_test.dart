// Parity of lib/engines/ich_q3ab.dart with the captured live LabQuants ich_q3ab corpus (166 records).
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/ich_q3ab.dart';

import 'group_c_compare.dart';

void main() {
  test('ich_q3ab matches the captured corpus', () {
    final r = runCorpus('ich_q3ab', computeIchQ3ab);
    // ignore: avoid_print
    print('ich_q3ab: ${r.match}/${r.total}\n${r.misses.take(5).join('\n')}');
    expect(r.total, 166);
    expect(r.match, 166);
  });
}
