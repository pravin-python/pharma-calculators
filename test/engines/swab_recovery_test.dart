// Parity of lib/engines/swab_recovery.dart with the captured live LabQuants responses
// (swab_recovery, 151 records: 31 ok + 120 validation errors). TS port: 151/151.
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/swab_recovery.dart';

import 'group_c_compare.dart';

void main() {
  test('swab_recovery matches the captured corpus', () {
    final r = runCorpus('swab_recovery', computeSwabRecovery);
    // ignore: avoid_print
    print('swab_recovery: ${r.match}/${r.total}\n${r.misses.take(5).join('\n')}');
    expect(r.total, 151);
    expect(r.match, 151);
  });
}
