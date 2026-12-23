import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/dissolution/f1_and_f2_calculation.dart';
import 'package:pharma_calculators/calculators/dissolution/f1f2_calc.dart';
import 'package:pharma_calculators/calculators/dissolution/f1f2_sample_data.dart';
import 'package:pharma_calculators/engines/f1f2.dart';

import '../pump.dart';

void main() {
  test('identical profiles: f1 = 0, f2 = 100', () {
    final rows = f1f2Sample(12);
    for (final r in rows) {
      r.test = List.of(r.ref);
    }
    final r = computeF1F2(rows: rows);
    expect(r.ok, isTrue);
    expect(r.f1, 0);
    expect(r.f2, closeTo(100, 1e-9));
  });

  test('the screen logic is the f1f2 service engine on the per-point means and RSDs', () {
    final rows = f1f2Sample(12);
    final r = computeF1F2(rows: rows, mode: 'ema');
    final server = computeF1F2Server(f1f2Request(rows, mode: 'ema', hours: false));
    expect(r.guideline, 'EMA');
    expect(r.f1, server['f1']);
    expect(r.f2, server['f2']);
    expect(r.checks.length, (server['compliance'] as List).length);
  });

  testWidgets('Example shows the engine f1 / f2; Reset clears', (t) async {
    await pumpScreen(t, const F1F2Screen());
    await tapText(t, 'Example');
    final r = computeF1F2(rows: f1f2Sample(12));
    expect(r.ok, isTrue);
    expect(find.text(fmt(r.f2!)), findsOneWidget);
    expect(find.text(fmt(r.f1!)), findsOneWidget);
    expect(find.text('Pass'), findsNWidgets(2));

    await tapText(t, '6-unit example');
    final six = computeF1F2(rows: f1f2Sample(6));
    expect(find.text(fmt(six.f2!)), findsOneWidget);

    await tapText(t, 'Reset');
    expect(find.text('Time points compared'), findsOneWidget);
    expect(find.text(fmt(six.f2!)), findsNothing);
  });
}
