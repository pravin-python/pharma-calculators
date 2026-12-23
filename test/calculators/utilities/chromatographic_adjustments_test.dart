import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/utilities/chromatographic_adjustments.dart';
import 'package:pharma_calculators/engines/chrom_adjustments.dart';

import '../pump.dart';

void main() {
  testWidgets('isocratic example matches the engine, Clear resets', (t) async {
    await pumpScreen(t, const ChromatographicAdjustmentsScreen());
    expect(find.textContaining('Enter proposed condition(s)'), findsOneWidget);
    await tapText(t, 'Example');
    final dim = columnDimension(l1: 250, l2: 150, dp1: 5, dp2: 3, isTppToSpp: false, gradient: false);
    final f2 = scaledFlowRate(1.0, 4.6, 2.1, 5, 3);
    final v2 = scaledInjectionVolume(20, 250, 150, 4.6, 2.1);
    expect(find.text(fmt(dim.ldp2)), findsWidgets);
    expect(find.text(fmt(dim.ldpDeviationPct, 1)), findsOneWidget);
    expect(find.text(fmt(f2, 3)), findsOneWidget);
    expect(find.text(fmt(v2)), findsOneWidget);
    expect(find.text(fmtRange(isoFlowRange(f2), 3)), findsOneWidget);
    expect(find.textContaining('Cumulative Check Required'), findsOneWidget);
    await tapText(t, 'Clear');
    expect(find.textContaining('Enter proposed condition(s)'), findsOneWidget);
  });

  testWidgets('gradient example scales time points', (t) async {
    await pumpScreen(t, const ChromatographicAdjustmentsScreen());
    await tapText(t, 'Example');
    await tapText(t, 'Gradient HPLC');
    final f2 = scaledFlowRate(1.0, 4.6, 2.1, 3, 2);
    final scaled = scaledGradientTimes([0, 5, 15, 20, 25], 1.0, f2, 150, 100, 4.6, 2.1);
    final dwell = dwellAdjustment(scaled, 1.2, 0.9, f2);
    expect(find.text(fmt(scaled[1])), findsWidgets);
    expect(find.text(fmt(dwell.correctedTimes[1])), findsWidgets);
    expect(find.textContaining('Time shift'), findsOneWidget);
  });

  testWidgets('GC and TLC tabs assess the example values', (t) async {
    await pumpScreen(t, const ChromatographicAdjustmentsScreen());
    await tapText(t, 'Example');
    await tapText(t, 'Gas chromatography');
    expect(find.text(fmtRange(gcColumnLengthRange(30), 2)), findsOneWidget);
    await tapText(t, 'Thin-layer chromatography');
    expect(find.text(fmtRange(tlcApplicationVolumeRange(5, true)!, 2)), findsOneWidget);
  });
}
