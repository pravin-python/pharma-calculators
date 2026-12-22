/// ICH Q3A (drug substance) and Q3B(R2) (drug product) impurity thresholds from the maximum daily dose.
/// Pure Dart, port of the ChemBrain worksheet logic. Thresholds are % of the drug substance / product.
library;

import '../common/format.dart';

class Q3abThreshold {
  const Q3abThreshold(this.value, this.formula);
  final double value;
  final String formula;
}

class Q3abSide {
  const Q3abSide({required this.reporting, required this.identification, required this.qualification});
  final Q3abThreshold reporting, identification, qualification;
}

class Q3abLimits {
  const Q3abLimits({required this.doseCategory, required this.substance, required this.product});

  /// '<= 2 g/day' or '> 2 g/day' (Q3A split).
  final String doseCategory;
  final Q3abSide substance, product;
}

String _pct(double v) => v.toStringAsFixed(3);

/// min(cap %, TDI / dose x 100) with the readable formula text; [tdiMg] in mg, [label] e.g. '5ug TDI'.
Q3abThreshold _tdi(double cap, double tdiMg, double mdd, String label) {
  final byTdi = (tdiMg / mdd) * 100;
  final v = byTdi < cap ? byTdi : cap;
  return Q3abThreshold(v, 'Min(${txt(cap)}%, (${txt(tdiMg)}mg / ${txt(mdd)}mg) x 100 = ${_pct(byTdi)}%) [$label]');
}

Q3abThreshold _fixed(double v, String note) => Q3abThreshold(v, note);

/// Null unless [mdd] (mg/day) is a positive number.
Q3abLimits? q3abLimits(double? mdd) {
  if (mdd == null || !mdd.isFinite || !(mdd > 0)) return null;
  final small = mdd <= 2000;
  final substance = Q3abSide(
    reporting: Q3abThreshold(small ? 0.05 : 0.03, small ? 'Fixed threshold for MDD <= 2g/day: 0.05%' : 'Fixed threshold for MDD > 2g/day: 0.03%'),
    identification: small ? _tdi(0.10, 1.0, mdd, '1.0mg TDI') : _fixed(0.05, 'Fixed threshold for MDD > 2g/day: 0.05%'),
    qualification: small ? _tdi(0.15, 1.0, mdd, '1.0mg TDI') : _fixed(0.05, 'Fixed threshold for MDD > 2g/day: 0.05%'),
  );
  final Q3abThreshold prodId = mdd < 1
      ? _tdi(1.0, 0.005, mdd, '5ug TDI')
      : mdd <= 10
          ? _tdi(0.5, 0.02, mdd, '20ug TDI')
          : mdd <= 2000
              ? _tdi(0.2, 2.0, mdd, '2mg TDI')
              : _fixed(0.10, 'Fixed threshold for MDD > 2g/day: 0.10%');
  final Q3abThreshold prodQual = mdd < 10
      ? _tdi(1.0, 0.05, mdd, '50ug TDI')
      : mdd <= 100
          ? _tdi(0.5, 0.2, mdd, '200ug TDI')
          : mdd <= 2000
              ? _tdi(0.2, 3.0, mdd, '3mg TDI')
              : _fixed(0.15, 'Fixed threshold for MDD > 2g/day: 0.15%');
  final product = Q3abSide(
    reporting: Q3abThreshold(mdd <= 1000 ? 0.10 : 0.05, mdd <= 1000 ? 'MDD <= 1g/day: 0.10%' : 'MDD > 1g/day: 0.05%'),
    identification: prodId,
    qualification: prodQual,
  );
  return Q3abLimits(doseCategory: small ? '<= 2 g/day' : '> 2 g/day', substance: substance, product: product);
}
