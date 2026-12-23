import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/utilities/solution_preparation.dart';
import 'package:pharma_calculators/engines/solutions.dart';

import '../pump.dart';

void main() {
  testWidgets('example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const SolutionPreparationScreen());
    expect(find.text('Enter the molarity, volume and molecular weight.'), findsOneWidget);
    await tapText(t, 'Example');
    final p = prepareSolution('Sodium Hydroxide', 0.1, 40.00, 1000);
    final s = standardizeSolution(purity: 99.95, blank: 0.05, factor: 204.22, mass: [204.3, 203.8, 204.9], vol: [10.02, 9.99, 10.05]);
    expect(find.text(p.wt!), findsOneWidget);
    expect(find.text(p.suggestion!), findsOneWidget);
    expect(find.text(s.avg), findsOneWidget);
    expect(find.text(s.rsd), findsOneWidget);
    await tapText(t, 'Clear');
    expect(find.text('Enter the molarity, volume and molecular weight.'), findsOneWidget);
    expect(find.text(s.avg), findsNothing);
  });
}
