import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/ich/ich_q3a_b_impurity_limits.dart';
import 'package:pharma_calculators/calculators/ich/q3ab_limits.dart';

import '../pump.dart';

void main() {
  test('thresholds follow ICH Q3A / Q3B(R2) by dose band', () {
    final l = q3abLimits(500)!;
    expect(l.substance.reporting.value, 0.05);
    expect(l.substance.identification.value, 0.10);
    expect(l.substance.qualification.value, closeTo(0.15, 1e-12));
    expect(l.product.reporting.value, 0.10);
    expect(l.product.identification.value, 0.2);
    expect(l.product.qualification.value, 0.2);
    final big = q3abLimits(3000)!;
    expect((big.substance.reporting.value, big.product.reporting.value, big.product.identification.value), (0.03, 0.05, 0.10));
    expect(q3abLimits(0.5)!.product.identification.value, closeTo(1.0, 1e-12));
    expect(q3abLimits(0), isNull);
  });

  testWidgets('Example loads a 500 mg dose and its limits; Clear restores 1000 mg', (t) async {
    await pumpScreen(t, const IchQ3abScreen());
    final l1000 = q3abLimits(1000)!;
    expect(find.text('${sig(l1000.product.qualification.value)} %'), findsWidgets);
    await tapText(t, 'Example');
    final l = q3abLimits(500)!;
    expect(find.text('${sig(l.substance.qualification.value)} %'), findsWidgets);
    expect(find.text('${sig(l.product.identification.value)} %'), findsWidgets);
    expect(find.widgetWithText(TextField, '500'), findsOneWidget);
    await tapText(t, 'Reset Worksheet');
    expect(find.widgetWithText(TextField, defaultDailyDose), findsOneWidget);
    expect(find.text('Paracetamol Tablets 500 mg'), findsNothing);
  });
}
