import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/utilities/hplc_gradient_calculator.dart';
import 'package:pharma_calculators/engines/gradient.dart';

import '../pump.dart';

void main() {
  testWidgets('example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const HplcGradientScreen());
    await tapText(t, 'Example');
    final rows = [for (final r in exampleGradientRows()) r.toEngine()];
    final plan = gradientVolumes(rows, 20, 15) as VolumeResult;
    final at = gradientAt(rows, 8) as RatioResult;
    expect(find.text('${fmt(plan.volA)} mL'), findsOneWidget);
    expect(find.text('${fmt(plan.totalB)} mL'), findsOneWidget);
    expect(find.text('${fmt(plan.grandTotal)} mL'), findsOneWidget);
    expect(find.text(fmt(at.a)), findsWidgets);
    await tapText(t, 'Clear');
    expect(find.text('${fmt(plan.volA)} mL'), findsNothing);
    expect(find.text('Mobile phase required (', skipOffstage: false), findsNothing);
  });
}
