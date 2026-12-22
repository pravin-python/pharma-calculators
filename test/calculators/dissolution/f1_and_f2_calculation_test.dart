import 'package:flutter_test/flutter_test.dart';
import 'package:labquants/calculators/common/format.dart';
import 'package:labquants/calculators/dissolution/f1_and_f2_calculation.dart';
import 'package:labquants/calculators/dissolution/f1f2_calc.dart';
import 'package:labquants/calculators/dissolution/f1f2_sample_data.dart';

import '../pump.dart';

void main() {
  test('identical profiles: f1 = 0, f2 = 100', () {
    final rows = f1f2Sample(12);
    for (final r in rows) {
      r.test = List.of(r.ref);
    }
    final r = computeF1F2(rows: rows, units: 12, guidanceLimit: '85');
    expect(r.f1, 0);
    expect(r.f2, closeTo(100, 1e-9));
  });

  testWidgets('Example shows the engine f1 / f2; 6-unit example is flagged; Reset clears', (t) async {
    await pumpScreen(t, const F1F2Screen());
    await tapText(t, 'Example');
    final r = computeF1F2(rows: f1f2Sample(12), units: 12, guidanceLimit: '85');
    expect(r.errors, isEmpty);
    expect(find.text(fmt(r.f2)), findsOneWidget);
    expect(find.text(fmt(r.f1)), findsOneWidget);
    expect(find.text('Pass'), findsNWidgets(2));

    await tapText(t, '6-unit example');
    final six = computeF1F2(rows: f1f2Sample(6), units: 6, guidanceLimit: '85');
    expect(find.text(fmt(six.f2)), findsOneWidget);
    expect(find.textContaining('Only 6 dosage units configured'), findsOneWidget);

    await tapText(t, 'Reset');
    expect(find.text('Time points compared'), findsOneWidget);
    expect(find.text(fmt(six.f2)), findsNothing);
  });
}
