import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/method_precision_related_substances.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g3/rs_examples.dart';
import 'package:pharma_calculators/engines/rs_validation.dart';

import 'g3_test_support.dart';

void main() {
  testWidgets('MethodPrecisionRelatedSubstances shows the engine result for the example and resets on Clear', (t) async {
    final r = computeMethodPrecision(methodPrecisionExample());
    expect(r['ok'], true);
    await expectExampleThenClear(t, const MethodPrecisionRelatedSubstances(), {'Total mean': '${r['reportedTotalMean']}', 'Total %RSD': '${r['reportedTotalRsd']}', 'Highest |diff|': '${r['reportedHighestDiff']}', 'Highest imp %RSD': '${r['reportedHighestImpRsd']}'}, overall: r['overallStatus'] as String?);
  });
  testWidgets('offers the standards import', (t) async {
    await pumpScreen(t, const MethodPrecisionRelatedSubstances());
    expect(find.text('Import standards'), findsOneWidget);
  });
}
