/// Number / status formatting shared by the validation calculators of group 1.
library;

import '../../../engines/assay_std.dart' show jsToFixed;
import '../../../ui/ui.dart';

/// [v] with [dp] decimals (JavaScript rounding, as the original shows it); '-' when there is no value.
String fmt(num? v, int dp) => v == null || !v.isFinite ? '-' : jsToFixed(v.toDouble(), dp);

/// A typed field value, '-' when blank.
String orDash(String? s) => s == null || s.trim().isEmpty ? '-' : s.trim();

/// Engine status words ('Complies' / 'Does Not Comply') as a chip verdict; null when nothing was judged.
Verdict? verdictOf(String? status) => status == null ? null : (status == 'Complies' ? Verdict.pass : Verdict.fail);

/// Whole decimals typed on a screen (blank / garbage = [fallback], clamped to 0..10).
int decimalsOf(String text, int fallback) {
  final n = parseNum(text);
  return n == null ? fallback : n.floor().clamp(0, 10);
}

/// Value of a result map entry as a double (the engines return `double?`).
double? dbl(Object? v) => v is num ? v.toDouble() : null;
