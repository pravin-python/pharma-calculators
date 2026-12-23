import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g1/format.dart';
import 'package:pharma_calculators/calculators/validation_calcs/statistical_calculator.dart';
import 'package:pharma_calculators/engines/statistics.dart';

import 'pump_screen.dart';

void main() {
  testWidgets('Example shows the engine statistics, Clear resets', (t) async {
    await pumpScreen(t, const StatisticalCalculatorScreen());
    expect(find.text(msgNoPoints), findsOneWidget);

    await tapButton(t, 'Example');
    final r = statistics([99.1, 100.2, 98.7, 101.0, 99.8, 100.4], bkt: [100.0, 99.5], confidence: 95);
    expect(find.text(fmt(r.mean, 4)), findsWidgets);
    expect(find.text(fmt(r.sd, 4)), findsWidgets);
    expect(find.text('${fmt(r.rsd, 2)} %'), findsWidgets);
    expect(find.text(fmt(r.ci, 4)), findsOneWidget);
    expect(find.text('BKT 2'), findsWidgets);
    expect(find.text(fmt(r.bkt[1].mean, 4)), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.text(msgNoPoints), findsOneWidget);
    expect(find.text('BKT 2'), findsNothing);
  });
}
