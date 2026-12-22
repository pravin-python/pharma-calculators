/// The state of a related-substances screen: the very request map the engine takes (every field is the text
/// typed), edited by path ('stdAreas.0', 'impurities.1.name'). Example / Clear / Import just swap parts of it.
library;

import 'package:flutter/widgets.dart';

typedef Json = Map<String, dynamic>;

/// A copy of [ex] with every typed value cleared, except the settings whose key is listed in [keep]
/// (limits, decimals, factor type ...). Rows and lists keep their length, so a cleared form is ready to type in.
dynamic blankWire(dynamic ex, List<String> keep, [String key = '']) {
  if (ex is List) return [for (final x in ex) blankWire(x, keep, key)];
  if (ex is Map) return <String, dynamic>{for (final e in ex.entries) e.key as String: blankWire(e.value, keep, e.key as String)};
  if (ex is String) return keep.contains(key) ? ex : '';
  return ex;
}

dynamic _deepCopy(dynamic v) => v is List ? [for (final x in v) _deepCopy(x)] : (v is Map ? <String, dynamic>{for (final e in v.entries) e.key as String: _deepCopy(e.value)} : v);

class RsWire extends ChangeNotifier {
  RsWire(this._example, this._keep) : v = blankWire(_example(), _keep) as Json;

  final Json Function() _example;
  final List<String> _keep;

  /// The request map handed to the engine.
  Json v;

  dynamic get(String path) {
    dynamic cur = v;
    for (final k in path.split('.')) {
      if (cur is Map) {
        cur = cur[k];
      } else if (cur is List) {
        final i = int.tryParse(k);
        cur = i != null && i >= 0 && i < cur.length ? cur[i] : null;
      } else {
        return null;
      }
    }
    return cur;
  }

  /// The text at [path] ('' when missing).
  String text(String path) => (get(path) ?? '').toString();

  /// Number of entries of the list at [path].
  int count(String path) => (get(path) as List?)?.length ?? 0;

  void set(String path, String val) {
    final keys = path.split('.');
    dynamic cur = v;
    for (var n = 0; n < keys.length - 1; n++) {
      cur = cur is List ? cur[int.parse(keys[n])] : cur[keys[n]];
    }
    final last = keys.last;
    if (cur is List) {
      final i = int.parse(last);
      while (cur.length <= i) {
        cur.add('');
      }
      cur[i] = val;
    } else {
      (cur as Map)[last] = val;
    }
    notifyListeners();
  }

  void replaceRows(String path, List<dynamic> rows) {
    final keys = path.split('.');
    dynamic cur = v;
    for (var n = 0; n < keys.length - 1; n++) {
      cur = cur is List ? cur[int.parse(keys[n])] : cur[keys[n]];
    }
    if (cur is List) {
      cur[int.parse(keys.last)] = rows;
    } else {
      (cur as Map)[keys.last] = rows;
    }
    notifyListeners();
  }

  /// Appends a blank copy of the last row of the list at [path] (its category / rf / factor settings survive).
  void addRow(String path) {
    final rows = List<dynamic>.of(get(path) as List);
    if (rows.isEmpty) return;
    replaceRows(path, [...rows, blankWire(_deepCopy(rows.last), const ['category', 'rf', 'factor'])]);
  }

  void removeRow(String path) {
    final rows = List<dynamic>.of(get(path) as List);
    if (rows.isNotEmpty) replaceRows(path, rows.sublist(0, rows.length - 1));
  }

  void example() {
    v = _example();
    notifyListeners();
  }

  void clear() {
    v = blankWire(_example(), _keep) as Json;
    notifyListeners();
  }
}

/// Gives the bound fields below access to the screen's [RsWire]; they rebuild when it changes.
class WireScope extends InheritedNotifier<RsWire> {
  const WireScope({super.key, required RsWire wire, required super.child}) : super(notifier: wire);
  static RsWire of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<WireScope>()!.notifier!;
}
