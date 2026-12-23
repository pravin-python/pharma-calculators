// Unit checks of lib/engines/rs_shared.dart (exercised end-to-end by rs_validation_test,
// filter_compat_test and swab_recovery_test against the captured corpora).
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/rs_shared.dart';

void main() {
  test('mwFactor: blank is 1, non-positive is an error, strict needs both', () {
    expect(mwFactor('', '').factor, 1);
    expect(mwFactor('2', '4').factor, 0.5);
    expect(mwFactor('0', '1').ok, isFalse);
    expect(mwFactor('2', '', true).ok, isFalse);
  });
  test('chainConcs skips empty pairs and breaks on half-filled ones', () {
    final a = chainConcs(10, [['1', '10'], ['', ''], ['2', '4']]);
    expect(a.ok, isTrue);
    expect(a.concs, [1.0, null, 0.5]);
    final b = chainConcs(10, [['1', ''], ['2', '4']]);
    expect(b.ok, isFalse);
    expect(b.concs, [null, null]);
  });
  test('impurityCell tags ND / BQL / VAL and applies CF vs RRF', () {
    ({String tag, double? pct}) c(dynamic area, String type, double? loq) =>
        impurityCell(area, stdMean: 100, stdConc: 1, sampleConc: 1000, factor: 2, type: type, loq: loq);
    expect(c('', 'RRF', null).tag, 'ND');
    expect(c('50', 'RRF', null).pct, closeTo(0.025, 1e-12));
    expect(c('50', 'CF', null).pct, closeTo(0.1, 1e-12));
    expect(c('50', 'RRF', 1).tag, 'BQL');
  });
  test('decimals truncates and clamps', () {
    expect(decimals('0.96', 2), 0);
    expect(decimals('', 3), 3);
    expect(decimals('25', 3), 10);
  });
}
