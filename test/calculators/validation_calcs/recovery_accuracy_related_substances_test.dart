import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/recovery_accuracy_related_substances.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g3/rs_examples.dart';
import 'package:pharma_calculators/engines/rs_validation.dart';

import 'g3_test_support.dart';

void main() {
  testWidgets('RecoveryAccuracyRelatedSubstances shows the engine result for the example and resets on Clear', (t) async {
    final r = computeRecovery(recoveryExample());
    expect(r['ok'], true);
    await expectExampleThenClear(t, const RecoveryAccuracyRelatedSubstances(), {'Mean recovery': '${r['reportedOverallMean']}'}, overall: r['overallStatus'] as String?);
  });
  testWidgets('offers the standards import', (t) async {
    await pumpScreen(t, const RecoveryAccuracyRelatedSubstances());
    expect(find.text('Import standards'), findsOneWidget);
  });
}
