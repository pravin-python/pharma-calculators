import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/stability/arrhenius_shelf_life_predictor_asap.dart';
import 'package:pharma_calculators/engines/shelf_life.dart';

import '../pump.dart';

void main() {
  testWidgets('Example predicts the engine shelf life; Clear resets', (t) async {
    await pumpScreen(t, const ArrheniusScreen());
    expect(find.text('Enter at least two points for two or more stations.'), findsOneWidget);
    await tapText(t, 'Example');
    final r = computeArrhenius(arrheniusInput(
      model: 'standard',
      order: 'zero',
      limit: arrheniusExample.limit,
      initial: arrheniusExample.initial,
      targetTemp: arrheniusExample.targetTemp,
      targetRh: arrheniusExample.targetRh,
      stations: arrheniusExampleStations(),
    ));
    final g = r.global!;
    expect(find.text(fmt(g.shelfLife, 1)), findsOneWidget);
    expect(find.text('${fmt(g.ea / 1000)} kJ/mol'), findsOneWidget);
    expect(find.text(fmt(g.r2, 4)), findsOneWidget);
    await tapText(t, 'Clear');
    expect(find.text('Enter at least two points for two or more stations.'), findsOneWidget);
  });
}
