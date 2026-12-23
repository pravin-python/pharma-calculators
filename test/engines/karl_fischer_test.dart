import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/karl_fischer.dart';

import 'group_a_helpers.dart';

void main() {
  test('Karl Fischer matches the captured LabQuants corpus (42/42)', () {
    final cases = loadFixture('kf');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final expected = (cases[i]['response'] as Map)['result'];
      Map<String, dynamic> actual;
      if (cases[i]['endpoint'] == 'kf_std') {
        final type = KfStandardType.values.firstWhere(
          (e) => e.name == req['type'],
          orElse: () => KfStandardType.pureWater,
        );
        final points = (req['points'] as List)
            .map((p) => KfPoint(toNum((p as Map)['w']), toNum(p['v'])))
            .toList();
        actual = kfStandardize(type, toNum(req['customPercent']), toNum(req['rsdLimit']), points).toJson();
      } else {
        actual = kfWaterContent(
          unit: req['unit'] == 'g' ? KfSampleUnit.g : KfSampleUnit.mg,
          sample: toNum(req['sample']),
          titrant: toNum(req['titrant']),
          blank: toNum(req['blank']),
          factor: toNum(req['factor']),
        ).toJson();
      }
      t.check(i, expected, actual, req);
    }
    expect(t.total, 42, reason: t.summary);
    expect(t.matched, 42, reason: t.summary);
  });
}
