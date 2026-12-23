import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/acceptance_value_by_weight_variation.dart';
import 'package:pharma_calculators/engines/uniformity.dart';

import 'pump.dart';

void main() {
  testWidgets('Example gives the engine AV from weights, Clear resets', (t) async {
    await pumpScreen(t, const AcceptanceValueByWeightVariation());
    await tapButton(t, 'Example');
    const weights = [101.3, 100.9, 99.2, 99.9, 100.5, 100.7, 100.8, 100.7, 99.3, 99.9];
    final r = contentUniformity(UniformityInput(
      mode: UniformityMode.weightVariation,
      labelClaim: 2.5,
      unitsToAnalyze: 10,
      compositeAssay: 100,
      units: [for (final w in weights) UniformityUnit(weight: w)],
    ));
    final s = r.summary!;
    expect(find.text(s.av.toStringAsFixed(3)), findsOneWidget);
    expect(find.text(s.passed ? 'Pass' : 'Fail'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.textContaining('Enter all 10 unit results'), findsOneWidget);
  });
}
