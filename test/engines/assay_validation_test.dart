// Parity of lib/engines/assay_validation.dart (+ assay_std.dart) with captured live
// LabQuants responses: method precision, recovery (MP / solid), dissolution recovery
// (solid / liquid). TS port result: 0 mismatches on all 151 cases of each corpus.
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/assay_validation.dart';

import 'group_c_compare.dart';

void main() {
  final cases = <String, Map<String, dynamic> Function(Map<String, dynamic>)>{
    'assay_method_precision': methodPrecision,
    'assay_mp_recovery': assayMpRecovery,
    'assay_recovery_solid': assayRecoverySolid,
    'dissolution_recovery_solid': dissolutionRecoverySolid,
    'dissolution_recovery_liquid': dissolutionRecoveryLiquid,
  };
  cases.forEach((name, fn) {
    test('$name matches the captured corpus', () {
      final r = runCorpus(name, fn);
      // ignore: avoid_print
      print('$name: ${r.match}/${r.total} match');
      if (r.misses.isNotEmpty) {
        // ignore: avoid_print
        print(r.misses.take(5).join('\n'));
      }
      expect(r.total, 151);
      expect(r.match, r.total);
    });
  });
}
