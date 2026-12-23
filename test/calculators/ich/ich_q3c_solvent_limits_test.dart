import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/ich/ich_q3c_solvent_limits.dart';
import 'package:pharma_calculators/engines/ich_q3c.dart';

import '../pump.dart';

void main() {
  testWidgets('Example runs the ingredient summation; Clear resets', (t) async {
    await pumpScreen(t, const IchQ3cScreen());
    expect(find.text(msgDose), findsOneWidget);
    await tapText(t, 'Example');

    final r = calcQ3c(Q3cInput(
      dose: q3cExampleDose,
      option: 'option2b',
      unit: 'g',
      solvents: q3cExampleSolvents,
      components: [for (final c in q3cExampleComponents()) Q3cComponentInput(name: c.name, raw: c.weight, concs: c.levels)],
    ));
    expect(r.ok, isTrue);
    expect(find.text('${r.passed}'), findsWidgets);
    expect(find.text('${r.failed}'), findsWidgets);
    for (final x in r.results) {
      expect(find.text(sig(x.actual)), findsWidgets, reason: x.solvent.name);
      expect(find.text(sig(x.limit)), findsWidgets, reason: x.solvent.name);
    }
    await tapText(t, 'Clear');
    expect(find.text(msgDose), findsOneWidget);
  });

  testWidgets('Option 1 shows the fixed table limits for the picked solvents', (t) async {
    await pumpScreen(t, const IchQ3cScreen());
    await tapText(t, 'Option 1 - fixed limits');
    await tapText(t, 'Select shown');
    final r = calcQ3c(Q3cInput(dose: '10', option: 'option1', unit: 'g', solvents: [for (final s in q3cSolvents) s.name]));
    expect(r.results.length, q3cSolvents.length);
    expect(find.text('${q3cSolvents.length}'), findsWidgets);
  });
}
