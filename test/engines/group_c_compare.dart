// Shared helpers for the group C engine tests (fixture loading + deep comparison).
import 'dart:convert';
import 'dart:io';

List<Map<String, dynamic>> loadCorpus(String name) {
  final raw = jsonDecode(File('test_fixtures/$name.json').readAsStringSync()) as List;
  return raw.cast<Map<String, dynamic>>();
}

/// Deep comparison of a captured LabQuants result against the Dart engine output.
/// Numbers match within [rel] relative tolerance; NaN / Infinity read as null (JSON);
/// a missing key equals null. Returns null when equal, otherwise a description.
String? deepDiff(dynamic expected, dynamic actual, {double rel = 1e-9, String path = r'$'}) {
  if (actual is double && !actual.isFinite) actual = null;
  if (expected == null && actual == null) return null;
  if (expected is num && actual is num) {
    final a = expected.toDouble();
    final b = actual.toDouble();
    if (a == b) return null;
    final scale = a.abs() > b.abs() ? a.abs() : b.abs();
    return (a - b).abs() <= rel * scale ? null : '$path: expected $a got $b';
  }
  if (expected is Map && actual is Map) {
    final keys = {...expected.keys, ...actual.keys};
    for (final k in keys) {
      final d = deepDiff(expected[k], actual[k], rel: rel, path: '$path.$k');
      if (d != null) return d;
    }
    return null;
  }
  if (expected is List && actual is List) {
    if (expected.length != actual.length) return '$path: length ${expected.length} vs ${actual.length}';
    for (var i = 0; i < expected.length; i++) {
      final d = deepDiff(expected[i], actual[i], rel: rel, path: '$path[$i]');
      if (d != null) return d;
    }
    return null;
  }
  if (expected == actual) return null;
  return '$path: expected ${jsonEncode(expected)} got ${actual is num || actual is String || actual == null ? jsonEncode(actual) : actual.runtimeType}';
}

/// Runs every record through [engine] and returns (matches, total, first mismatches).
({int match, int total, List<String> misses}) runCorpus(
  String name,
  dynamic Function(Map<String, dynamic> request) engine, {
  double rel = 1e-9,
  bool Function(Map<String, dynamic> rec)? skip,
}) {
  final recs = loadCorpus(name);
  var match = 0;
  var total = 0;
  final misses = <String>[];
  for (var i = 0; i < recs.length; i++) {
    final rec = recs[i];
    final resp = rec['response'] as Map<String, dynamic>;
    if (!resp.containsKey('result')) continue; // HTTP-level failures carry no result
    if (skip != null && skip(rec)) continue;
    total++;
    final req = (rec['request'] as Map).cast<String, dynamic>();
    dynamic actual;
    try {
      actual = engine(req);
      // round-trip through JSON so doubles/ints/NaN behave like the wire format
      actual = jsonDecode(jsonEncode(actual, toEncodable: (o) => o is double && !o.isFinite ? null : o));
    } catch (e) {
      misses.add('#$i threw $e');
      continue;
    }
    final d = deepDiff(resp['result'], actual, rel: rel);
    if (d == null) {
      match++;
    } else {
      misses.add('#$i $d');
    }
  }
  return (match: match, total: total, misses: misses);
}
