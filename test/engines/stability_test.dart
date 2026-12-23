import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/stability.dart';

import 'group_a_helpers.dart';

String _s(dynamic v) => v == null ? '' : v.toString();

StabilitySideInput _side(dynamic raw) {
  final m = (raw as Map?) ?? const {};
  return StabilitySideInput(
    label: _s(m['label']),
    diffLimit: _s(m['diffLimit']),
    dp: _s(m['dp']),
    rows: ((m['timePoints'] as List?) ?? const [])
        .map((p) => StabilityRowInput(
              dateTime: _s((p as Map)['dateTime']),
              elapsed: _s(p['elapsedHours']),
              area: _s(p['area']),
            ))
        .toList(),
  );
}

void main() {
  test('solution stability matches the captured corpus (63/63)', () {
    final cases = loadFixture('solution_stability');
    final t = Tally();
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final r = solutionStability(_side(req['standard']), _side(req['sample']));
      final expected = (cases[i]['response'] as Map)['result'];
      t.check(i, expected, r.toJson(), req);
    }
    expect(t.total, 63);
    expect(t.matched, 63, reason: t.summary);
  });
}
