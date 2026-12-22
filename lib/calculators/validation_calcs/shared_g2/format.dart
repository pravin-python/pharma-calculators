/// Text helpers and typed access to engine result maps, shared by the validation screens.
library;

import '../../../engines/rs_shared.dart' show complies;
import '../../../ui/ui.dart';

/// Number as fixed text, '-' when there is nothing to show.
String fx(num? v, int dp) => v == null || !v.isFinite ? '-' : v.toStringAsFixed(dp);

/// Text of an optional engine value, '-' when empty.
String sx(Object? s) => s == null || s.toString().trim().isEmpty ? '-' : s.toString();

/// Pass / fail chip value for an engine status word ('Complies' / 'Does Not Comply'); null when nothing was judged.
Verdict? verdictOf(String? status) => status == null ? null : (status == complies ? Verdict.pass : Verdict.fail);

/// Decimals typed in a "decimals" field, [fallback] when blank or invalid.
int decimalsOf(String text, int fallback) {
  final v = parseNum(text);
  return v == null || v < 0 ? fallback : v.truncate();
}

/// Typed reads of an engine result map.
extension ResultMap on Map<String, dynamic> {
  double? dbl(String k) => (this[k] as num?)?.toDouble();
  String? str(String k) => this[k] as String?;
  List<Map<String, dynamic>> rows(String k) => [for (final e in (this[k] as List? ?? const [])) (e as Map).cast<String, dynamic>()];
  List<double?> nums(String k) => [for (final e in (this[k] as List? ?? const [])) (e as num?)?.toDouble()];
}
