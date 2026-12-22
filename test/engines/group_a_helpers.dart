// Shared helpers for the group-A engine tests: fixture loading, JS-like coercion of captured request values,
// and an exact deep comparison of captured vs computed results.
import 'dart:convert';
import 'dart:io';

List<Map<String, dynamic>> loadFixture(String name) {
  final text = File('test_fixtures/$name.json').readAsStringSync();
  return (jsonDecode(text) as List).cast<Map<String, dynamic>>();
}

/// Coerce a captured request value to a finite number, or null (blank / non-numeric), like the TS callers do.
double? toNum(dynamic v) {
  if (v is num) return v.isFinite ? v.toDouble() : null;
  if (v is String) {
    final t = v.trim();
    if (t.isEmpty) return null;
    final n = double.tryParse(t);
    return (n != null && n.isFinite) ? n : null;
  }
  return null;
}

List<double?> toNumList(dynamic v) => v is List ? v.map(toNum).toList() : <double?>[];

/// Exact deep equality (numbers compared with ==, so 1 equals 1.0).
bool deepEq(dynamic a, dynamic b, [double tol = 0]) {
  if (a is num && b is num) {
    if (a == b) return true;
    if (tol == 0) return false;
    final scale = [1.0, a.abs().toDouble(), b.abs().toDouble()].reduce((x, y) => x > y ? x : y);
    return (a - b).abs() <= tol * scale;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final k in a.keys) {
      if (!b.containsKey(k) || !deepEq(a[k], b[k], tol)) return false;
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!deepEq(a[i], b[i], tol)) return false;
    }
    return true;
  }
  return a == b;
}

class Tally {
  /// Relative tolerance for numbers (0 = exact).
  final double tol;
  Tally([this.tol = 0]);
  int exact = 0;
  int total = 0;
  int matched = 0;
  final List<String> failures = [];

  void check(int index, dynamic expected, dynamic actual, [dynamic request]) {
    total++;
    if (deepEq(expected, actual)) exact++;
    if (deepEq(expected, actual, tol)) {
      matched++;
    } else if (failures.length < 5) {
      failures.add('#$index request=${jsonEncode(request)}\n  expected=${jsonEncode(expected)}\n  actual  =${jsonEncode(actual)}');
    }
  }

  String get summary => '$matched/$total matched ($exact bit-exact)${failures.isEmpty ? '' : '\n${failures.join('\n')}'}';
}
