// Parity of lib/engines/lod_loq.dart with the captured live LabQuants lod_loq corpus (151 records).
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/lod_loq.dart';

import 'group_c_compare.dart';

void main() {
  test('lod_loq matches the captured corpus', () {
    final r = runCorpus('lod_loq', computeLodLoq);
    // ignore: avoid_print
    print('lod_loq: ${r.match}/${r.total}\n${r.misses.take(30).join('\n')}');
    expect(r.total, 151);
    expect(r.match, 151);
  });
}
