/// ICH Q3A (drug substance) and Q3B(R2) (drug product) impurity thresholds from the maximum daily dose.
/// Pure Dart, port of the ChemBrain worksheet logic. Thresholds are % of the drug substance / product.
library;

import '../../engines/ich_q3ab.dart';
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

/// Readable formula text for min(cap %, TDI / dose x 100); [tdiMg] in mg, [label] e.g. '5ug TDI'.
String _tdi(double cap, double tdiMg, double mdd, String label) =>
    'Min(${txt(cap)}%, (${txt(tdiMg)}mg / ${txt(mdd)}mg) x 100 = ${_pct((tdiMg / mdd) * 100)}%) [$label]';

/// Null unless [mdd] (mg/day) is a positive number. Values come from the verified engine (`ich_q3ab.dart`).
Q3abLimits? q3abLimits(double? mdd) {
  if (mdd == null || !mdd.isFinite || !(mdd > 0)) return null;
  final v = ichQ3abThresholds(mdd);
  final s = v['substance']!, p = v['product']!;
  final small = mdd <= 2000;
  final substance = Q3abSide(
    reporting: Q3abThreshold(s['reporting']!, small ? 'Fixed threshold for MDD <= 2g/day: 0.05%' : 'Fixed threshold for MDD > 2g/day: 0.03%'),
    identification: Q3abThreshold(s['identification']!, small ? _tdi(0.10, 1.0, mdd, '1.0mg TDI') : 'Fixed threshold for MDD > 2g/day: 0.05%'),
    qualification: Q3abThreshold(s['qualification']!, small ? _tdi(0.15, 1.0, mdd, '1.0mg TDI') : 'Fixed threshold for MDD > 2g/day: 0.05%'),
  );
  final String prodId = mdd < 1
      ? _tdi(1.0, 0.005, mdd, '5ug TDI')
      : mdd <= 10
          ? _tdi(0.5, 0.02, mdd, '20ug TDI')
          : mdd <= 2000
              ? _tdi(0.2, 2.0, mdd, '2mg TDI')
              : 'Fixed threshold for MDD > 2g/day: 0.10%';
  final String prodQual = mdd < 10
      ? _tdi(1.0, 0.05, mdd, '50ug TDI')
      : mdd <= 100
          ? _tdi(0.5, 0.2, mdd, '200ug TDI')
          : mdd <= 2000
              ? _tdi(0.2, 3.0, mdd, '3mg TDI')
              : 'Fixed threshold for MDD > 2g/day: 0.15%';
  final product = Q3abSide(
    reporting: Q3abThreshold(p['reporting']!, mdd <= 1000 ? 'MDD <= 1g/day: 0.10%' : 'MDD > 1g/day: 0.05%'),
    identification: Q3abThreshold(p['identification']!, prodId),
    qualification: Q3abThreshold(p['qualification']!, prodQual),
  );
  return Q3abLimits(doseCategory: small ? '<= 2 g/day' : '> 2 g/day', substance: substance, product: product);
}
