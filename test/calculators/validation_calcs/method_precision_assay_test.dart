import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/method_precision_assay.dart';
import 'package:pharma_calculators/engines/assay_validation.dart';

import 'pump_screen.dart';

void main() {
  testWidgets('Example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const MethodPrecisionAssayScreen());
    const hint = 'Enter the standard, the sample details and the injections to see the result.';
    expect(find.text(hint), findsOneWidget);

    await tapButton(t, 'Example');
    final r = methodPrecision(methodPrecisionAssayExample);
    expect(find.text(hint), findsNothing);
    expect(find.text(r['reportedMean'] as String), findsOneWidget);
    expect(find.text(r['reportedRsd'] as String), findsOneWidget);
    expect(r['overallStatus'], isNotNull);
    expect(find.textContaining('RSD ${r['rsdStatus']}'), findsOneWidget);
    expect(find.text('Assay NLT'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.text(hint), findsOneWidget);
    expect(find.text(r['reportedMean'] as String), findsNothing);
  });
}
