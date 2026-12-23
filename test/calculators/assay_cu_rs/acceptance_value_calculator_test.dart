import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/acceptance_value_calculator.dart';
import 'package:pharma_calculators/engines/uniformity.dart';

import 'pump.dart';

void main() {
  testWidgets('Example gives the engine AV, no Import button, Clear resets', (t) async {
    await pumpScreen(t, const AcceptanceValueCalculator());
    expect(find.text('Import'), findsNothing);

    await tapButton(t, 'Example');
    final s = acceptanceValue([99.1, 100.2, 98.7, 101.0, 99.8, 100.4, 97.9, 102.3, 99.5, 100.6])!;
    expect(find.text(s.av.toStringAsFixed(3)), findsOneWidget);
    expect(find.text(s.sd.toStringAsFixed(3)), findsOneWidget);
    expect(find.text(s.passed ? 'Pass' : 'Fail'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.textContaining('Enter all the unit results'), findsOneWidget);
  });
}
