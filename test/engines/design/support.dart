// Shared test helpers for the design-solver parity tests.
// Fixtures: test_fixtures/<engine>_design_cases.json.gz = JSON array of
//   {set: 'main'|'v2', request: <design request>, live: <LabQuants API result>, ts: <output of the TypeScript port>}.
// The `ts` field is the TypeScript solver's output for `request`, so Dart-vs-TS parity can be asserted 1:1.

import 'dart:convert';
import 'dart:io';

List<Map<String, dynamic>> loadCases(String engine) {
  final bytes = File('test_fixtures/${engine}_design_cases.json.gz').readAsBytesSync();
  final text = utf8.decode(gzip.decode(bytes));
  return (jsonDecode(text) as List).cast<Map<String, dynamic>>();
}

/// Round-trip through JSON so int/double and key-order details match what the fixtures contain.
dynamic normalize(Object? v) => jsonDecode(jsonEncode(v));

bool near(num a, num b, [double tol = 1e-9]) {
  if (a == b) return true;
  if (a.isNaN && b.isNaN) return true;
  final d = (a - b).abs();
  final m = [1.0, a.abs().toDouble(), b.abs().toDouble()].reduce((x, y) => x > y ? x : y);
  return d <= tol * m;
}

/// Deep equality with relative numeric tolerance. Map key ORDER is compared when [ordered] is true.
bool deepEq(Object? a, Object? b, {double tol = 1e-9, bool ordered = false}) {
  if (a is num && b is num) return near(a, b, tol);
  if (a == null || b == null) return a == b;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!deepEq(a[i], b[i], tol: tol, ordered: ordered)) return false;
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    if (ordered && a.keys.join('\u0000') != b.keys.join('\u0000')) return false;
    for (final k in a.keys) {
      if (!b.containsKey(k)) return false;
      if (!deepEq(a[k], b[k], tol: tol, ordered: ordered)) return false;
    }
    return true;
  }
  return a == b;
}

/// First path at which two JSON values differ (debug aid), or null.
String? firstDiff(Object? a, Object? b, [String path = '', double tol = 1e-9]) {
  if (a is num && b is num) return near(a, b, tol) ? null : '$path: $a != $b';
  if (a == null || b == null) return a == b ? null : '$path: $a != $b';
  if (a is List && b is List) {
    if (a.length != b.length) return '$path: length ${a.length} != ${b.length}';
    for (var i = 0; i < a.length; i++) {
      final d = firstDiff(a[i], b[i], '$path[$i]', tol);
      if (d != null) return d;
    }
    return null;
  }
  if (a is Map && b is Map) {
    for (final k in {...a.keys, ...b.keys}) {
      if (!a.containsKey(k)) return '$path.$k: missing in first';
      if (!b.containsKey(k)) return '$path.$k: missing in second';
      final d = firstDiff(a[k], b[k], '$path.$k', tol);
      if (d != null) return d;
    }
    return null;
  }
  return a == b ? null : '$path: $a != $b';
}
