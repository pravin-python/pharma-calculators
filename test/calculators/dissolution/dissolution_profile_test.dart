
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/common/format.dart';
import 'package:pharma_calculators/calculators/dissolution/dissolution_profile.dart';
import 'package:pharma_calculators/engines/dissolution_profile.dart';
import 'package:pharma_calculators/engines/js_compat_b.dart';

import '../pump.dart';

DissolutionProfileResult _expected() => dissolutionProfile(DissolutionProfileInput(
      std: profileExampleStd().toEngine(),
      stdReadings: profileExample.injections.map(parseCell).toList(),
      mediaVolume: parseCell(profileExample.media),
      labelClaim: parseCell(profileExample.label),
      withdrawn: parseCell(profileExample.withdrawn),
      readings: [for (final r in profileExample.readings) r.map(parseCell).toList()],
    ));

void main() {
  testWidgets('Example shows the engine profile; Clear resets', (t) async {
    await pumpScreen(t, const DissolutionProfileScreen());
    expect(find.textContaining('Enter the label claim'), findsOneWidget);
    await tapText(t, 'Example');
    final r = _expected();
    expect(find.text(fmt(r.conc, 5)), findsOneWidget);
    expect(find.text(fmt(r.stdAverage, 0)), findsOneWidget);
    for (var i = 0; i < r.stats.length; i++) {
      expect(find.text(fmt(r.stats[i].avg, 1)), findsWidgets, reason: 'time point $i');
    }
    await tapText(t, 'Clear');
    expect(find.textContaining('Enter the label claim'), findsOneWidget);
  });

  testWidgets('Import button opens the import dialog', (t) async {
    await pumpScreen(t, const DissolutionProfileScreen());
    await tapText(t, 'Import');
    expect(find.textContaining('Import into'), findsWidgets);
  });
}
