import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/solution_stability.dart';
import 'package:pharma_calculators/engines/stability.dart';

import 'pump_screen.dart';

StabilitySideInput _side(String label, List<String> areas) => StabilitySideInput(
      label: label,
      diffLimit: '2',
      dp: '1',
      rows: [
        for (final (i, a) in areas.indexed) StabilityRowInput(dateTime: const ['2026-01-10 09:00', '2026-01-10 15:00', '2026-01-10 21:00', '2026-01-11 09:00', '2026-01-11 21:00', '2026-01-12 09:00'][i], elapsed: '', area: a),
      ],
    );

void main() {
  testWidgets('Example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const SolutionStabilityScreen());
    expect(find.text(msgNoData), findsOneWidget);

    await tapButton(t, 'Example');
    final r = solutionStability(_side('Standard solution', exampleStandardAreas), _side('Sample solution', exampleSampleAreas));
    expect(r.ok, isTrue);
    expect(find.text('Overall compliance'), findsOneWidget);
    expect(find.text(r.overallStatus!), findsWidgets);
    expect(find.text(r.standard!.reportedStableUpTo!), findsWidgets);
    expect(find.text(r.sample!.reportedStableUpTo!), findsWidgets);

    await tapButton(t, 'Clear');
    expect(find.text(msgNoData), findsOneWidget);
    expect(find.text('Overall compliance'), findsNothing);
  });
}
