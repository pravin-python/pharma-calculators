import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/ich/ich_q3d_elemental_impurities.dart';
import 'package:pharma_calculators/engines/ich_q3d.dart';

import '../pump.dart';

void main() {
  testWidgets('Example gives PDE / dose limits for the oral elements; Clear resets', (t) async {
    await pumpScreen(t, const IchQ3dScreen());
    expect(find.text('Select at least one element.'), findsNothing);
    expect(find.text('Please enter a valid daily dose > 0'), findsOneWidget);
    await tapText(t, 'Example');
    final r = calcQ3d(Q3dInput(option: 'option2a', route: 'oral', dose: q3dExampleDose, elements: q3dRequired['oral']!));
    expect(r.ok, isTrue);
    for (final x in r.results) {
      expect(find.text(sig(x.limit)), findsWidgets, reason: x.element);
    }
    await tapText(t, 'Clear');
    expect(find.text('Please enter a valid daily dose > 0'), findsOneWidget);
  });

  testWidgets('Option 3 compares measured values with the limits', (t) async {
    await pumpScreen(t, const IchQ3dScreen());
    await tapText(t, 'Option 3');
    await tapText(t, 'Example');
    final r = calcQ3d(Q3dInput(option: 'option3', route: 'oral', dose: q3dExampleDose, elements: q3dRequired['oral']!, measured: q3dExampleMeasured));
    expect(find.text('${r.failed}'), findsWidgets);
    for (final x in r.results) {
      expect(find.text(sig(x.intake)), findsWidgets, reason: x.element);
    }
  });
}
