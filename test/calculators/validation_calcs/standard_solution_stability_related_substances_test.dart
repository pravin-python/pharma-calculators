import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/standard_solution_stability_related_substances.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g3/rs_examples.dart';
import 'package:pharma_calculators/engines/rs_validation.dart';

import 'g3_test_support.dart';

void main() {
  testWidgets('StandardSolutionStabilityRelatedSubstances shows the engine result for the example and resets on Clear', (t) async {
    final r = computeStdStability(stdStabilityExample());
    expect(r['ok'], true);
    await expectExampleThenClear(t, const StandardSolutionStabilityRelatedSubstances(), {'Stable up to (h)': '${r['reportedStableUpTo']}', 'Highest |diff|': '${r['reportedHighestDiff']}'}, overall: r['overallStatus'] as String?);
  });
}
