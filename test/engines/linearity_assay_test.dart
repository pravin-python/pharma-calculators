// Parity of lib/engines/linearity_assay.dart with the captured live LabQuants responses
// (linearity_assay_diss, 151 cases incl. 84 validation errors). TS port: 149/151 (2 float-noise / server quirk cases).
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/linearity_assay.dart';

import 'group_c_compare.dart';

void main() {
  test('linearity_assay_diss matches the captured corpus', () {
    final r = runCorpus('linearity_assay_diss', linearityAssayDiss);
    // ignore: avoid_print
    print('linearity_assay_diss: ${r.match}/${r.total}\n${r.misses.take(5).join('\n')}');
    expect(r.total, 151);
    expect(r.match, 149); // TS port: 149/151 (float noise ~1e-10 near zero + one r=-1.0000 vs -1.0001 server quirk)
  });
}
