// Parity of lib/engines/assay_hplc.dart with captured live LabQuants responses
// (assay_hplc: 219 usable of 220; liquid_assay_hplc: 151). TS port: 0 mismatches.
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/assay_hplc.dart';

import 'group_c_compare.dart';

void main() {
  test('assay_hplc matches the captured corpus', () {
    final r = runCorpus('assay_hplc', assayHplc);
    // ignore: avoid_print
    print('assay_hplc: ${r.match}/${r.total}\n${r.misses.take(5).join('\n')}');
    expect(r.total, 219);
    expect(r.match, r.total);
  });
  test('liquid_assay_hplc matches the captured corpus', () {
    final r = runCorpus('liquid_assay_hplc', liquidAssayHplc);
    // ignore: avoid_print
    print('liquid_assay_hplc: ${r.match}/${r.total}\n${r.misses.take(5).join('\n')}');
    expect(r.total, 151);
    expect(r.match, r.total);
  });
}
