import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/utilities/residue_on_ignition.dart';
import 'package:pharma_calculators/engines/weighing.dart';

import '../pump.dart';

void main() {
  testWidgets('example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const ResidueOnIgnitionScreen());
    await tapText(t, 'Example');
    final r = residueOnIgnition(24.512, 25.512, 24.5132);
    expect(find.text(fmt(r.result, 3)), findsOneWidget);
    expect(find.text('${fmt(r.residue, 4)} g'), findsOneWidget);
    await tapText(t, 'Clear');
    expect(find.text('Enter the three weighings to see the result.'), findsOneWidget);
  });
}
