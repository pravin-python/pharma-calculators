import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/weighing.dart';

import 'group_a_helpers.dart';

void main() {
  test('LOD matches the captured corpus', () {
    final cases = loadFixture('lod');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final r = lossOnDrying(toNum(req['empty']), toNum(req['sample']), toNum(req['dried']));
      t.check(i, (cases[i]['response'] as Map)['result'], r.toJson(), req);
    }
    expect(t.matched, t.total, reason: t.summary);
    expect(t.total, cases.length);
  });

  test('ROI matches the captured corpus', () {
    final cases = loadFixture('roi');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final r = residueOnIgnition(toNum(req['empty']), toNum(req['sample']), toNum(req['ignited']));
      t.check(i, (cases[i]['response'] as Map)['result'], r.toJson(), req);
    }
    expect(t.matched, t.total, reason: t.summary);
  });

  test('Friability matches the captured corpus', () {
    final cases = loadFixture('friability');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final r = friability(toNum(req['w1']), toNum(req['w2']), toNum(req['limit']));
      t.check(i, (cases[i]['response'] as Map)['result'], r.toJson(), req);
    }
    expect(t.matched, t.total, reason: t.summary);
  });

  test('Hardness matches the captured corpus', () {
    final cases = loadFixture('hardness');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final r = hardness(toNumList(req['values']));
      t.check(i, (cases[i]['response'] as Map)['result'], r.toJson(), req);
    }
    expect(t.matched, t.total, reason: t.summary);
  });
}
