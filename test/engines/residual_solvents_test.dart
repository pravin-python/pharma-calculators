// Parity of lib/engines/residual_solvents.dart with captured live LabQuants `residual_solvents` responses
// (193 records: random solvent / prep / batch counts, zero, blank, negative and missing-input edge cases).
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/residual_solvents.dart';

import 'group_c_compare.dart';

void main() {
  test('residual_solvents matches the captured corpus', () {
    final r = runCorpus('residual_solvents', computeResidualSolvents);
    // ignore: avoid_print
    print('residual_solvents: ${r.match}/${r.total}\n${r.misses.take(5).join('\n')}');
    expect(r.total, 193);
    expect(r.match, 193);
  });

  test('empty request gives the empty result', () {
    final r = computeResidualSolvents({});
    expect(r['theoretical'], 0);
    expect(r['solvents'], isEmpty);
    expect(r['batches'], isEmpty);
  });
}
