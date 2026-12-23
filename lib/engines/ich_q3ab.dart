// ICH Q3A/B impurity limits (endpoint ich_q3ab). Request {"dose": mg/day}; result thresholds in percent.
// Verified against the captured live corpus (test_fixtures/ich_q3ab.json) by test/engines/ich_q3ab_test.dart.

/// Numeric thresholds only (percent). Null unless [dose] (mg/day) is a positive finite number.
Map<String, dynamic> computeIchQ3ab(Map<String, dynamic> req) {
  final raw = req['dose'];
  final d = raw is num ? raw.toDouble() : double.tryParse(raw?.toString().trim() ?? '');
  if (d == null || !d.isFinite || !(d > 0)) return {'ok': false};
  return {'ok': true, ...ichQ3abThresholds(d)};
}

double _cap(double cap, double tdiMg, double mdd) {
  final byTdi = (tdiMg / mdd) * 100;
  return byTdi < cap ? byTdi : cap;
}

/// {'substance': {...}, 'product': {...}} for a maximum daily dose in mg.
Map<String, Map<String, double>> ichQ3abThresholds(double mdd) {
  final small = mdd <= 2000;
  final prodId = mdd < 1
      ? _cap(1.0, 0.005, mdd)
      : mdd <= 10
          ? _cap(0.5, 0.02, mdd)
          : mdd <= 2000
              ? _cap(0.2, 2.0, mdd)
              : 0.10;
  final prodQual = mdd < 10
      ? _cap(1.0, 0.05, mdd)
      : mdd <= 100
          ? _cap(0.5, 0.2, mdd)
          : mdd <= 2000
              ? _cap(0.2, 3.0, mdd)
              : 0.15;
  return {
    'substance': {
      'reporting': small ? 0.05 : 0.03,
      'identification': small ? _cap(0.10, 1.0, mdd) : 0.05,
      'qualification': small ? _cap(0.15, 1.0, mdd) : 0.05,
    },
    'product': {
      'reporting': mdd <= 1000 ? 0.10 : 0.05,
      'identification': prodId,
      'qualification': prodQual,
    },
  };
}
