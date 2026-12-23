import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/stability/regulatory_shelf_life_ich_q1e.dart';
import 'package:pharma_calculators/engines/shelf_life.dart';

import '../pump.dart';

void main() {
  testWidgets('Example shows the engine shelf life and fit; Clear resets', (t) async {
    await pumpScreen(t, const RegulatoryShelfLifeScreen());
    expect(find.textContaining('Enter a limit, at least three'), findsOneWidget);
    await tapText(t, 'Example');
    final r = computeQ1e(Q1eInput(
      limit: q1eExampleLimit,
      limitType: 'upper',
      scenario: 'accelPass',
      points: [for (final (x, y) in q1eExamplePoints) Q1ePoint(x, y)],
    ));
    expect(r.ok, isTrue);
    expect(find.text(r.capped == null ? 'Beyond range' : fmt(r.capped, 1)), findsOneWidget);
    expect(find.text(fmt(r.r2, 4)), findsOneWidget);
    expect(find.text(fmt(r.syx, 4)), findsOneWidget);
    await tapText(t, 'Clear');
    expect(find.textContaining('Enter a limit, at least three'), findsOneWidget);
  });
}
