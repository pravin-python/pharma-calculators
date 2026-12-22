import 'package:flutter/foundation.dart';

/// The text a screen holds, as the engines take it: a tree of Maps / Lists whose leaves are the strings typed.
/// Fields are addressed by dotted path ('stdAreas.0', 'apiStd.wt'). Example / Clear / Import swap or patch the
/// tree and every listener (the screen) rebuilds.
class Wire extends ChangeNotifier {
  /// [example] is the sample data; [keep] lists leaf keys that Clear leaves in place (settings such as limits).
  Wire(Map<String, dynamic> example, {this.keep = const {}, Map<String, dynamic>? empty})
      : _example = example,
        _blankForm = empty,
        data = _copy(example) as Map<String, dynamic>;

  /// A wire that starts cleared (what a screen shows when first opened); [loadExample] brings the sample data in.
  ///
  /// [empty] is the cleared form when it is not just the example with its text removed (e.g. fewer rows).
  Wire.blank(Map<String, dynamic> example, {this.keep = const {}, Map<String, dynamic>? empty})
      : _example = example,
        _blankForm = empty,
        data = _fresh(example, keep, empty);

  static Map<String, dynamic> _fresh(Map<String, dynamic> example, Set<String> keep, Map<String, dynamic>? empty) =>
      (empty != null ? _copy(empty) : _blank(example, keep, '')) as Map<String, dynamic>;

  final Map<String, dynamic> _example;
  final Map<String, dynamic>? _blankForm;
  final Set<String> keep;
  Map<String, dynamic> data;

  static dynamic _copy(dynamic v) => v is Map
      ? {for (final e in v.entries) e.key as String: _copy(e.value)}
      : v is List
          ? [for (final x in v) _copy(x)]
          : v;

  static dynamic _blank(dynamic v, Set<String> keep, String key) => v is Map
      ? {for (final e in v.entries) e.key as String: _blank(e.value, keep, e.key as String)}
      : v is List
          ? [for (final x in v) _blank(x, keep, key)]
          : (keep.contains(key) || v is! String ? v : '');

  dynamic _step(dynamic node, String seg) => node is List ? node[int.parse(seg)] : (node as Map)[seg];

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

  /// Sets the leaf at [path].
  void set(String path, String value) => _put(path, value);

  /// Replaces the list (or any node) at [path].
  void put(String path, dynamic value) => _put(path, value);

  void _put(String path, dynamic value) {
    final segs = path.split('.');
    dynamic n = data;
    for (var i = 0; i < segs.length - 1; i++) {
      n = _step(n, segs[i]);
    }
    final last = segs.last;
    if (n is List) {
      n[int.parse(last)] = value;
    } else {
      (n as Map)[last] = value;
    }
    notifyListeners();
  }

  /// Appends a blank copy of the last row of the list at [path] (keys in [keepKeys] keep their text).
  void addRow(String path, {Set<String> keepKeys = const {}}) {
    final rows = list(path);
    if (rows.isEmpty) return;
    final fresh = _blank(_copy(rows.last), keepKeys, '');
    _put(path, [...rows, fresh]);
  }

  void removeLastRow(String path, {int min = 1}) {
    final rows = list(path);
    if (rows.length > min) _put(path, rows.sublist(0, rows.length - 1));
  }

  void loadExample() {
    data = _copy(_example) as Map<String, dynamic>;
    notifyListeners();
  }

  void clear() {
    data = _fresh(_example, keep, _blankForm);
    notifyListeners();
  }

  /// A deep copy of the current tree (for Undo).
  Map<String, dynamic> snapshot() => _copy(data) as Map<String, dynamic>;

  void restore(Map<String, dynamic> s) {
    data = s;
    notifyListeners();
  }
}
