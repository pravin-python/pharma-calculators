import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/filter_compatibility_assay.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g1/format.dart';
import 'package:pharma_calculators/engines/filter_compat.dart';

import 'pump_screen.dart';

void main() {
  testWidgets('Example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const FilterCompatibilityAssayScreen());
    const hint = 'Enter the limit and the areas to see the conclusion.';
    expect(find.text(hint), findsOneWidget);

    await tapButton(t, 'Example');
    final r = computeFilterAssay(filterCompatAssayExample);
    expect(r['conclusion'], isNotNull);
    expect(find.text(r['conclusion'] as String), findsOneWidget);
    expect(find.text(fmt(r['centAssayPct'] as double, 2)), findsOneWidget);
    expect(find.text(fmt(r['centMeanArea'] as double, 1)), findsOneWidget);
    final first = ((r['filters'] as List).first as Map)['discards'] as List;
    expect(find.text(first.first['reportedDiff'] as String), findsWidgets);

    await tapButton(t, 'Clear');
    expect(find.text(hint), findsOneWidget);
    expect(find.text(r['conclusion'] as String), findsNothing);
  });
}
