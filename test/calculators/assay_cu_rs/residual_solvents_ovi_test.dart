import 'package:flutter_test/flutter_test.dart';
import 'package:labquants/calculators/assay_cu_rs/ovi_calc.dart';
import 'package:labquants/calculators/assay_cu_rs/residual_solvents_ovi.dart';

import 'pump.dart';

Map<String, String> _r(String s, String c, List<String> a, String x, [String l = '']) => {'solvent': s, 'stdConc': c, 'a1': a[0], 'a2': a[1], 'a3': a[2], 'sampleArea': x, 'limit': l};

void main() {
  test('ppm from the mean standard area, ICH Q3C limit by name', () {
    final r = computeOvi(sampleWt: '500', dilution: '5', rsdLimit: '10', rows: [_r('methanol', '30', ['100', '100', '100'], '200')]);
    expect(r.rows.single.ppm, closeTo(200 / 100 * 30 * 5 / 0.5, 1e-9));
    expect(r.rows.single.limit, 3000);
    expect(r.overallStatus, 'Complies');
    final over = computeOvi(sampleWt: '500', dilution: '5', rsdLimit: '10', rows: [_r('Methanol', '30', ['100', '100', '100'], '200', '100')]);
    expect(over.rows.single.limit, 100);
    expect(over.overallStatus, 'Does Not Comply');
  });

  testWidgets('Example gives the calculated ppm, Clear resets', (t) async {
    await pumpScreen(t, const ResidualSolventsOvi());
    await tapButton(t, 'Example');
    final res = computeOvi(sampleWt: '500', dilution: '5', rsdLimit: '10', rows: [
      _r('Methanol', '30', ['12010', '11950', '12040'], '14400'),
      _r('Ethanol', '250', ['45120', '45300', '45010'], '1830'),
      _r('Dichloromethane', '30', ['8200', '8150', '8240'], '1100'),
    ]);
    for (final row in res.rows) {
      expect(row.ppm, isNotNull);
      expect(find.text(row.ppm!.toStringAsFixed(1)), findsOneWidget);
    }
    expect(find.textContaining(res.overallStatus == 'Complies' ? 'Complies.' : 'Does not comply.'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.text(res.rows.first.ppm!.toStringAsFixed(1)), findsNothing);
    expect(find.textContaining('Complies.'), findsNothing);
  });
}
