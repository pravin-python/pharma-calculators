// State of the Assay validation design sheet. The form is a JSON-style map whose numbers are kept as the
// strings the user typed (so typing "5." never gets reformatted); [toRequest] converts it to the solver request.
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../engines/design/assay_design_solver.dart';
import '../../../engines/protocol/protocol_build.dart';
import '../../../ui/ui.dart' show parseNum;
import '../common/ad_protocol.dart';
import '../common/ad_widgets.dart';
import 'assay_forms.dart';

enum AssayTab { prep, params, glass, sol, bench }

const assayTabLabels = ['Preparations', 'Parameters', 'Glassware', 'Designed solutions', 'Bench SOP'];

class AssayDesignModel extends ChangeNotifier {
  AssayDesignModel({this.store}) : f = exampleFormulationForm();

  final FormStore? store;
  Map<String, dynamic> f;
  AssayTab tab = AssayTab.prep;
  final Set<String> closed = {};
  List<String> errors = [];

  Map<String, dynamic>? calcReq;
  String _calcJson = '';
  AssayDesignResult? result;
  BuiltProtocol? protocol;
  String? error;

  /// Manual pins per solution code: `flask`, `w:activeId`, `v:sourceId` -> text (raw text).
  final Map<String, Map<String, String>> ov = {};

  bool get api => f['type'] == 'API';
  Map<String, dynamic> get p => f['p'] as Map<String, dynamic>;
  Map<String, dynamic> get g => f['g'] as Map<String, dynamic>;
  List<Map<String, dynamic>> list(String k) => (f[k] as List).cast<Map<String, dynamic>>();
  bool get calculated => result != null;
  bool get stale => calcReq != null && _calcJson != jsonEncode(toRequest());

  Future<void> restore() async {
    final s = await store?.load();
    if (s == null || s['actives'] is! List || s['p'] is! Map || s['g'] is! Map) return;
    f = s;
    _reset();
    notifyListeners();
  }

  void _reset() {
    calcReq = null;
    _calcJson = '';
    result = null;
    protocol = null;
    error = null;
    errors = [];
    ov.clear();
  }

  /// Any edit of the form: `mutate()` then notify + persist.
  void edit(VoidCallback mutate) {
    mutate();
    store?.save(f);
    notifyListeners();
  }

  void setTab(AssayTab t) {
    tab = t;
    notifyListeners();
  }

  void toggleSection(String id) {
    if (!closed.remove(id)) closed.add(id);
    notifyListeners();
  }

  void setAllSections(Iterable<String> ids, bool open) {
    open ? closed.removeAll(ids) : closed.addAll(ids);
    notifyListeners();
  }

  void loadExample({bool? asApi}) {
    f = (asApi ?? api) ? exampleApiForm() : exampleFormulationForm();
    _reset();
    tab = AssayTab.prep;
    store?.save(f);
    notifyListeners();
  }

  void clear() {
    f = clearedForm(api ? 'API' : 'Formulation', f);
    _reset();
    tab = AssayTab.prep;
    store?.remove();
    notifyListeners();
  }

  void setType(String type) => edit(() {
        f['type'] = type;
        p['productType'] = type;
        if (type == 'API') {
          p['specPlacebo'] = false;
          p['mpPer'] = false;
          p['cuOn'] = false;
        }
      });

  // ---- list helpers -------------------------------------------------------------------------------------------

  String _newId(String prefix, Iterable<Map<String, dynamic>> items) {
    var n = items.length + 1;
    while (items.any((e) => e['id'] == '$prefix$n')) {
      n++;
    }
    return '$prefix$n';
  }

  void addActive() => edit(() {
        final id = _newId('a', list('actives'));
        list('actives').add({'id': id, 'name': 'Active ${list('actives').length + 1}', 'potency': '100', 'conv': '1'});
        for (final s in list('strengths')) {
          (s['claims'] as Map)[id] = '';
        }
        (f['stdW'] as Map)[id] = '';
      });

  void removeActive(int i) => edit(() {
        if (list('actives').length < 2) return;
        final id = list('actives').removeAt(i)['id'];
        for (final s in list('strengths')) {
          (s['claims'] as Map).remove(id);
        }
        (f['stdW'] as Map).remove(id);
        list('imps').removeWhere((x) => x['of'] == id);
        if (f['refId'] == id) f['refId'] = list('actives').first['id'];
      });

  void addStrength() => edit(() {
        final id = _newId('s', list('strengths'));
        list('strengths').add({
          'id': id, 'name': '', 'avgWt': '', 'placebo': '',
          'claims': {for (final a in list('actives')) a['id'] as String: ''},
          'cuFlask': '', 'cuAl': '', 'cuDil': '',
        });
      });

  void removeStrength(int i) => edit(() {
        if (list('strengths').length < 2) return;
        final id = list('strengths').removeAt(i)['id'];
        if (f['valId'] == id) f['valId'] = list('strengths').first['id'];
      });

  void addImpurity() => edit(() => list('imps').add({'id': _newId('i', list('imps')), 'name': '', 'of': list('actives').first['id'], 'potency': '100', 'conv': '1'}));

  void addStep(String key) => edit(() => list(key).add({'aliquot': '', 'to': ''}));
  void addLevel(String key) => edit(() => (p[key] as List).add(''));

  // ---- request ------------------------------------------------------------------------------------------------

  double? _n(Object? s) => parseNum(s is String ? s : s?.toString());
  double _d(Object? s, [double d = 0]) => _n(s) ?? d;

  List<Map<String, dynamic>> _dils(String key) => [
        for (final d in list(key))
          if (_d(d['aliquot']) > 0 && _d(d['to']) > 0) {'aliquotMl': _d(d['aliquot']), 'toVolumeMl': _d(d['to'])}
      ];

  Map<String, dynamic> toRequest() => {
        'productName': (f['product'] as String).trim(),
        'protocolNo': (f['protocolNo'] as String).trim(),
        'actives': [for (final a in list('actives')) {'id': a['id'], 'name': (a['name'] as String).trim(), 'potencyPct': _d(a['potency']), 'convFactor': _d(a['conv'])}],
        'strengths': [
          for (final s in list('strengths'))
            {
              'id': s['id'],
              'name': (s['name'] as String).trim(),
              'avgWeightMg': _d(s['avgWt']),
              'placeboWeightMg': _n(s['placebo']),
              'labelClaims': {for (final a in list('actives')) a['id'] as String: _d((s['claims'] as Map)[a['id']])},
              'cuFlaskMl': _n(s['cuFlask']),
              'cuDilAliquot': _n(s['cuAl']),
              'cuDilFlask': _n(s['cuDil']),
            }
        ],
        'valStrengthId': f['valId'],
        'testRefActiveId': f['refId'],
        'testEquivMg': _d(f['testEquiv']),
        'testFlaskMl': _d(f['testFlask']),
        'testDilutions': _dils('testDil'),
        'stdWeights': {for (final a in list('actives')) a['id'] as String: _d((f['stdW'] as Map)[a['id']])},
        'stdFlaskMl': _d(f['stdFlask']),
        'stdDilutions': _dils('stdDil'),
        'impurities': [for (final i in list('imps')) {'id': i['id'], 'name': (i['name'] as String).trim(), 'ofActiveId': i['of'], 'potencyPct': _d(i['potency']), 'convFactor': _d(i['conv'])}],
        'params': {
          'sstOn': p['sstOn'], 'sstCount': _d(p['sstCount'], 2),
          'specOn': p['specOn'], 'specSpikePct': _d(p['specSpike'], 1), 'specIndiv': p['specIndiv'], 'specPlacebo': !api && p['specPlacebo'] == true,
          'linOn': p['linOn'], 'linLevels': parseList((p['lin'] as List).join(',')), 'linSource': p['linSrc'],
          'mpOn': p['mpOn'], 'mpCount': _d(p['mpCount'], 6), 'mpPerStrength': !api && p['mpPer'] == true,
          'ipOn': p['ipOn'], 'ipCount': _d(p['ipCount'], 6), 'ipPerStrength': false,
          'accOn': p['accOn'], 'accLevels': parseList((p['acc'] as List).join(',')), 'accReps': _d(p['accReps'], 3), 'accMode': p['accMode'],
          'accPerStrengthCorners': !api && p['accCorners'] == true,
          'applyPotency': p['applyPotency'],
          'rangeOn': p['rangeOn'], 'rangeCount': _d(p['rangeCount'], 6),
          'robOn': p['robOn'], 'robConditions': _d(p['robConds'], 6), 'robReps': _d(p['robReps'], 1),
          'filtOn': p['filtOn'], 'filtFilters': _d(p['filtFilters'], 3), 'stabOn': p['stabOn'],
          'cuOn': !api && p['cuOn'] == true, 'cuUnits': _d(p['cuUnits'], 10), 'cuFlaskMl': _d(p['cuFlask'], 100), 'cuDilAliquot': _d(p['cuAl'], 5), 'cuDilFlask': _d(p['cuDil'], 50),
          'productType': api ? 'API' : 'Formulation',
        },
        'glassware': {
          'pipettes': parseList(g['pipettes'] as String),
          'flasks': parseList(g['flasks'] as String),
          'maxFlaskMl': _d(g['maxFlask'], 100),
          'allowGrad': g['allowGrad'],
          'gradMaxMl': _d(g['gradMax'], 10),
          'tolPct': _d(g['tol'], 2),
          'apiMinMg': _d(g['apiMin'], 10), 'apiMaxMg': _d(g['apiMax'], 250),
          'impMinMg': _d(g['impMin'], 2.5), 'impMaxMg': _d(g['impMax'], 25),
          'balanceMinMg': _n(g['balMin']),
          'minPipetteMl': _n(g['minPipette']),
        },
      };

  /// Reasons the design cannot be calculated yet.
  List<String> validate() {
    final out = <String>[];
    final r = toRequest();
    if ((r['productName'] as String).isEmpty) out.add(api ? 'Enter the API / substance name.' : 'Enter the product name.');
    final acts = r['actives'] as List;
    for (var i = 0; i < acts.length; i++) {
      final a = acts[i] as Map;
      final n = (a['name'] as String).isEmpty ? 'Active ${i + 1}' : a['name'];
      if ((a['name'] as String).isEmpty) out.add('Active ${i + 1}: enter a name.');
      if (!((a['potencyPct'] as double) > 0)) out.add('$n: potency must be above 0.');
      if (!((a['convFactor'] as double) > 0)) out.add('$n: conversion factor must be above 0.');
      if (!(((r['stdWeights'] as Map)[a['id']] as double) > 0)) out.add('$n: enter the working standard weight.');
    }
    if (!api) {
      final ss = r['strengths'] as List;
      for (var i = 0; i < ss.length; i++) {
        final s = ss[i] as Map;
        final n = (s['name'] as String).isEmpty ? 'Strength ${i + 1}' : s['name'];
        if ((s['name'] as String).isEmpty) out.add('Strength ${i + 1}: enter a name.');
        if (!((s['avgWeightMg'] as double) > 0)) out.add('$n: enter the average unit weight.');
        if (!((((s['labelClaims'] as Map)[r['testRefActiveId']] ?? 0) as double) > 0)) out.add('$n: label claim of the reference active is required.');
      }
    }
    if (!((r['testEquivMg'] as double) > 0)) out.add(api ? 'Enter the API sample weight.' : 'Enter the test preparation "Powder equiv. to" weight.');
    if (!((r['testFlaskMl'] as double) > 0)) out.add('Enter the test preparation flask volume.');
    if (!((r['stdFlaskMl'] as double) > 0)) out.add('Enter the primary standard flask volume.');
    final gw = r['glassware'] as Map, pr = r['params'] as Map;
    if ((gw['flasks'] as List).isEmpty) out.add('Enter at least one volumetric flask size.');
    if ((gw['pipettes'] as List).isEmpty && gw['allowGrad'] != true) out.add('Enter at least one pipette or allow graduated pipettes.');
    if (pr['linOn'] == true && (pr['linLevels'] as List).isEmpty) out.add('Linearity needs at least one level.');
    if ((pr['accOn'] == true || pr['rangeOn'] == true) && (pr['accLevels'] as List).isEmpty) out.add('Accuracy / range needs at least one level.');
    return out;
  }

  /// Validates and solves. Returns true when a design was produced.
  bool calculate() {
    errors = validate();
    error = null;
    if (errors.isNotEmpty) {
      notifyListeners();
      return false;
    }
    calcReq = toRequest();
    _calcJson = jsonEncode(calcReq);
    ov.clear();
    protocol = null;
    if (!_solve()) {
      calcReq = null;
      notifyListeners();
      return false;
    }
    tab = AssayTab.sol;
    notifyListeners();
    return true;
  }

  DAOverrides overrides() {
    final out = <String, DAOverride>{};
    ov.forEach((code, m) {
      final o = DAOverride();
      final fl = parseNum(m['flask']);
      if (fl != null && fl > 0) o.finalVolumeMl = fl;
      m.forEach((k, v) {
        final x = parseNum(v);
        if (x == null) return;
        if (k.startsWith('w:')) (o.weights ??= {})[k.substring(2)] = x;
        if (k.startsWith('v:')) (o.vols ??= {})[k.substring(2)] = x;
      });
      out[code] = o;
    });
    return out;
  }

  bool _solve() {
    try {
      result = solveAssayDesign(AssayDesignRequest.fromJson(calcReq!), overrides());
      protocol ??= buildFromDesign(DesignKind.assay, calcReq!);
      return true;
    } catch (e) {
      result = null;
      error = 'The design could not be calculated: $e';
      return false;
    }
  }

  /// Pin a value of a solution (raw text; empty text = not pinned).
  void pin(String code, String key, String text) {
    ov.putIfAbsent(code, () => {})[key] = text;
    if (calcReq != null) _solve();
    notifyListeners();
  }

  bool isPinned(String code) => ov[code]?.values.any((v) => parseNum(v) != null) ?? false;

  int benchSub = 0;
  void openFlow() {
    tab = AssayTab.bench;
    benchSub = 1;
    notifyListeners();
  }

  void setBenchSub(int i) {
    benchSub = i;
    notifyListeners();
  }

  void resetOverrides([String? code]) {
    code == null ? ov.clear() : ov.remove(code);
    if (calcReq != null) _solve();
    notifyListeners();
  }
}
