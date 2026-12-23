import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/assay_by_hplc_uv.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/assay_hplc_data.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/wire.dart';
import 'package:pharma_calculators/engines/assay_hplc.dart';
import 'package:pharma_calculators/ui/ui.dart';

import 'pump.dart';

void main() {
  testWidgets('Example shows the engine result, Clear resets, Import button present', (t) async {
    await pumpScreen(t, const AssayByHplcUv());
    expect(find.text('Import'), findsOneWidget);
    final blank = assayHplc(blankHplc());
    expect((blank['batches'] as List).first['average'], 0);

    await tapButton(t, 'Example');
    final res = assayHplc(exampleHplc());
    final avg = ((res['batches'] as List).first['average'] as double).toStringAsFixed(2);
    expect(find.text('$avg %'), findsOneWidget);
    expect(find.text('Pass'), findsOneWidget);
    expect(find.text((res['rsd'] as double).toStringAsFixed(2)), findsWidgets);

    await tapButton(t, 'Clear');
    expect(find.text('Pass'), findsNothing);
    expect(find.text('$avg %'), findsNothing);
  });

  test('import fills standard readings and groups sample injections into preparations', () {
    final wire = Wire(blankHplc(), keep: hplcKeep);
    final r = ImportResult(kind: 'injections', injections: [
      ImportInjection(name: 'Std_1', area: 1000, role: 'standard'),
      ImportInjection(name: 'Std_2', area: 1010, role: 'standard'),
      ImportInjection(name: 'Sample_1', area: 500, role: 'sample'),
      ImportInjection(name: 'Sample_1', area: 502, role: 'sample'),
      ImportInjection(name: 'Sample_2', area: 510, role: 'sample'),
      ImportInjection(name: 'Sample_2', area: 512, role: 'sample'),
    ]);
    expect(applyAssayImport(wire, r), 6);
    expect(wire.list('stdReadings'), ['1000', '1010']);
    expect(wire.list('batches.0.preps').length, 2);
    expect(wire.list('batches.0.preps.1.readings'), ['510', '512']);
  });
}
