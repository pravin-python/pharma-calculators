import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/buffers.dart';

import 'group_a_helpers.dart';

void main() {
  test('buffer_mass matches the captured corpus', () {
    final cases = loadFixture('buffer_mass');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final mass = bufferMass(toNum(req['conc']), toNum(req['volume']), (req["mM"] == true || req["mM"] == "true"), toNum(req['molWt']));
      t.check(i, (cases[i]['response'] as Map)['result'], {'mass': mass}, req);
    }
    expect(t.matched, t.total, reason: t.summary);
  });

  test('catalogue and preparation text', () {
    expect(bufferSystems.length, 31);
    final b = bufferSystems.first;
    final steps = bufferProcedure(b, 3.40225, 1000, '6.8');
    expect(steps[0], startsWith('Weigh exactly 3.4022 g of'));
    expect(steps[1], contains('pH 6.8'));
    expect(steps[2], 'Transfer to a volumetric flask and make up to 1000 mL with purified water. Mix thoroughly.');
    expect(trimNumber(100.126), '100.13');
  });
}
