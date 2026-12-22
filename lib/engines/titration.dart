// Assay by titration of a solid, in batches of samples - pure Dart engine (no Flutter imports).
//
// Purpose: port of the LabQuants `titration_assay` calculator (results are 2-decimal strings, '' where a sample
// cannot be calculated).
// Source corpus: test_fixtures/titration_assay.json (166 captured LabQuants API request/response pairs).
// Verification: test/engines/titration_test.dart - 166/166 cases match (same as the TypeScript port).

bool _isNum(num? x) => x != null && x.isFinite;

String _toFixed(double v, int dp) => (v == 0 ? 0.0 : v).toStringAsFixed(dp);

class TitrationSample {
  /// Sample weight, mg.
  final double? wt;

  /// Titrant volume (burette reading), mL.
  final double? reading;

  const TitrationSample({this.wt, this.reading});
}

class TitrationBatch {
  /// Titrant equivalence factor, mg/mL.
  final double? factor;

  /// Blank titration volume, mL; empty counts as 0.
  final double? blank;
  final List<TitrationSample> samples;

  const TitrationBatch({this.factor, this.blank, required this.samples});
}

class TitrationBatchResult {
  /// % assay per sample, 2 decimals; '' where the sample (or the whole batch) cannot be calculated.
  final List<String> results;

  /// Mean of the calculable samples, 2 decimals; '' when there are none.
  final String avg;

  const TitrationBatchResult({required this.results, required this.avg});

  Map<String, dynamic> toJson() => {'results': results, 'avg': avg};
}

/// % Assay = (actual M / theoretical M) x (V - blank) / weight x factor x 100. Needs positive actual and
/// theoretical molarity, a positive factor, and per sample a positive weight and a volume.
List<TitrationBatchResult> titrationAssay(double? actualM, double? theoM, List<TitrationBatch> batches) {
  final molarityOk = _isNum(actualM) && actualM! > 0 && _isNum(theoM) && theoM! > 0;
  return batches.map((batch) {
    final blank = _isNum(batch.blank) ? batch.blank! : 0.0;
    final values = batch.samples.map<double?>((s) {
      if (molarityOk &&
          _isNum(batch.factor) &&
          batch.factor! > 0 &&
          _isNum(s.wt) &&
          s.wt! > 0 &&
          _isNum(s.reading)) {
        return (((actualM! / theoM!) * (s.reading! - blank)) / s.wt!) * batch.factor! * 100;
      }
      return null;
    }).toList();
    final used = values.whereType<double>().toList();
    return TitrationBatchResult(
      results: values.map((v) => v == null ? '' : _toFixed(v, 2)).toList(),
      avg: used.isEmpty ? '' : _toFixed(used.fold<double>(0, (a, b) => a + b) / used.length, 2),
    );
  }).toList();
}
