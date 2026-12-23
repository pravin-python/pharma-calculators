import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/dissolution/media_change_dissolution.dart';
import 'package:pharma_calculators/calculators/dissolution/media_model.dart';
import 'package:pharma_calculators/engines/dissolution_media.dart';

import '../pump.dart';

void main() {
  testWidgets('Example gives the engine release for the active medium; Clear resets', (t) async {
    await pumpScreen(t, const MediaChangeScreen());
    await tapText(t, 'Example');
    final r = calculateMedia(mediaInput(
      mode: modeChange, label: mediaChangeExample.label, units: 6, numMedia: 2, timeUnit: 'Minutes', dp: '0', stages: mediaChangeExample.build()));
    expect(r.ok, isTrue);
    for (final tp in r.media.first.timePoints) {
      expect(find.text(fmt(tp.mean)), findsWidgets);
    }
    await tapText(t, '2. Buffer pH 6.8');
    for (final tp in r.media[1].timePoints) {
      expect(find.text(fmt(tp.mean)), findsWidgets);
    }
    expect(find.text(r.overallStatus!.startsWith('Complies') ? 'Complies (L1)' : 'L1 not met'), findsWidgets);
    await tapText(t, 'Clear');
    expect(find.text('Label claim (mg) must be greater than zero.'), findsWidgets);
  });
}
