// Purpose : JavaScript number/string semantics needed to port the TypeScript design solvers bit-for-bit
//           (Math.round, Number.prototype.toFixed, String(number), +x.toFixed(n), Number(str), a || b).
// Corpus  : none (pure helpers); exercised indirectly by every design-solver test.
// Result  : used by assay/diss/rs/gchs solvers and the protocol engine; all verified through their parity tests.
//
// Pure Dart, no Flutter imports, no packages.

import 'dart:math' as math;

/// JS `Math.round`: round half towards +infinity (exact, no x+0.5 precision trap).
double jsRound(num x) {
  final double v = x.toDouble();
  if (v.isNaN || v.isInfinite) return v;
  final double f = v.floorToDouble();
  final double r = (v - f >= 0.5) ? f + 1 : f;
  return r == 0 ? (v < 0 ? -0.0 : 0.0) : r;
}

/// JS `x.toFixed(dp)` (exact decimal expansion, ties away from zero; `-0` prints as "0.00").
String jsToFixed(num x, int dp) {
  final double v = x.toDouble();
  if (v.isNaN) return 'NaN';
  if (v.isInfinite) return v < 0 ? '-Infinity' : 'Infinity';
  if (v.abs() >= 1e21) return jsNum(v);
  return (v == 0 ? 0.0 : v).toStringAsFixed(dp);
}

/// JS `+x.toFixed(dp)`.
double jsFixedNum(num x, int dp) {
  final double v = x.toDouble();
  if (v.isNaN || v.isInfinite) return v;
  return double.parse(jsToFixed(v, dp));
}

/// JS `String(number)` (shortest round-trip digits, JS exponent rules, integers without ".0").
String jsNum(num x) {
  final double v = x.toDouble();
  if (v.isNaN) return 'NaN';
  if (v == 0) return '0';
  if (v.isInfinite) return v < 0 ? '-Infinity' : 'Infinity';
  final bool neg = v < 0;
  final String s = v.abs().toString(); // shortest digits, Dart format (may contain 'e', may end with '.0')
  String mant = s;
  int exp10 = 0;
  final int ei = s.indexOf('e');
  if (ei >= 0) {
    mant = s.substring(0, ei);
    exp10 = int.parse(s.substring(ei + 1));
  }
  String intPart = mant;
  String frac = '';
  final int di = mant.indexOf('.');
  if (di >= 0) {
    intPart = mant.substring(0, di);
    frac = mant.substring(di + 1);
  }
  String digits = intPart + frac;
  int pointPos = intPart.length + exp10; // value = 0.digits * 10^pointPos  (digits before stripping)
  // strip leading zeros
  int lead = 0;
  while (lead < digits.length - 1 && digits[lead] == '0') {
    lead++;
  }
  digits = digits.substring(lead);
  pointPos -= lead;
  // strip trailing zeros
  int end = digits.length;
  while (end > 1 && digits[end - 1] == '0') {
    end--;
  }
  digits = digits.substring(0, end);
  final int k = digits.length;
  final int n = pointPos;
  String out;
  if (k <= n && n <= 21) {
    out = digits + ('0' * (n - k));
  } else if (0 < n && n <= 21) {
    out = '${digits.substring(0, n)}.${digits.substring(n)}';
  } else if (-6 < n && n <= 0) {
    out = '0.${'0' * (-n)}$digits';
  } else {
    final int e = n - 1;
    final String es = e < 0 ? '-${-e}' : '+$e';
    out = k == 1 ? '${digits}e$es' : '${digits[0]}.${digits.substring(1)}e$es';
  }
  return neg ? '-$out' : out;
}

/// `String(+x.toFixed(dp))` — number text without trailing zeros.
String jsFixedStr(num x, int dp) {
  final double v = x.toDouble();
  if (!v.isFinite) return jsNum(v);
  return jsNum(jsFixedNum(v, dp));
}

/// JS `Number(string)` (blank -> 0, junk -> NaN).
double jsNumber(String s) {
  final String t = s.trim();
  if (t.isEmpty) return 0;
  if (t == 'Infinity' || t == '+Infinity') return double.infinity;
  if (t == '-Infinity') return double.negativeInfinity;
  if (RegExp(r'^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$').hasMatch(t)) return double.parse(t);
  return double.nan;
}

/// `String(s).split(/[,;\s]+/).map(Number).filter(n => Number.isFinite(n) && n > 0)`.
List<double> parsePositiveList(String s) => s
    .split(RegExp(r'[,;\s]+'))
    .map(jsNumber)
    .where((n) => n.isFinite && n > 0)
    .toList();

/// JS truthiness of a number (`0`, `NaN`, `null` are falsy).
bool truthy(num? x) => x != null && x != 0 && !x.isNaN;

/// JS `a || b` for numbers.
double or(num? a, num b) => truthy(a) ? a!.toDouble() : b.toDouble();

/// JS `x ** y`.
double jsPow(num x, num y) => math.pow(x.toDouble(), y.toDouble()).toDouble();

/// JS `Math.hypot`.
double jsHypot(List<double> v) {
  double s = 0;
  for (final x in v) {
    s += x * x;
  }
  return math.sqrt(s);
}

/// JS `Math.sign`.
double jsSign(num x) => x > 0 ? 1.0 : (x < 0 ? -1.0 : x.toDouble());

/// JS `Math.max(...list)` (empty -> -Infinity, NaN propagates).
double jsMax(Iterable<num> v) {
  double m = double.negativeInfinity;
  for (final x in v) {
    if (x.isNaN) return double.nan;
    if (x > m) m = x.toDouble();
  }
  return m;
}

/// JS `Math.min(...list)` (empty -> +Infinity, NaN propagates).
double jsMin(Iterable<num> v) {
  double m = double.infinity;
  for (final x in v) {
    if (x.isNaN) return double.nan;
    if (x < m) m = x.toDouble();
  }
  return m;
}

/// Trim trailing zeros: `String(Number(x.toFixed(dp)))`, '' for non-finite.
String trimNum(num x, [int dp = 3]) {
  final double v = x.toDouble();
  if (!v.isFinite) return '';
  return jsNum(jsFixedNum(v, dp));
}

// ---- JSON readers --------------------------------------------------------------------------------------------

double jd(Object? v) => (v as num).toDouble();
double? jdn(Object? v) => v == null ? null : (v as num).toDouble();
List<double> jdl(Object? v) => (v as List).map((e) => (e as num).toDouble()).toList();
Map<String, double> jdm(Object? v) => (v as Map).map((k, x) => MapEntry(k as String, (x as num).toDouble()));
String js(Object? v) => v as String;
bool jb(Object? v) => v as bool;
