import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/recovery_assay_solid_spike.dart';
import 'package:pharma_calculators/engines/assay_validation.dart';

import 'pump_screen.dart';

void main() {
  testWidgets('Example matches the engine at every level, Clear resets', (t) async {
    await pumpScreen(t, const RecoveryAssaySolidSpikeScreen());
    const hint = 'Enter the standard, the sample details and the injections to see the result.';
    expect(find.text(hint), findsOneWidget);

    await tapButton(t, 'Example');
    final r = assayRecoverySolid(recoveryAssaySolidExample);
    expect(find.text(r['reportedMean'] as String), findsWidgets);
    expect(find.text(r['reportedRsd'] as String), findsWidgets);
    for (final l in (r['levels'] as List).cast<Map>()) {
      expect(find.text('Level ${l['label']}'), findsOneWidget);
      expect(find.text(l['reportedMean'] as String), findsWidgets);
    }

    await tapButton(t, 'Clear');
    expect(find.text(hint), findsOneWidget);
    expect(find.text(r['reportedMean'] as String), findsNothing);
  });
}
