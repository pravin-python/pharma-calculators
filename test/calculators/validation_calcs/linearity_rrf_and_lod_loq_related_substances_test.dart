import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/linearity_rrf_and_lod_loq_related_substances.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g3/rs_examples.dart';
import 'package:pharma_calculators/engines/rs_validation.dart';

import 'g3_test_support.dart';

void main() {
  testWidgets('LinearityRrfAndLodLoqRelatedSubstances shows the engine result for the example and resets on Clear', (t) async {
    final r = computeLinearityRrf(linearityExample());
    expect(r['ok'], true);
    await expectExampleThenClear(t, const LinearityRrfAndLodLoqRelatedSubstances(), {'Slope': '${r['reportedSlope']}', 'Intercept': '${r['reportedIntercept']}', 'r2': '${r['reportedR2']}', 'RRF': '${r['reportedRrf']}', 'LOQ (ug/mL)': '${r['reportedLoqUgMl']}'}, overall: r['overallStatus'] as String?);
  });
}
