import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/method_precision_liquid_assay_by_back_titration.dart';
import 'package:pharma_calculators/calculators/validation_calcs/method_precision_liquid_assay_by_titration.dart';
import 'package:pharma_calculators/engines/liquid_titration.dart';

import 'helpers.dart';

LiquidTitrationResult _run(TitrationMethod m, double blank, List<double> readings) => liquidTitration(LiquidTitrationInput(
      method: m,
      blank: blank,
      factor: 2.916,
      dilution: 200,
      mlTaken: 5,
      theoM: 0.05,
      actualM: 0.05,
      sampleWt: 5.7,
      density: 1.14,
      lc: 400,
      claimVol: 5,
      readings: readings,
    ));

void main() {
  testWidgets('Direct titration: Example shows the engine result, Clear resets', (t) async {
    await pumpScreen(t, const MethodPrecisionLiquidAssayByTitration());
    expect(find.text('Awaiting readings'), findsOneWidget);

    await tapButton(t, 'Example');
    final r = _run(TitrationMethod.directTitration, 0, [3.90, 3.95, 3.92, 3.88, 3.94, 3.91]);
    expect(r.avg, greaterThan(0));
    expect(find.text(r.avg.toStringAsFixed(2)), findsOneWidget);
    expect(find.text(r.rsd.toStringAsFixed(2)), findsOneWidget);
    for (final s in r.sets) {
      expect(find.text(s.pct.toStringAsFixed(2)), findsWidgets);
    }

    await tapButton(t, 'Clear');
    expect(find.text('Awaiting readings'), findsOneWidget);
    expect(fieldTexts(t).every((x) => x.isEmpty), isTrue);
  });

  testWidgets('Back titration reads Blank - B.R.', (t) async {
    await pumpScreen(t, const MethodPrecisionLiquidAssayByBackTitration());
    await tapButton(t, 'Example');
    final r = _run(TitrationMethod.backTitration, 24.70, [20.80, 20.75, 20.78, 20.82, 20.77, 20.79]);
    expect(r.avg, greaterThan(0));
    expect(find.text(r.avg.toStringAsFixed(2)), findsOneWidget);
    expect(find.textContaining('dV = Blank - B.R.'), findsWidgets);

    await tapButton(t, 'Clear');
    expect(find.text('Awaiting readings'), findsOneWidget);
  });
}
