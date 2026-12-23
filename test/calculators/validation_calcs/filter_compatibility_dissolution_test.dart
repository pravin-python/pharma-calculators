import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_calcs/filter_compatibility_dissolution.dart';
import 'package:pharma_calculators/calculators/validation_calcs/shared_g2/examples.dart';
import 'package:pharma_calculators/engines/filter_compat.dart';

import 'helpers.dart';

void main() {
  testWidgets('Example shows the engine result, Clear resets', (t) async {
    await pumpScreen(t, const FilterCompatibilityDissolution());
    expect(find.text('Enter the limits and the areas to see the conclusion.'), findsOneWidget);

    await tapButton(t, 'Example');
    final r = computeFilterDissolution(filterDissolutionExample());
    expect(r['conclusion'], isNotNull);
    expect(find.text(r['conclusion'] as String), findsOneWidget);
    for (final f in r['filters'] as List) {
      expect(find.text((f as Map)['reportedDiff'] as String), findsWidgets);
    }
    expect(find.textContaining('Centrifuged mean ${(r['centMeanDissolved'] as double).toStringAsFixed(2)} %'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.text('Enter the limits and the areas to see the conclusion.'), findsOneWidget);
    expect(find.text(r['conclusion'] as String), findsNothing);
    final left = fieldTexts(t).where((x) => x.isNotEmpty).toSet();
    expect(left, containsAll(['2.0', '2', '1']));
    expect(left.contains('66380'), isFalse);
  });
}
