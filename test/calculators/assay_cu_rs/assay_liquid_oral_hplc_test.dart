import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/assay_liquid_oral_hplc.dart';
import 'package:pharma_calculators/engines/assay_hplc.dart';

import 'pump.dart';

void main() {
  testWidgets('Example shows the engine result, Clear resets, no Import button', (t) async {
    await pumpScreen(t, const AssayLiquidOralHplc());
    expect(find.text('Import'), findsNothing);
    expect(find.textContaining('Standard potency and molecular weights'), findsOneWidget);

    await tapButton(t, 'Example');
    final res = liquidAssayHplc({
      'potency': '99.5', 'mwBase': '1', 'mwSalt': '1', 'stdWt': '25.0', 'stdDil1': '50', 'stdMl2': '5', 'stdDil2': '50',
      'stdAreas': ['1245000', '1246200', '1244100', '1245800', '1244900', '1245400'], 'bktAreas': ['1246800', '1243900', '', ''],
      'limitNlt': '90', 'limitNmt': '110',
      'samples': [
        {'label': 'Sample 1 (Initial)', 'labelClaim': '100', 'perVolume': '5', 'wtPerMl': '1.15', 'sampleWt': '2.8750', 'sampleDil1': '100', 'sampleMl2': '5', 'sampleDil2': '50', 'area1': '1248000', 'area2': '1250000', 'dpReported': '1'},
        {'label': 'Sample 2', 'labelClaim': '100', 'perVolume': '5', 'wtPerMl': '1.15', 'sampleWt': '2.8800', 'sampleDil1': '100', 'sampleMl2': '5', 'sampleDil2': '50', 'area1': '1238000', 'area2': '1240500', 'dpReported': '1'},
      ],
    });
    final s0 = (res['samples'] as List)[0] as Map;
    expect(res['overallStatus'], 'Complies');
    expect(find.text('${s0['reportedAssay']} %'), findsOneWidget);
    expect(find.text((s0['volTakenMl'] as double).toStringAsFixed(4)), findsOneWidget);
    expect(find.textContaining('Complies.'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.textContaining('Complies.'), findsNothing);
    expect(find.textContaining('Standard potency and molecular weights'), findsOneWidget);
  });
}
