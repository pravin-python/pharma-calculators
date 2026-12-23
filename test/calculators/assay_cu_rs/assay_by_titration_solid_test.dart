import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/assay_by_titration_solid.dart';
import 'package:pharma_calculators/engines/titration.dart';

import 'pump.dart';

void main() {
  testWidgets('Example shows the engine result, Clear resets', (t) async {
    await pumpScreen(t, const AssayByTitrationSolid());
    expect(fieldTexts(t).every((x) => x.isEmpty || x == '2'), isTrue);

    await tapButton(t, 'Example');
    final res = titrationAssay(0.1012, 0.1, [
      const TitrationBatch(factor: 4.004, blank: 0.05, samples: [TitrationSample(wt: 25.12, reading: 6.28), TitrationSample(wt: 24.98, reading: 6.24)]),
    ]).single;
    expect(res.avg, isNotEmpty);
    expect(find.text('${res.results[0]} %'), findsOneWidget);
    expect(find.text('${res.results[1]} %'), findsOneWidget);
    expect(find.text(res.avg), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.text('${res.results[0]} %'), findsNothing);
    expect(find.text('Average % Assay: -'), findsOneWidget);
  });
}
