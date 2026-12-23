import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/utilities/karl_fischer_water_content.dart';
import 'package:pharma_calculators/engines/karl_fischer.dart';

import '../pump.dart';

void main() {
  testWidgets('example matches the engine on both tabs, Clear resets', (t) async {
    await pumpScreen(t, const KarlFischerScreen());
    await tapText(t, 'Example');
    final s = kfStandardize(KfStandardType.sodiumTartrate, null, 2, const [KfPoint(100.2, 6.31), KfPoint(99.8, 6.28), KfPoint(101.0, 6.36)]);
    expect(find.text(s.meanText!), findsOneWidget);
    expect(find.text(fmt(s.sd, 4)), findsOneWidget);
    expect(find.text(fmt(s.rsd)), findsOneWidget);

    await tapText(t, 'Water content');
    final w = kfWaterContent(unit: KfSampleUnit.mg, sample: 500, titrant: 2.10, blank: 0.05, factor: double.parse(s.meanText!));
    expect(find.text(fmt(w.result, 3)), findsOneWidget);
    expect(find.text(fmt(w.net, 3)), findsOneWidget);

    await tapText(t, 'Clear');
    expect(find.textContaining('Enter a sample weight above zero'), findsOneWidget);
    await tapText(t, 'Standardization');
    expect(find.textContaining('Enter at least one replicate'), findsOneWidget);
  });
}
