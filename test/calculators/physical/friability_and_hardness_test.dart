import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/physical/friability_and_hardness.dart';
import 'package:pharma_calculators/engines/weighing.dart';

import '../pump.dart';

void main() {
  testWidgets('friability example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const FriabilityAndHardnessScreen());
    await tapText(t, 'Example');
    final r = friability(6.512, 6.489, 1.0);
    expect(find.text(r.result!.toStringAsFixed(3)), findsOneWidget);
    expect(find.text(r.loss!.toStringAsFixed(4)), findsOneWidget);
    expect(find.text('Pass'), findsOneWidget);
    await tapText(t, 'Clear');
    expect(find.textContaining('Enter a positive initial weight'), findsOneWidget);
  });

  testWidgets('hardness example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const FriabilityAndHardnessScreen());
    await tapText(t, 'Hardness');
    await tapText(t, 'Example');
    final h = hardness([52, 55, 48, 51, 54, 50]);
    expect(find.text(h.mean!.toStringAsFixed(2)), findsOneWidget);
    expect(find.text(h.sd!.toStringAsFixed(2)), findsOneWidget);
    await tapText(t, 'Clear');
    expect(find.textContaining('Enter at least one hardness reading'), findsOneWidget);
  });
}
