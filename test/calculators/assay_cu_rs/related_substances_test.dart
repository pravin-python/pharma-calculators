import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/related_substances.dart';
import 'package:pharma_calculators/engines/related_substances.dart';

import 'pump.dart';

void main() {
  testWidgets('Example shows the engine result, Clear resets', (t) async {
    await pumpScreen(t, const RelatedSubstances());
    await tapButton(t, 'Example');
    // The example: 25 mg std at 99.5 %, 50 / 5 / 50 dilutions, areas 100 / 200 against a mean of 1000.
    final r = computeRelatedSubstances({
      'std': {'wt': '25', 'dil1': '50', 'ml1': '5', 'dil2': '50', 'potency': '99.5'},
      'injections': 6,
      'stdReadings': ['1000', '1010', '990', '1005', '995', '1000'],
      'factorType': 'RRF',
      'known': [
        {'factor': '1.2', 'lod': '0.01', 'loq': '0.03'},
        {'factor': '0.8', 'lod': '0.01', 'loq': '0.03'},
      ],
      'unknown': {'factor': '1', 'lod': '0.01', 'loq': '0.03'},
      'nKnown': 2,
      'nUnknown': 3,
      'sampleDil1': '50',
      'sampleMl': '5',
      'sampleDil2': '50',
      'samples': [
        {'sampleWt': '500', 'avgWt': '500', 'labelClaim': '250', 'knownAreas': ['100', '200'], 'unknownAreas': ['50', '20', '3']},
      ],
    });
    final s = (r['samples'] as List).first as Map<String, dynamic>;
    expect((s['known'] as List).first, '0.829');
    expect(find.text('0.829'), findsOneWidget);
    expect(find.text('2.488'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.text('0.829'), findsNothing);
  });
}
