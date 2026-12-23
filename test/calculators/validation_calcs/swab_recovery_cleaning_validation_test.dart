import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g2/examples.dart';
import 'package:pharma_calculators/calculators/validation_calcs/swab_recovery_cleaning_validation.dart';
import 'package:pharma_calculators/engines/swab_recovery.dart';

import 'helpers.dart';

void main() {
  testWidgets('Example shows the engine result, Clear resets', (t) async {
    await pumpScreen(t, const SwabRecoveryCleaningValidation());
    expect(find.textContaining('Enter a positive Standard Potency'), findsOneWidget);

    await tapButton(t, 'Example');
    final r = computeSwabRecovery(swabExample());
    expect(r['ok'], isTrue);
    expect(find.text(r['reportedMean'] as String), findsWidgets);
    expect(find.text(r['reportedRsd'] as String), findsWidgets);
    for (final p in r['samples'] as List) {
      expect(find.text(((p as Map)['recoveryPct'] as double).toStringAsFixed(2)), findsWidgets);
    }
    expect(find.textContaining('Complies.'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.textContaining('Enter a positive Standard Potency'), findsOneWidget);
    expect(find.textContaining('Complies.'), findsNothing);
    expect(fieldTexts(t).contains('841500'), isFalse);
    expect(fieldTexts(t).contains('80'), isTrue);
  });
}
