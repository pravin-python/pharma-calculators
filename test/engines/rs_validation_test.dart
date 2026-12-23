// Parity of lib/engines/rs_validation.dart (+ rs_shared.dart) with captured live LabQuants
// responses (151 records per endpoint, validation errors included).
// TS port: 151/151 everywhere except rs_linearity_rrf 149/151 (float noise ~1e-12 on residuals).
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/rs_validation.dart';

import 'group_c_compare.dart';

void main() {
  final cases = <String, ({Map<String, dynamic> Function(Map<String, dynamic>) fn, int expected})>{
    'rs_method_precision': (fn: computeMethodPrecision, expected: 151),
    'rs_sample_stability': (fn: computeSampleStability, expected: 151),
    'rs_std_stability': (fn: computeStdStability, expected: 151),
    'rs_loq_precision': (fn: computeLoqPrecision, expected: 151),
    'rs_recovery': (fn: computeRecovery, expected: 151),
    'rs_linearity_rrf': (fn: computeLinearityRrf, expected: 149),
    'rs_multiple_std': (fn: computeMultipleStd, expected: 151),
  };
  cases.forEach((name, c) {
    test('$name matches the captured corpus', () {
      final r = runCorpus(name, c.fn);
      // ignore: avoid_print
      print('$name: ${r.match}/${r.total}\n${r.misses.take(5).join('\n')}');
      expect(r.total, 151);
      expect(r.match, c.expected);
    });
  });
}
