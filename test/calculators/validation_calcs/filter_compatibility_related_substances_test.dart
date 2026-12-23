import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/filter_compatibility_related_substances.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g2/examples.dart';
import 'package:pharma_calculators/engines/filter_compat.dart';

import 'helpers.dart';

void main() {
  testWidgets('Example shows the engine result, Clear resets', (t) async {
    await pumpScreen(t, const FilterCompatibilityRelatedSubstances());
    expect(find.text('Enter the limits and the areas to see the conclusion.'), findsOneWidget);

    await tapButton(t, 'Example');
    final r = computeFilterRs(filterRsExample());
    expect(r['conclusion'], isNotNull);
    expect(find.text(r['conclusion'] as String), findsOneWidget);
    for (final f in r['filters'] as List) {
      expect(find.text((f as Map)['reportedMaxDiff'] as String), findsWidgets);
    }
    expect(find.text('Centrifuged total ${(r['centTotal'] as double).toStringAsFixed(3)} %'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.text('Enter the limits and the areas to see the conclusion.'), findsOneWidget);
    expect(find.textContaining('Centrifuged total -'), findsOneWidget);
    expect(fieldTexts(t).contains('3064'), isFalse);
    expect(fieldTexts(t).contains('0.05'), isTrue);
  });
}
