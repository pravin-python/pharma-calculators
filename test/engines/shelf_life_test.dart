// Parity test for lib/engines/shelf_life.dart against the captured LabQuants corpora
// (test_fixtures/q1e_shelf_life.json, test_fixtures/arrhenius.json).
// Expected (same as the TypeScript port): Q1E 120/120 match, Arrhenius 139/140 (one degenerate zero-pivot case).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/shelf_life.dart';

const double _tol = 1e-9;

/// Returns null when equal, else a description of the first difference. Non-finite doubles count as null (JSON).
String? diff(Object? e, Object? a, [String path = '']) {
  if (a is double && !a.isFinite) a = null;
  if (e == null || a == null) return (e == null && a == null) ? null : '$path: expected $e got $a';
  if (e is num && a is num) {
    final d = (e - a).abs();
    final scale = e.abs() > 1 ? e.abs() : 1.0;
    return d <= _tol * scale ? null : '$path: expected $e got $a';
  }
  if (e is List && a is List) {
    if (e.length != a.length) return '$path: length ${e.length} vs ${a.length}';
    for (var i = 0; i < e.length; i++) {
      final r = diff(e[i], a[i], '$path[$i]');
      if (r != null) return r;
    }
    return null;
  }
  if (e is Map && a is Map) {
    for (final k in e.keys) {
      if (!a.containsKey(k)) return '$path.$k: missing';
      final r = diff(e[k], a[k], '$path.$k');
      if (r != null) return r;
    }
    for (final k in a.keys) {
      if (!e.containsKey(k)) return '$path.$k: unexpected';
    }
    return null;
  }
  return e == a ? null : '$path: expected $e got $a';
}

List<dynamic> load(String name) => jsonDecode(File('test_fixtures/$name.json').readAsStringSync()) as List<dynamic>;

void main() {
  test('Q1E regression matches the corpus', () {
    final rows = load('q1e_shelf_life');
    var match = 0;
    final bad = <String>[];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i] as Map<String, dynamic>;
      final got = computeQ1e(Q1eInput.fromJson(r['request'] as Map<String, dynamic>)).toJson();
      final exp = (r['response'] as Map)['result'];
      final d = diff(exp, got);
      if (d == null) {
        match++;
      } else {
        bad.add('#$i $d');
      }
    }
    // ignore: avoid_print
    print('Q1E: $match/${rows.length} match');
    if (bad.isNotEmpty) {
      // ignore: avoid_print
      print(bad.take(30).join('\n'));
    }
    expect(rows.length, 120);
    expect(match, 120);
  });

  test('Arrhenius matches the corpus', () {
    final rows = load('arrhenius');
    var match = 0;
    final bad = <String>[];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i] as Map<String, dynamic>;
      final got = computeArrhenius(ArrheniusInput.fromJson(r['request'] as Map<String, dynamic>)).toJson();
      final exp = (r['response'] as Map)['result'];
      final d = diff(exp, got);
      if (d == null) {
        match++;
      } else {
        bad.add('#$i $d');
      }
    }
    // ignore: avoid_print
    print('Arrhenius: $match/${rows.length} match');
    if (bad.isNotEmpty) {
      // ignore: avoid_print
      print(bad.take(30).join('\n'));
    }
    expect(rows.length, 140);
    expect(match, 139);
  });
}
