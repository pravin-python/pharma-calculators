import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/recovery_dissolution_liquid_spike.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g2/examples.dart';
import 'package:pharma_calculators/engines/assay_validation.dart';

import 'helpers.dart';

void main() {
  testWidgets('Example shows the engine result, Clear resets', (t) async {
    await pumpScreen(t, const RecoveryDissolutionLiquidSpike());
    expect(find.text('Enter the standard, the sample details and the injections to see the result.'), findsOneWidget);

    await tapButton(t, 'Example');
    final r = dissolutionRecoveryLiquid(dissolutionLiquidExample());
    expect(r['overallMean'], isNotNull);
    expect(find.text(r['reportedMean'] as String), findsWidgets);
    expect(find.text(r['reportedRsd'] as String), findsWidgets);
    expect(find.text('Stock solutions'), findsOneWidget);
    for (final l in r['levels'] as List) {
      expect(find.text((l as Map)['reportedMean'] as String), findsWidgets);
    }

    await tapButton(t, 'Clear');
    expect(find.text('Enter the standard, the sample details and the injections to see the result.'), findsOneWidget);
    expect(find.text('Stock solutions'), findsNothing);
    // Defaults only: salt factors 1, decimals 1 / 2, every level on stock 1.
    expect(fieldTexts(t).where((x) => x.isNotEmpty).toSet(), {'1', '2'});
  });
}
