import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/sample_solution_stability_related_substances.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g3/rs_examples.dart';
import 'package:pharma_calculators/engines/rs_validation.dart';

import 'g3_test_support.dart';

void main() {
  testWidgets('SampleSolutionStabilityRelatedSubstances shows the engine result for the example and resets on Clear', (t) async {
    final r = computeSampleStability(sampleStabilityExample());
    expect(r['ok'], true);
    await expectExampleThenClear(t, const SampleSolutionStabilityRelatedSubstances(), {'Stable up to (h)': '${r['reportedStableUpTo']}', 'Highest |diff|': '${r['reportedHighestDiff']}', 'Highest %RSD': '${r['reportedHighestRsd']}'}, overall: r['overallStatus'] as String?);
  });
  testWidgets('has no import', (t) async {
    await pumpScreen(t, const SampleSolutionStabilityRelatedSubstances());
    expect(find.text('Import standards'), findsNothing);
  });
}
