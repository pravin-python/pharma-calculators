import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/dissolution/media_addition_dissolution.dart';
import 'package:pharma_calculators/calculators/dissolution/media_model.dart';
import 'package:pharma_calculators/engines/dissolution_media.dart';

import '../pump.dart';

void main() {
  testWidgets('Example gives the engine release and USP <711> verdict; Clear resets', (t) async {
    await pumpScreen(t, const MediaAdditionScreen());
    await tapText(t, 'Example');
    final r = calculateMedia(mediaInput(
      mode: modeAddition, label: mediaAdditionExample.label, units: 6, numMedia: 3, timeUnit: 'Hours', dp: '0', stages: mediaAdditionExample.build()));
    expect(r.ok, isTrue);
    final first = r.media.first;
    expect(find.textContaining('Standard concentration ${fmt(first.ownStdConc, 6)} mg/mL'), findsOneWidget);
    for (final tp in first.timePoints) {
      expect(find.text(fmt(tp.mean)), findsWidgets);
    }
    expect(find.text(r.overallStatus!.startsWith('Complies') ? 'Complies (L1)' : 'L1 not met'), findsWidgets);
    await tapText(t, 'Clear');
    expect(find.text('Label claim (mg) must be greater than zero.'), findsWidgets);
  });

  testWidgets('switching media tab shows that medium\'s volumes', (t) async {
    await pumpScreen(t, const MediaAdditionScreen());
    await tapText(t, 'Example');
    await tapText(t, '2. Buffer Stage pH 6.0');
    expect(find.text('Medium 2: volumes and times'), findsOneWidget);
  });
}
