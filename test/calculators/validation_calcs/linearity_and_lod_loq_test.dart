import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/linearity_and_lod_loq.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g1/format.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g1/lod_loq_calc.dart';

import 'pump_screen.dart';

void main() {
  test('LOD / LOQ follow 3.3 and 10 sigma / S (hand-worked line)', () {
    final out = computeLodLoq([1, 2, 3, 4, 5], [2.1, 3.9, 6.2, 7.8, 10.1], SigmaBasis.residualSd);
    final r = out.result!;
    expect(r.slope, closeTo(1.99, 1e-9));
    expect(r.intercept, closeTo(0.05, 1e-9));
    expect(r.syx, closeTo(0.188856, 1e-5));
    expect(r.lod, closeTo(0.313, 1e-3));
    expect(r.loq, closeTo(0.949, 1e-3));
    final se = computeLodLoq([1, 2, 3, 4, 5], [2.1, 3.9, 6.2, 7.8, 10.1], SigmaBasis.interceptSe).result!;
    expect(se.sigma, closeTo(r.syx * 1.0488088, 1e-5)); // sqrt(1/5 + 9/10)
  });

  test('too few levels and a flat line are reported', () {
    expect(computeLodLoq([1, 2], [1, 2], SigmaBasis.residualSd).error, msgTooFewLevels);
    expect(computeLodLoq([1, 2, 3], [5, 4, 3], SigmaBasis.residualSd).error, msgBadSlope);
  });

  testWidgets('Example shows the limits, Clear resets', (t) async {
    await pumpScreen(t, const LinearityAndLodLoqScreen());
    const hint = 'Enter the calibration levels to see the regression and the limits.';
    expect(find.text(hint), findsOneWidget);

    await tapButton(t, 'Example');
    final r = computeLodLoq(
      [for (final l in lodLoqExampleLevels) double.parse(l[0])],
      [for (final l in lodLoqExampleLevels) (double.parse(l[1]) + double.parse(l[2])) / 2],
      SigmaBasis.residualSd,
    ).result!;
    expect(find.text(fmt(r.lod, 4)), findsOneWidget);
    expect(find.text(fmt(r.loq, 4)), findsOneWidget);
    expect(find.text(fmt(r.slope, 4)), findsOneWidget);
    expect(find.text(fmt(r.r, 5)), findsWidgets);
    expect(find.text('LOD (% of test)'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.text(hint), findsOneWidget);
    expect(find.text(fmt(r.lod, 4)), findsNothing);
  });
}
