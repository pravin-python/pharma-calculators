import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/loq_precision_related_substances.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g3/rs_examples.dart';
import 'package:pharma_calculators/engines/rs_validation.dart';

import 'g3_test_support.dart';

void main() {
  testWidgets('LoqPrecisionRelatedSubstances shows the engine result for the example and resets on Clear', (t) async {
    final r = computeLoqPrecision(loqPrecisionExample());
    expect(r['ok'], true);
    await expectExampleThenClear(t, const LoqPrecisionRelatedSubstances(), {'Highest %RSD': '${r['reportedHighestRsd']}'}, overall: r['overallStatus'] as String?);
  });
}
