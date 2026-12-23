import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/liquid_titration.dart';

import 'group_a_helpers.dart';

void main() {
  test('liquid titration matches the captured corpus (250/250)', () {
    final cases = loadFixture('liquid_titration');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final r = liquidTitration(LiquidTitrationInput(
        // The API treats any method other than "backTitration" as a direct titration.
        method: req['method'] == 'backTitration' ? TitrationMethod.backTitration : TitrationMethod.directTitration,
        blank: toNum(req['blank']),
        factor: toNum(req['factor']),
        dilution: toNum(req['dilution']),
        mlTaken: toNum(req['mlTaken']),
        theoM: toNum(req['theoM']),
        actualM: toNum(req['actualM']),
        sampleWt: toNum(req['sampleWt']),
        density: toNum(req['density']),
        lc: toNum(req['lc']),
        claimVol: toNum(req['claimVol']),
        // An empty burette cell (null / "") is a row not run yet; any other non-number entry reads as 0.
        readings: ((req['readings'] as List?) ?? const [])
            .map((r) => (r == null || (r is String && r.trim().isEmpty)) ? null : (toNum(r) ?? 0.0))
            .toList(),
      ));
      t.check(i, (cases[i]['response'] as Map)['result'], r.toJson(), req);
    }
    expect(t.total, 250);
    expect(t.matched, 250, reason: t.summary);
  });
}
