/// Number formatting shared by the calculator screens of group 4.
library;

/// Fixed decimals, or '-' for null / non-finite values.
String fmt(double? v, [int digits = 2]) => v == null || !v.isFinite ? '-' : v.toStringAsFixed(digits);

String _trim(String s) => s.contains('.') && !s.contains('e') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;

/// Significant digits (6 by default) without trailing zeros; tiny or huge values fall back to exponent form.
String sig(double? v, [int digits = 6]) {
  if (v == null || !v.isFinite) return '-';
  if (v == 0) return '0';
  final a = v.abs();
  if (a >= 1e-4 && a < 1e9) return _trim(double.parse(v.toStringAsPrecision(digits)).toString());
  return v.toStringAsExponential(digits - 1);
}

/// Text for a value typed into a field (no trailing ".0").
String txt(num v) => _trim(v.toString());
