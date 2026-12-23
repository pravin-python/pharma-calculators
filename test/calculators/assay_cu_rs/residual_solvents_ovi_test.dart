import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/residual_solvents_ovi.dart';
import 'package:pharma_calculators/engines/residual_solvents.dart';

import 'pump.dart';

void main() {
  test('ICH Q3C limit by name, any case', () {
    expect(q3cLimit(' methanol '), 3000);
    expect(q3cLimit('not a solvent'), isNull);
  });

  test('engine ppm: area / mean std x std conc x dilution / weight', () {
    final r = computeResidualSolvents({
      'theoWt': 500,
      'theoDil': 5,
      'nSolvents': 1,
      'nPreps': 1,
      'solvents': [
        {'weight': 100, 'purity': 100, 'dil1': 100, 'ml1': 0, 'dil2': 0, 'ml2': 0, 'dil3': 0, 'ml3': 0, 'dil4': 0, 'spec': 3000, 'lod': 0, 'loq': 0}
      ],
      'stdAreas': [
        {'inj': [1000, 1000], 'bkt': [1000]}
      ],
      'batches': [
        {
          'weights': [500],
          'areas': [
            [
              [300]
            ]
          ]
        }
      ],
    });
    final s = ((r['batches'] as List).single['solvents'] as List).single as Map;
    expect(s['avg'], closeTo(3000, 1e-9));
    expect(s['oos'], false);
  });

  testWidgets('Example gives the calculated ppm, Clear resets', (t) async {
    await pumpScreen(t, const ResidualSolventsOvi());
    await tapButton(t, 'Example');
    expect(find.text('Methanol'), findsWidgets);
    expect(find.textContaining('Complies.'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.textContaining('Complies.'), findsNothing);
  });
}
