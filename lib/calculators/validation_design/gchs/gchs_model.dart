import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../engines/design/gchs_design_solver.dart';
import '../../../engines/protocol/protocol_build.dart';
import '../../../engines/protocol/protocol_design_examples.dart';
import '../../../ui/ui.dart' show parseNum;

/// Compact number text: 300 -> "300", 0.33 -> "0.33", null -> "".
String gFmt(num? v) {
  if (v == null || (v is double && !v.isFinite)) return '';
  if (v == v.roundToDouble()) return v.toInt().toString();
  return double.parse(v.toStringAsFixed(4)).toString();
}

List<double> gParseList(String s) =>
    s.split(RegExp(r'[,;\s]+')).map((e) => double.tryParse(e)).whereType<double>().where((x) => x > 0).toList();

/// One residual solvent with its standard-preparation inputs.
class SolventRow {
  SolventRow(this.id, {this.name = '', this.cls = '2', this.limit = '', this.purity = '100', this.loq = '', this.lod = '', this.weight = '', this.stockFlask = '100', this.aliquot = '5'});
  final String id;
  String name, cls, limit, purity, loq, lod, weight, stockFlask, aliquot;
  bool get valid => name.trim().isNotEmpty && (parseNum(limit) ?? 0) > 0;
}

/// State of the GC-HS validation design sheet. Everything is held as text; [toRequest] builds the design request JSON
/// consumed by the engine (solveGchs / buildFromDesign).
class GchsModel extends ChangeNotifier {
  GchsModel() {
    loadExample(calculate: false);
  }

  int tab = 0;
  String productName = '', protocolNo = '';
  List<SolventRow> solvents = [];
  String sampleMg = '', sampleVol = '', mode = 'flask', sampleVial = '', placebo = '';
  bool separate = false;
  String stdFlask = '', stdVial = '', mixFlask = '';
  List<List<String>> dilutions = [];
  final Map<String, String> p = {};
  final Map<String, bool> on = {};
  final Map<String, String> gw = {};
  bool allowGrad = false;

  GchsDesignResult? result;
  String? error;
  bool busy = false;
  String filter = 'all';
  int openVersion = 0;
  bool allOpen = true;
  int _counter = 100;
  Timer? _timer;

  bool get calculated => result != null;
  String newId() => 'v${_counter++}';
  List<SolventRow> get valid => solvents.where((s) => s.valid).toList();

  double? n(String s) => parseNum(s);

  // ------------------------------------------------------------------ editing
  void edit(void Function() f) {
    f();
    notifyListeners();
    if (calculated) {
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 600), calculate);
    }
  }

  void setTab(int i) {
    tab = i;
    notifyListeners();
  }

  void setFilter(String f) {
    filter = f;
    notifyListeners();
  }

  void toggleAll(bool open) {
    allOpen = open;
    openVersion++;
    notifyListeners();
  }

  // ------------------------------------------------------------------ derived numbers
  double? sampleConc(SolventRow s) {
    final l = n(s.limit), m = n(sampleMg), v = n(sampleVol);
    if (l == null || m == null || v == null || v <= 0) return null;
    return l * m / 1000 / v;
  }

  double? loqPpm(SolventRow s) => n(s.loq) ?? ((n(s.limit) ?? 0) * (n(p['loqPct'] ?? '') ?? 10) / 100);
  double? lodPpm(SolventRow s) => n(s.lod) ?? ((loqPpm(s) ?? 0) * (n(p['lodRatio'] ?? '') ?? 0.33));

  double dilutionFactor() {
    var f = 1.0;
    for (final d in dilutions) {
      final a = n(d[0]), t = n(d[1]);
      if (a != null && t != null && t > 0) f *= a / t;
    }
    return f;
  }

  /// Standard concentration in the vial (ug/mL) for a solvent, or null when inputs are missing.
  double? stdConc(SolventRow s) {
    final w = n(s.weight), fl = n(separate ? s.stockFlask : stdFlask);
    if (w == null || fl == null || fl <= 0) return null;
    var c = w * (n(s.purity) ?? 100) / 100 * 1000 / fl * dilutionFactor();
    if (separate) {
      final a = n(s.aliquot), mf = n(mixFlask);
      if (a == null || mf == null || mf <= 0) return null;
      c *= a / mf;
    }
    return c;
  }

  // ------------------------------------------------------------------ request
  double _d(String? s, double def) => parseNum(s ?? '') ?? def;

  Map<String, dynamic> toRequest() {
    final vs = valid;
    return {
      'productName': productName,
      'protocolNo': protocolNo,
      'solvents': [
        for (final s in vs)
          {'id': s.id, 'name': s.name.trim(), 'ichClass': s.cls, 'limitPpm': _d(s.limit, 0), 'purityPct': _d(s.purity, 100), 'loqPpm': n(s.loq), 'lodPpm': n(s.lod)}
      ],
      'sample': {'sampleMg': _d(sampleMg, 0), 'volumeMl': _d(sampleVol, 0), 'mode': mode, 'vialMl': _d(sampleVial, 5), 'placeboMg': n(placebo)},
      'std': {
        'weights': {for (final s in vs) s.id: _d(s.weight, 0)},
        'flaskMl': _d(stdFlask, 100),
        'dilutions': [
          for (final d in dilutions) {'aliquotMl': _d(d[0], 1), 'toVolumeMl': _d(d[1], 100)}
        ],
        'vialMl': _d(stdVial, 5),
        'individual': separate,
        'stockFlaskMl': {for (final s in vs) s.id: _d(s.stockFlask, 100)},
        'aliquotMl': {for (final s in vs) s.id: _d(s.aliquot, 5)},
        'mixFlaskMl': _d(mixFlask, 100),
      },
      'params': {
        for (final k in on.keys) k: on[k],
        for (final k in p.keys) k: (k == 'linLevelsStr' || k == 'accLevelsStr' || k == 'linSrc') ? p[k] : _d(p[k], 0),
        'specPlacebo': false,
        'accLoq': true,
      },
      'glassware': {
        'pipettes': gParseList(gw['pipettes'] ?? ''),
        'flasks': gParseList(gw['flasks'] ?? ''),
        'maxFlaskMl': _d(gw['maxFlaskMl'], 100),
        'allowGrad': allowGrad,
        'gradMaxMl': _d(gw['gradMaxMl'], 10),
        'tol': _d(gw['tol'], 2),
        'tolLoq': _d(gw['tolLoq'], 10),
        'solvMin': _d(gw['solvMin'], 20),
        'solvMax': _d(gw['solvMax'], 2000),
        'balMin': n(gw['balMin'] ?? ''),
      },
    };
  }

  void loadJson(Map<String, dynamic> j) {
    productName = j['productName'] as String;
    protocolNo = j['protocolNo'] as String;
    final std = j['std'] as Map, sm = j['sample'] as Map;
    solvents = [
      for (final s in j['solvents'] as List)
        SolventRow(s['id'] as String,
            name: s['name'] as String,
            cls: s['ichClass'] as String,
            limit: gFmt(s['limitPpm'] as num),
            purity: gFmt(s['purityPct'] as num),
            loq: gFmt(s['loqPpm'] as num?),
            lod: gFmt(s['lodPpm'] as num?),
            weight: gFmt((std['weights'] as Map)[s['id']] as num?),
            stockFlask: gFmt((std['stockFlaskMl'] as Map)[s['id']] as num?),
            aliquot: gFmt((std['aliquotMl'] as Map)[s['id']] as num?))
    ];
    sampleMg = gFmt(sm['sampleMg'] as num);
    sampleVol = gFmt(sm['volumeMl'] as num);
    mode = sm['mode'] as String;
    sampleVial = gFmt(sm['vialMl'] as num);
    placebo = gFmt(sm['placeboMg'] as num?);
    separate = std['individual'] as bool;
    stdFlask = gFmt(std['flaskMl'] as num);
    stdVial = gFmt(std['vialMl'] as num);
    mixFlask = gFmt(std['mixFlaskMl'] as num);
    dilutions = [
      for (final d in std['dilutions'] as List) [gFmt(d['aliquotMl'] as num), gFmt(d['toVolumeMl'] as num)]
    ];
    p.clear();
    on.clear();
    (j['params'] as Map).forEach((k, v) {
      if (v is bool) {
        on[k as String] = v;
      } else {
        p[k as String] = v is num ? gFmt(v) : '$v';
      }
    });
    final g = j['glassware'] as Map;
    gw
      ..clear()
      ..addAll({
        'pipettes': (g['pipettes'] as List).map((e) => gFmt(e as num)).join(', '),
        'flasks': (g['flasks'] as List).map((e) => gFmt(e as num)).join(', '),
        'maxFlaskMl': gFmt(g['maxFlaskMl'] as num),
        'gradMaxMl': gFmt(g['gradMaxMl'] as num),
        'tol': gFmt(g['tol'] as num),
        'tolLoq': gFmt(g['tolLoq'] as num),
        'solvMin': gFmt(g['solvMin'] as num),
        'solvMax': gFmt(g['solvMax'] as num),
        'balMin': gFmt(g['balMin'] as num?),
      });
    allowGrad = g['allowGrad'] as bool;
  }

  void loadExample({bool calculate = true}) {
    _timer?.cancel();
    loadJson(gchsDesignExample());
    result = null;
    error = null;
    filter = 'all';
    if (calculate) {
      this.calculate();
    } else {
      notifyListeners();
    }
  }

  void clear() {
    _timer?.cancel();
    loadJson(gchsDesignExample());
    productName = '';
    protocolNo = '';
    solvents = [SolventRow(newId())];
    sampleMg = '';
    sampleVol = '';
    placebo = '';
    dilutions = [
      ['1', '100']
    ];
    for (final k in on.keys.toList()) {
      on[k] = false;
    }
    result = null;
    error = null;
    tab = 0;
    filter = 'all';
    notifyListeners();
  }

  // ------------------------------------------------------------------ solve
  /// Returns true on success.
  bool calculate({bool jump = false}) {
    _timer?.cancel();
    try {
      final req = GchsDesignRequest.fromJson(toRequest());
      for (final s in valid) {
        if ((n(s.weight) ?? 0) <= 0) throw Exception('Enter the standard weight for ${s.name}.');
      }
      result = solveGchs(req);
      error = null;
      if (jump) {
        tab = 3;
        filter = 'all';
      }
    } catch (e) {
      error = '$e'.replaceFirst('Exception: ', '');
      result = null;
    }
    notifyListeners();
    return result != null;
  }

  BuiltProtocol protocol() {
    final b = buildFromDesign(DesignKind.gchs, toRequest());
    b.doc.protocolNumber = protocolNo;
    return b;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
