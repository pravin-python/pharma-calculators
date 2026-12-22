// Shared helpers for the group-B parity tests (not a test file itself).
import 'dart:convert';
import 'dart:io';

/// Returns null when equal, else a description of the first difference.
/// Non-finite doubles count as null (JSON), int and double compare as numbers, `ignoreExtra` keys may be
/// present only in the actual map.
String? diff(Object? e, Object? a, {double tol = 1e-9, Set<String> ignoreExtra = const {}, String path = ''}) {
  if (a is double && !a.isFinite) a = null;
  if (e == null || a == null) return (e == null && a == null) ? null : '$path: expected $e got $a';
  if (e is num && a is num) {
    final d = (e - a).abs();
    final scale = e.abs() > 1 ? e.abs() : 1.0;
    return d <= tol * scale ? null : '$path: expected $e got $a';
  }
  if (e is List && a is List) {
    if (e.length != a.length) return '$path: length ${e.length} vs ${a.length}';
    for (var i = 0; i < e.length; i++) {
      final r = diff(e[i], a[i], tol: tol, ignoreExtra: ignoreExtra, path: '$path[$i]');
      if (r != null) return r;
    }
    return null;
  }
  if (e is Map && a is Map) {
    for (final k in e.keys) {
      if (!a.containsKey(k)) return '$path.$k: missing';
      final r = diff(e[k], a[k], tol: tol, ignoreExtra: ignoreExtra, path: '$path.$k');
      if (r != null) return r;
    }
    for (final k in a.keys) {
      if (!e.containsKey(k) && !ignoreExtra.contains(k)) return '$path.$k: unexpected';
    }
    return null;
  }
  return e == a ? null : '$path: expected $e got $a';
}

List<dynamic> loadFixture(String name) => jsonDecode(File('test_fixtures/$name.json').readAsStringSync()) as List<dynamic>;

const Map<int, int> _cp1252 = {
  0x20AC: 0x80, 0x201A: 0x82, 0x0192: 0x83, 0x201E: 0x84, 0x2026: 0x85, 0x2020: 0x86, 0x2021: 0x87, 0x02C6: 0x88,
  0x2030: 0x89, 0x0160: 0x8A, 0x2039: 0x8B, 0x0152: 0x8C, 0x017D: 0x8E, 0x2018: 0x91, 0x2019: 0x92, 0x201C: 0x93,
  0x201D: 0x94, 0x2022: 0x95, 0x2013: 0x96, 0x2014: 0x97, 0x02DC: 0x98, 0x2122: 0x99, 0x0161: 0x9A, 0x203A: 0x9B,
  0x0153: 0x9C, 0x017E: 0x9E, 0x0178: 0x9F,
};

/// The captured corpora hold UTF-8 text that was decoded as Windows-1252 somewhere on the way ("â€”");
/// this undoes that so the strings compare with the engine's real text. Strings that are not mojibake pass through.
String fixMojibake(String s) {
  if (!s.runes.any((r) => r > 0x7f)) return s;
  final bytes = <int>[];
  for (final r in s.runes) {
    if (r < 0x100) {
      bytes.add(r);
    } else if (_cp1252.containsKey(r)) {
      bytes.add(_cp1252[r]!);
    } else {
      return s;
    }
  }
  try {
    return utf8.decode(bytes);
  } catch (_) {
    return s;
  }
}

Object? fixAll(Object? v) {
  if (v is String) return fixMojibake(v);
  if (v is List) return v.map(fixAll).toList();
  if (v is Map) return v.map((k, x) => MapEntry(k, fixAll(x)));
  return v;
}
