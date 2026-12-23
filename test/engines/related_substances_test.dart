// Parity of lib/engines/related_substances.dart with the captured live LabQuants related_substances responses
// (821 records, one more is a server-side 422 and carries no result).
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/related_substances.dart';

import 'group_c_compare.dart';

void main() {
  test('related_substances matches the captured corpus', () {
    final r = runCorpus('related_substances', computeRelatedSubstances);
    // ignore: avoid_print
    print('related_substances: ${r.match}/${r.total}\n${r.misses.take(5).join('\n')}');
    expect(r.total, 820);
    expect(r.match, r.total);
  });
}
