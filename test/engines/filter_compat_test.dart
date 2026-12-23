// Parity of lib/engines/filter_compat.dart with captured live LabQuants responses
// (filter_compat_assay / _dissolution / _rs, 151 records each). TS port: 151/151 each.
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/filter_compat.dart';

import 'group_c_compare.dart';

void main() {
  final cases = <String, Map<String, dynamic> Function(Map<String, dynamic>)>{
    'filter_compat_assay': computeFilterAssay,
    'filter_compat_dissolution': computeFilterDissolution,
    'filter_compat_rs': computeFilterRs,
  };
  cases.forEach((name, fn) {
    test('$name matches the captured corpus', () {
      final r = runCorpus(name, fn);
      // ignore: avoid_print
      print('$name: ${r.match}/${r.total}\n${r.misses.take(5).join('\n')}');
      expect(r.total, 151);
      expect(r.match, 151);
    });
  });
}
