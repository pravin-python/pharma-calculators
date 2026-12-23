import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/liquid_assay_by_titration.dart';
import 'package:pharma_calculators/engines/liquid_titration.dart';

import 'pump.dart';

LiquidTitrationResult _engine(TitrationMethod m, double blank, List<double> readings) => liquidTitration(LiquidTitrationInput(
      method: m, blank: blank, factor: 2.916, dilution: 200, mlTaken: 5, theoM: 0.05, actualM: 0.05, sampleWt: 5.7, density: 1.14, lc: 400, claimVol: 5, readings: readings));

void main() {
  testWidgets('direct and back titration: Example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const LiquidAssayByTitration());
    expect(find.textContaining('Awaiting readings'), findsOneWidget);

    await tapButton(t, 'Example');
    final direct = _engine(TitrationMethod.directTitration, 0, [3.90, 3.95, 3.92]);
    expect(direct.avg, greaterThan(0));
    expect(find.textContaining('Average % assay ${direct.avg.toStringAsFixed(2)}'), findsOneWidget);
    expect(find.text(direct.sets[0].pct.toStringAsFixed(2)), findsWidgets);

    await tapButton(t, 'Back titration');
    await tapButton(t, 'Example');
    final back = _engine(TitrationMethod.backTitration, 24.70, [20.80, 20.75, 20.78]);
    expect(find.textContaining('Average % assay ${back.avg.toStringAsFixed(2)}'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.textContaining('Awaiting readings'), findsOneWidget);
  });
}
