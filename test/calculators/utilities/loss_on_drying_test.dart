import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/utilities/loss_on_drying.dart';
import 'package:pharma_calculators/engines/weighing.dart';

import '../pump.dart';

void main() {
  testWidgets('example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const LossOnDryingScreen());
    expect(find.text('Enter the three weighings to see the result.'), findsOneWidget);
    await tapText(t, 'Example');
    final r = lossOnDrying(24.512, 25.512, 25.482);
    expect(find.text(fmt(r.result, 3)), findsOneWidget);
    expect(find.text('${fmt(r.loss, 4)} g'), findsOneWidget);
    await tapText(t, 'Clear');
    expect(find.text('Enter the three weighings to see the result.'), findsOneWidget);
  });
}
