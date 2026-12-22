/// The text a validation screen holds, in the shape the engines take it: a tree of Maps / Lists whose leaves are
/// the strings typed. Fields are addressed by dotted path ('stdAreas.0', 'filters.1.name').
library;

import 'package:flutter/foundation.dart';

/// Editable input tree with Example / Clear support. Every change notifies the listening screen.
class Wire extends ChangeNotifier {
  /// [example] is the sample data. Clear blanks every text leaf of it except the keys in [keep] (settings such as
  /// limits and decimals) - or, when [blank] is given, restores exactly that tree. A new wire starts blank, as the
  /// original screens do; Example fills it.
  Wire(Map<String, dynamic> example, {this.keep = const {}, Map<String, dynamic>? blank})
      : _example = example,
        _blank = blank,
        data = _copy(blank ?? _blankOf(example, keep, '')) as Map<String, dynamic>;

  final Map<String, dynamic> _example;
  final Map<String, dynamic>? _blank;
  final Set<String> keep;
  Map<String, dynamic> data;

  static dynamic _copy(dynamic v) => v is Map
      ? {for (final e in v.entries) e.key as String: _copy(e.value)}
      : v is List
          ? [for (final x in v) _copy(x)]
          : v;

  static dynamic _blankOf(dynamic v, Set<String> keep, String key) => v is Map
      ? {for (final e in v.entries) e.key as String: _blankOf(e.value, keep, e.key as String)}
      : v is List
          ? [for (final x in v) _blankOf(x, keep, key)]
          : (keep.contains(key) || v is! String ? v : '');

  static dynamic _step(dynamic node, String seg) => node is List ? node[int.parse(seg)] : (node as Map)[seg];

  dynamic _at(String path) {
    dynamic n = data;
    for (final s in path.split('.')) {
      if (n == null) return null;
      n = _step(n, s);
    }
    return n;
  }

  /// The text at [path] ('' when absent).
  String text(String path) => (_at(path) ?? '').toString();

  /// The list at [path].
  List<dynamic> list(String path) => (_at(path) as List?) ?? const [];

  /// Sets the leaf (or replaces the node) at [path].
  void set(String path, dynamic value) {
    final segs = path.split('.');
    dynamic n = data;
    for (var i = 0; i < segs.length - 1; i++) {
      n = _step(n, segs[i]);
    }
    if (n is List) {
      n[int.parse(segs.last)] = value;
    } else {
      (n as Map)[segs.last] = value;
    }
    notifyListeners();
  }

  /// Appends a blank copy of the last row of the list at [path]; keys in [keepKeys] keep their text.
  void addRow(String path, {Set<String> keepKeys = const {}}) {
    final rows = list(path);
    if (rows.isEmpty) return;
    set(path, [...rows, _blankOf(_copy(rows.last), keepKeys, '')]);
  }

  /// Drops the last row of the list at [path] while more than [min] remain.
  void removeLastRow(String path, {int min = 1}) {
    final rows = list(path);
    if (rows.length > min) set(path, rows.sublist(0, rows.length - 1));
  }

  void loadExample() {
    data = _copy(_example) as Map<String, dynamic>;
    notifyListeners();
  }

  void clear() {
    data = (_blank != null ? _copy(_blank) : _blankOf(_example, keep, '')) as Map<String, dynamic>;
    notifyListeners();
  }
}
