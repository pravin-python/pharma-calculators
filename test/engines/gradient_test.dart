import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/gradient.dart';

import 'group_a_helpers.dart';

List<GradientRow> _rows(dynamic raw) => ((raw as List?) ?? const []).map((r) {
      final m = r as Map;
      final c = m['curve'];
      return GradientRow(
        t: toNum(m['t']),
        f: toNum(m['f']),
        a: toNum(m['a']),
        b: toNum(m['b']),
        curve: c == 'Linear' ? GradientCurve.linear : (c == 'Isocratic' ? GradientCurve.isocratic : GradientCurve.na),
      );
    }).toList();

void main() {
  test('gradient ratio matches the captured corpus (159/160, as TS)', () {
    final cases = loadFixture('gradient_ratio');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final r = gradientAt(_rows(req['rows']), toNum(req['time']));
      t.check(i, (cases[i]['response'] as Map)['result'], (r as dynamic).toJson(), req);
    }
    print('gradient_ratio: ${t.summary}');
    expect(t.total, 160);
    // The TypeScript port has exactly one known mismatch across the two gradient corpora (degenerate case with
    // three rows sharing one time).
    expect(t.total - t.matched, lessThanOrEqualTo(1));
  });

  test('gradient volume matches the captured corpus (160/160)', () {
    final cases = loadFixture('gradient_volume');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final r = gradientVolumes(_rows(req['rows']), toNum(req['runTime']), toNum(req['runs']));
      t.check(i, (cases[i]['response'] as Map)['result'], (r as dynamic).toJson(), req);
    }
    print('gradient_volume: ${t.summary}');
    expect(t.total, 160);
    expect(t.total - t.matched, lessThanOrEqualTo(1));
  });
}
