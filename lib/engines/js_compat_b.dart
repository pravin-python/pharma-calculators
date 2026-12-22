// Small helpers that reproduce JavaScript number semantics used by the original (Node) server and the TypeScript
// port: Number(string), toFixed and the "typed text cell -> number or null" parsing. Pure Dart, no packages.
// Used by the group-B engines (shelf_life, nitrosamine, ich_q3c, ich_q3d, dissolution_*, chrom_adjustments).
import 'dart:typed_data';

/// JavaScript `Number(text)`: trims, '' is 0, hex/binary/octal prefixes, otherwise a decimal literal; NaN when invalid.
double jsNumber(String text) {
  final t = text.trim();
  if (t.isEmpty) return 0;
  final low = t.toLowerCase();
  if (low.startsWith('0x') && t.length > 2) {
    final v = int.tryParse(t.substring(2), radix: 16);
    return v == null ? double.nan : v.toDouble();
  }
  if (low.startsWith('0b') && t.length > 2) {
    final v = int.tryParse(t.substring(2), radix: 2);
    return v == null ? double.nan : v.toDouble();
  }
  if (low.startsWith('0o') && t.length > 2) {
    final v = int.tryParse(t.substring(2), radix: 8);
    return v == null ? double.nan : v.toDouble();
  }
  // Dart accepts a few forms JS rejects (and vice versa); keep to the common decimal grammar.
  if (!RegExp(r'^[+-]?(\d+\.?\d*([eE][+-]?\d+)?|\.\d+([eE][+-]?\d+)?|Infinity)$').hasMatch(t)) return double.nan;
  if (t.endsWith('Infinity')) return t.startsWith('-') ? double.negativeInfinity : double.infinity;
  return double.tryParse(t) ?? double.nan;
}

bool isFiniteNum(double? x) => x != null && x.isFinite;

/// The UI's `parseNum`: a typed cell. '' / non-numeric / non-finite is "not entered" (null). Numbers pass through when finite.
double? parseCell(Object? s) {
  if (s == null) return null;
  if (s is num) return s.isFinite ? s.toDouble() : null;
  final t = s.toString();
  if (t.trim() == '') return null;
  final n = jsNumber(t);
  return n.isFinite ? n : null;
}

/// JavaScript `Number.prototype.toFixed` for finite values below 1e21 (Dart's toStringAsFixed matches it).
String toFixedJs(double x, int digits) {
  if (x.isNaN) return 'NaN';
  if (x.isInfinite) return x < 0 ? '-Infinity' : 'Infinity';
  if (x.abs() >= 1e21) return x.toString();
  if (x == 0) return 0.0.toStringAsFixed(digits);
  return x.toStringAsFixed(digits);
}

// ---------------------------------------------------------------------------------------------------------
// Math.log as V8 computes it (fdlibm __ieee754_log). The platform libm may differ by 1 ulp, and the original's
// first-order r2 (cancellation in syy - sy^2/n) amplifies that to ~1e-8, so the same algorithm is used here.
// ---------------------------------------------------------------------------------------------------------
final ByteData _bd = ByteData(8);

int _hi(double x) {
  _bd.setFloat64(0, x);
  return _bd.getInt32(0);
}

int _lo(double x) {
  _bd.setFloat64(0, x);
  return _bd.getUint32(4);
}

double _withHigh(double x, int hi) {
  _bd.setFloat64(0, x);
  _bd.setInt32(0, hi);
  return _bd.getFloat64(0);
}

double jsLog(double x) {
  const ln2Hi = 6.93147180369123816490e-01;
  const ln2Lo = 1.90821492927058770002e-10;
  const two54 = 1.80143985094819840000e+16;
  const lg1 = 6.666666666666735130e-01;
  const lg2 = 3.999999999940941908e-01;
  const lg3 = 2.857142874366239149e-01;
  const lg4 = 2.222219843214978396e-01;
  const lg5 = 1.818357216161805012e-01;
  const lg6 = 1.531383769920937332e-01;
  const lg7 = 1.479819860511658591e-01;
  if (x.isNaN) return x;
  var hx = _hi(x);
  final lx = _lo(x);
  var k = 0;
  if (hx < 0x00100000) {
    if (((hx & 0x7fffffff) | lx) == 0) return double.negativeInfinity;
    if (hx < 0) return double.nan;
    k -= 54;
    x *= two54;
    hx = _hi(x);
  }
  if (hx >= 0x7ff00000) return x + x;
  k += (hx >> 20) - 1023;
  hx &= 0x000fffff;
  var i = (hx + 0x95f64) & 0x100000;
  x = _withHigh(x, hx | (i ^ 0x3ff00000));
  k += (i >> 20);
  final f = x - 1.0;
  if ((0x000fffff & (2 + hx)) < 3) {
    if (f == 0) {
      if (k == 0) return 0.0;
      final dk = k.toDouble();
      return dk * ln2Hi + dk * ln2Lo;
    }
    final r = f * f * (0.5 - 0.33333333333333333 * f);
    if (k == 0) return f - r;
    final dk = k.toDouble();
    return dk * ln2Hi - ((r - dk * ln2Lo) - f);
  }
  final s = f / (2.0 + f);
  final dk = k.toDouble();
  final z = s * s;
  i = hx - 0x6147a;
  final w = z * z;
  final j = 0x6b851 - hx;
  final t1 = w * (lg2 + w * (lg4 + w * lg6));
  final t2 = z * (lg1 + w * (lg3 + w * (lg5 + w * lg7)));
  i |= j;
  final r = t2 + t1;
  if (i > 0) {
    final hfsq = 0.5 * f * f;
    if (k == 0) return f - (hfsq - s * (hfsq + r));
    return dk * ln2Hi - ((hfsq - (s * (hfsq + r) + dk * ln2Lo)) - f);
  } else {
    if (k == 0) return f - s * (f - r);
    return dk * ln2Hi - ((s * (f - r) - dk * ln2Lo) - f);
  }
}
