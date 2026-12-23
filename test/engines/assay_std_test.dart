// Unit checks of lib/engines/assay_std.dart helpers (exercised end-to-end by the corpus tests
// assay_validation_test / assay_hplc_test / linearity_assay_test).
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/assay_std.dart';

void main() {
  test('numOf follows JS Number() leniency', () {
    expect(numOf(' 12.5 '), 12.5);
    expect(numOf(''), isNull);
    expect(numOf('abc'), isNull);
    expect(numOf('0x10'), 16);
    expect(numOf(double.infinity), isNull);
    expect(numOf(null), isNull);
  });
  test('standardPrep chain and statistics', () {
    final r = standardPrep({
      'potency': '100', 'mwBase': '', 'mwSalt': '', 'stdWt': '50', 'stdDil1': '100',
      'stdMl2': '5', 'stdDil2': '50', 'stdAreas': ['100', '102', '98'], 'bktAreas': ['100'],
    });
    expect(r.stdConc, closeTo(0.05, 1e-12));
    expect(r.stdMean, 100);
    expect(r.stdSd, 2);
    expect(r.bktRsds.length, 1);
  });
  test('fixed rounds like JS toFixed and clamps decimals', () {
    expect(fixed(1.005, 2), '1.00');
    expect(fixed(2.5, 0), '3');
    expect(fixed(-0.0, 1), '0.0');
    expect(fixed(1.23456789012345, 99), '1.2345678901');
  });
  test('t95 table and tail', () {
    expect(t95(1), closeTo(12.7062047, 1e-6));
    expect(t95(500), closeTo(1.95996, 1e-4));
  });
}
