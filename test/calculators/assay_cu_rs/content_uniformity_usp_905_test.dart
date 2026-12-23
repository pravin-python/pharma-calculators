import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/common.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/content_uniformity_usp_905.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/uniformity_screen.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/wire.dart';
import 'package:pharma_calculators/engines/uniformity.dart';
import 'package:pharma_calculators/ui/ui.dart';

import 'pump.dart';

AcceptanceSummary _engine() {
  const std = WorkingStandard(potency: 99.6, molWt1: 1, molWt2: 1, stdWt1: 25.12, stdDil1: 100, stdVol2: 5, stdDil2: 50);
  final areas = [1240753, 1268270, 1234500, 1254512, 1277026, 1248258, 1224494, 1262016, 1270772, 1237001];
  final r = contentUniformity(UniformityInput(
    mode: UniformityMode.fullContentUniformity,
    labelClaim: 2.5,
    unitsToAnalyze: 10,
    std: std,
    stdReadings: [1250741, 1250027, 1258505, 1250784, 1249920, 1250440],
    sampleDil1: 100,
    units: [for (final a in areas) UniformityUnit(readings: [a.toDouble()])],
  ));
  return r.summary!;
}

void main() {
  testWidgets('Example gives the engine AV, Clear resets; Import button present', (t) async {
    await pumpScreen(t, const ContentUniformityUsp905());
    expect(find.text('Import'), findsOneWidget);
    expect(find.textContaining('Enter all 10 unit results'), findsOneWidget);

    await tapButton(t, 'Example');
    final s = _engine();
    expect(find.text(s.av.toStringAsFixed(3)), findsOneWidget);
    expect(find.text(s.mean.toStringAsFixed(2)), findsWidgets); // mean and M can coincide
    expect(find.text(s.passed ? 'Pass' : 'Fail'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.textContaining('Enter all 10 unit results'), findsOneWidget);
  });

  test('import maps standards to standard areas and samples to unit areas', () {
    final wire = Wire({'stdAreas': ['', '', ''], 'readings': ['', '', '']});
    final r = ImportResult(kind: 'injections', injections: [
      ImportInjection(name: 'Std_1', area: 100, role: 'standard'),
      ImportInjection(name: 'Std_2', area: 101.5, role: 'standard'),
      ImportInjection(name: 'S1', area: 50, role: 'sample'),
    ]);
    expect(applyUniformityImport(wire, r, 3), 3);
    expect(wire.list('stdAreas'), ['100', '101.5']);
    expect(wire.list('readings'), ['50', '', '']);
    expect(areaText(ImportInjection(name: 'x')), '');
  });
}
