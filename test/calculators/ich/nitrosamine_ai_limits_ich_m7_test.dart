import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/ich/nitrosamine_ai_limits_ich_m7.dart';
import 'package:pharma_calculators/engines/nitrosamine.dart';

import '../pump.dart';

void main() {
  testWidgets('Single tab: Example gives AI / MDD; Clear resets', (t) async {
    await pumpScreen(t, const NitrosamineScreen());
    await tapText(t, 'Example');
    final s = calcSingle(singleExample.ai, singleExample.mdd)!;
    expect(find.text(sig(s.ppm)), findsOneWidget);
    expect(find.text(sig(s.ppb)), findsOneWidget);
    await tapText(t, 'Clear');
    expect(find.text('Enter an AI and an MDD greater than zero.'), findsOneWidget);
  });

  testWidgets('Multiple tab: potent-AI approach', (t) async {
    await pumpScreen(t, const NitrosamineScreen());
    await tapText(t, 'Multiple nitrosamines');
    await tapText(t, 'Example');
    final r = calcMulti(0, '400', [
      MultiRowInput(name: 'NDMA', fullName: '', ai: 96, extra: ''),
      MultiRowInput(name: 'NDEA', fullName: '', ai: 26.5, extra: ''),
      MultiRowInput(name: 'NMBA', fullName: '', ai: 96, extra: ''),
    ]) as MultiPotentResult;
    expect(find.text(sig(r.limitPpm)), findsOneWidget);
    await tapText(t, 'Clear');
    expect(find.textContaining('Enter an MDD and at least two'), findsOneWidget);
  });

  testWidgets('Longer-term tab: multiplier and cap', (t) async {
    await pumpScreen(t, const NitrosamineScreen());
    await tapText(t, 'Longer-term limit');
    await tapText(t, 'Example');
    final l = calcLtl(ltlExample.ai, ltlExample.mdd, ltlMoreThan12Months, ltlExceptionNone)!;
    expect(find.text(sig(l.rawInterim)), findsWidgets);
    expect(find.text('${sig(l.limitPpm)} / ${sig(l.limitPpb)}'), findsOneWidget);
    await tapText(t, 'Clear');
    expect(find.text('Enter an AI greater than zero.'), findsOneWidget);
  });
}
