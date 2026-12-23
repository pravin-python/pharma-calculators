import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/linearity_assay_and_dissolution.dart';
import 'package:pharma_calculators/engines/linearity_assay.dart';

import 'pump_screen.dart';

void main() {
  testWidgets('Example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const LinearityAssayAndDissolutionScreen());
    expect(find.textContaining('Enter a positive Analyte Potency'), findsOneWidget);

    await tapButton(t, 'Example');
    final r = linearityAssayDiss(linearityAssayExample);
    expect(r['ok'], isTrue);
    expect(find.text(r['reportedSlope'] as String), findsOneWidget);
    expect(find.text(r['reportedR'] as String), findsWidgets);
    expect(find.text(r['reportedR2'] as String), findsWidgets);
    expect(find.text(r['reportedYIntPct'] as String), findsOneWidget);
    expect(find.text('Complies'), findsWidgets);
    expect(find.textContaining('${r['nLevels']} levels used'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.textContaining('Enter a positive Analyte Potency'), findsOneWidget);
    expect(find.text(r['reportedSlope'] as String), findsNothing);
  });
}
