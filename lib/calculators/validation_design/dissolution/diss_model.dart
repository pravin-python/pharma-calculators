// State of the Dissolution validation design sheet. Same idea as the assay model: a JSON-style form map holding
// the typed text, converted by [toRequest] to the solver request. Once calculated, edits re-solve (debounced).
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../engines/design/diss_design_solver.dart';
import '../../../engines/protocol/protocol_build.dart';
import '../../../engines/protocol/protocol_design_examples.dart';
import '../../../ui/ui.dart' show parseNum;
import '../common/ad_protocol.dart';
import '../common/ad_widgets.dart';

enum DissTab { prep, params, glass, sol, flow }

const dissTabLabels = ['Preparations', 'Parameters', 'Glassware', 'Designed solutions', 'Preparation flow'];

String _t(Object? v) => v == null ? '' : (v is num ? fmt(v, 6) : v.toString());

List<String> _levels(Object? s) => [for (final x in parseList('$s')) fmt(x, 6)];

Map<String, dynamic> formFromRequest(Map<String, dynamic> r) {
  final p = r['params'] as Map, g = r['glassware'] as Map, d = r['diss'] as Map, std = r['std'] as Map;
  return {
    'product': r['productName'],
    'protocolNo': r['protocolNo'],
    'actives': [for (final a in r['actives'] as List) {'id': a['id'], 'name': a['name'], 'potency': _t(a['potencyPct']), 'conv': _t(a['convFactor'])}],
    'strengths': [
      for (final s in r['strengths'] as List)
        {
          'id': s['id'],
          'name': s['name'],
          'avgWt': _t(s['avgWtMg']),
          'placebo': _t(s['placeboMg']),
          'claims': {for (final e in (s['labelClaim'] as Map).entries) e.key: _t(e.value)},
          'dilA': _t(s['dilA']),
          'dilV': _t(s['dilV']),
        }
    ],
    'valId': r['valStrengthId'],
    'medium': d['medium'], 'mediumVol': _t(d['mediumVolumeMl']), 'apparatus': d['apparatus'], 'vessels': _t(d['vesselsPerBath']),
    'rpm': _t(d['rpm']), 'timeMin': _t(d['timeMin']), 'q': _t(d['qPct']), 'withdraw': _t(d['withdrawMl']),
    'stdW': {for (final e in (std['weights'] as Map).entries) e.key: _t(e.value)},
    'stdFlask': _t(std['flaskMl']),
    'stdDil': [for (final x in std['dilutions'] as List) {'aliquot': _t(x['aliquotMl']), 'to': _t(x['toVolumeMl'])}],
    'p': {
      'sstOn': p['sstOn'], 'sstN': _t(p['sstN']), 'specOn': p['specOn'],
      'linOn': p['linOn'], 'lin': _levels(p['linLevelsStr']), 'linSrc': p['linSrc'],
      'mpOn': p['mpOn'], 'mpN': _t(p['mpN']), 'mpPer': p['mpPerStr'],
      'ipOn': p['ipOn'], 'ipN': _t(p['ipN']), 'ipPer': p['ipPerStr'],
      'accOn': p['accOn'], 'acc': _levels(p['accLevelsStr']), 'accReps': _t(p['accReps']), 'accMode': p['accMode'],
      'rangeOn': p['rangeOn'], 'rangeN': _t(p['rangeN']),
      'robOn': p['robOn'], 'robDConds': _t(p['robDConds']), 'robDUnits': _t(p['robDUnits']), 'robHConds': _t(p['robHConds']), 'robHUnits': _t(p['robHUnits']),
      'filtOn': p['filtOn'], 'filtFilters': _t(p['filtFilters']), 'filtUnits': _t(p['filtUnits']), 'stabOn': p['stabOn'],
    },
    'g': {
      'pipettes': (g['pipettes'] as List).join(', '),
      'flasks': (g['flasks'] as List).join(', '),
      'maxFlask': _t(g['maxFlaskMl']), 'minPipette': _t(g['minPipetteMl']), 'allowGrad': g['allowGrad'], 'gradMax': _t(g['gradMaxMl']),
      'apiMin': _t(g['apiMin']), 'apiMax': _t(g['apiMax']), 'balMin': _t(g['balMin']), 'tol': _t(g['tol']), 'applyPotency': p['applyPotency'],
      'linStockMl': '', 'linFactor': '', 'accStockMl': '', 'accPipette': '',
    },
  };
}

Map<String, dynamic> exampleForm() => formFromRequest(dissolutionDesignExample());

Map<String, dynamic> clearedForm(Map<String, dynamic> keep) {
  final f = jsonDecode(jsonEncode(keep)) as Map<String, dynamic>;
  f['product'] = '';
  f['protocolNo'] = '';
  f['actives'] = [
    {'id': 'a1', 'name': '', 'potency': '100', 'conv': '1'}
  ];
  f['strengths'] = [
    {'id': 's1', 'name': '', 'avgWt': '', 'placebo': '', 'claims': {'a1': ''}, 'dilA': '', 'dilV': ''}
  ];
  f['valId'] = 's1';
  f['stdW'] = {'a1': ''};
  f['stdFlask'] = '100';
  f['stdDil'] = <Map<String, dynamic>>[];
  return f;
}

class DissDesignModel extends ChangeNotifier {
  DissDesignModel({this.store}) : f = exampleForm();

  final FormStore? store;
  Map<String, dynamic> f;
  DissTab tab = DissTab.prep;
  final Set<String> closed = {};
  List<String> errors = [];
  String? error;

  Map<String, dynamic>? calcReq;
  DissDesignResult? result;
  BuiltProtocol? _protocol;
  Timer? _debounce;

  Map<String, dynamic> get p => f['p'] as Map<String, dynamic>;
  Map<String, dynamic> get g => f['g'] as Map<String, dynamic>;
  List<Map<String, dynamic>> list(String k) => (f[k] as List).cast<Map<String, dynamic>>();
  bool get calculated => result != null;

  List<DissSolution> get solutions => result == null ? const [] : (result!.solutions.values.toList()..sort((a, b) => a.order.compareTo(b.order)));

  BuiltProtocol? get protocol {
    if (_protocol == null && calcReq != null) {
      try {
        _protocol = buildFromDesign(DesignKind.dissolution, calcReq!);
      } catch (_) {}
    }
    return _protocol;
  }

  Future<void> restore() async {
    final s = await store?.load();
    if (s == null || s['actives'] is! List || s['p'] is! Map || s['g'] is! Map) return;
    f = s;
    _clearResult();
    notifyListeners();
  }

  void _clearResult() {
    calcReq = null;
    result = null;
    _protocol = null;
    error = null;
    errors = [];
    _debounce?.cancel();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void edit(VoidCallback mutate) {
    mutate();
    store?.save(f);
    if (calculated) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 500), () {
        if (validate().isEmpty && _solve()) notifyListeners();
      });
    }
    notifyListeners();
  }

  void setTab(DissTab t) {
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

  void loadExample() {
    f = exampleForm();
    _clearResult();
    tab = DissTab.prep;
    store?.save(f);
    notifyListeners();
  }

  void clear() {
    f = clearedForm(f);
    _clearResult();
    tab = DissTab.prep;
    store?.remove();
    notifyListeners();
  }

  String _newId(String prefix, List<Map<String, dynamic>> items) {
    var n = items.length + 1;
    while (items.any((e) => e['id'] == '$prefix$n')) {
      n++;
    }
    return '$prefix$n';
  }

  void addActive() => edit(() {
        final id = _newId('a', list('actives'));
        list('actives').add({'id': id, 'name': '', 'potency': '100', 'conv': '1'});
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
      });

  void addStrength() => edit(() => list('strengths').add({
        'id': _newId('s', list('strengths')), 'name': '', 'avgWt': '', 'placebo': '',
        'claims': {for (final a in list('actives')) a['id'] as String: ''}, 'dilA': '', 'dilV': '',
      }));

  void removeStrength(int i) => edit(() {
        if (list('strengths').length < 2) return;
        final id = list('strengths').removeAt(i)['id'];
        if (f['valId'] == id) f['valId'] = list('strengths').first['id'];
      });

  void addStep() => edit(() => list('stdDil').add({'aliquot': '', 'to': ''}));
  void addLevel(String key) => edit(() => (p[key] as List).add(''));

  // ---- request ------------------------------------------------------------------------------------------------

  double? _n(Object? s) => parseNum(s?.toString());
  double _d(Object? s, double d) => _n(s) ?? d;

  Map<String, dynamic> toRequest() => {
        'productName': (f['product'] as String).trim(),
        'protocolNo': (f['protocolNo'] as String).trim(),
        'actives': [for (final a in list('actives')) {'id': a['id'], 'name': (a['name'] as String).trim(), 'potencyPct': _d(a['potency'], 100), 'convFactor': _d(a['conv'], 1)}],
        'strengths': [
          for (final s in list('strengths'))
            {
              'id': s['id'],
              'name': (s['name'] as String).trim(),
              'avgWtMg': _d(s['avgWt'], 0),
              'placeboMg': _n(s['placebo']),
              'labelClaim': {for (final a in list('actives')) a['id'] as String: _d((s['claims'] as Map)[a['id']], 0)},
              'dilA': _n(s['dilA']),
              'dilV': _n(s['dilV']),
            }
        ],
        'valStrengthId': f['valId'],
        'diss': {
          'medium': f['medium'], 'mediumVolumeMl': _d(f['mediumVol'], 900), 'apparatus': f['apparatus'], 'rpm': _d(f['rpm'], 50),
          'timeMin': _d(f['timeMin'], 30), 'qPct': _d(f['q'], 80), 'withdrawMl': _d(f['withdraw'], 10), 'vesselsPerBath': _d(f['vessels'], 6),
        },
        'std': {
          'weights': {for (final a in list('actives')) a['id'] as String: _d((f['stdW'] as Map)[a['id']], 0)},
          'flaskMl': _d(f['stdFlask'], 100),
          'dilutions': [
            for (final x in list('stdDil'))
              if (_d(x['aliquot'], 0) > 0 && _d(x['to'], 0) > 0) {'aliquotMl': _d(x['aliquot'], 0), 'toVolumeMl': _d(x['to'], 0)}
          ],
        },
        'params': {
          'sstOn': p['sstOn'], 'sstN': _d(p['sstN'], 2), 'specOn': p['specOn'],
          'linOn': p['linOn'], 'linLevelsStr': [for (final x in p['lin'] as List) if ((x as String).trim().isNotEmpty) x].join(', '), 'linSrc': p['linSrc'],
          'mpOn': p['mpOn'], 'mpN': _d(p['mpN'], 6), 'mpPerStr': p['mpPer'],
          'ipOn': p['ipOn'], 'ipN': _d(p['ipN'], 6), 'ipPerStr': p['ipPer'],
          'accOn': p['accOn'], 'accLevelsStr': [for (final x in p['acc'] as List) if ((x as String).trim().isNotEmpty) x].join(', '), 'accReps': _d(p['accReps'], 3), 'accMode': p['accMode'],
          'rangeOn': p['rangeOn'], 'rangeN': _d(p['rangeN'], 6),
          'robOn': p['robOn'], 'robDConds': _d(p['robDConds'], 5), 'robDUnits': _d(p['robDUnits'], 6), 'robHConds': _d(p['robHConds'], 5), 'robHUnits': _d(p['robHUnits'], 1),
          'filtOn': p['filtOn'], 'filtFilters': _d(p['filtFilters'], 3), 'filtUnits': _d(p['filtUnits'], 1), 'stabOn': p['stabOn'],
          'applyPotency': g['applyPotency'],
        },
        'glassware': {
          'pipettes': () {
            final l = parseList(g['pipettes'] as String);
            return l.isEmpty ? <double>[1, 2, 5, 10] : l;
          }(),
          'flasks': () {
            final l = parseList(g['flasks'] as String);
            return l.isEmpty ? <double>[10, 25, 50, 100] : l;
          }(),
          'maxFlaskMl': _d(g['maxFlask'], 100), 'allowGrad': g['allowGrad'], 'gradMaxMl': _d(g['gradMax'], 10),
          'tol': _d(g['tol'], 2), 'apiMin': _d(g['apiMin'], 10), 'apiMax': _d(g['apiMax'], 250),
          'balMin': _n(g['balMin']), 'minPipetteMl': _n(g['minPipette']),
        },
      };

  DissOverrides overrides() => DissOverrides(
        linStockVolumeMl: _n(g['linStockMl']),
        linStockFactor: _n(g['linFactor']),
        accStockVolumeMl: _n(g['accStockMl']),
        accPipette100Ml: _n(g['accPipette']),
      );

  List<String> validate() {
    final out = <String>[];
    final r = toRequest();
    final acts = (r['actives'] as List).cast<Map>();
    for (var i = 0; i < acts.length; i++) {
      final a = acts[i];
      final n = (a['name'] as String).isEmpty ? 'Active ${i + 1}' : a['name'];
      if ((a['name'] as String).isEmpty) out.add('Active ${i + 1}: enter a name.');
      if (!((a['potencyPct'] as double) > 0)) out.add('$n: potency must be above 0.');
      if (!(((r['std'] as Map)['weights'] as Map)[a['id']] > 0)) out.add('$n: enter the weight in the standard.');
    }
    final ss = (r['strengths'] as List).cast<Map>();
    for (var i = 0; i < ss.length; i++) {
      final n = (ss[i]['name'] as String).isEmpty ? 'Strength ${i + 1}' : ss[i]['name'];
      if ((ss[i]['name'] as String).isEmpty) out.add('Strength ${i + 1}: enter a name.');
      if (!((ss[i]['avgWtMg'] as double) > 0)) out.add('$n: enter the average unit weight.');
      if (!((ss[i]['labelClaim'] as Map).values.any((v) => (v as double) > 0))) out.add('$n: enter the label claim.');
    }
    if (!(((r['diss'] as Map)['mediumVolumeMl'] as double) > 0)) out.add('Enter the medium volume.');
    if (!(((r['std'] as Map)['flaskMl'] as double) > 0)) out.add('Enter the primary standard flask volume.');
    final pr = r['params'] as Map;
    if (pr['linOn'] == true && (pr['linLevelsStr'] as String).isEmpty) out.add('Linearity needs at least one level.');
    if ((pr['accOn'] == true || pr['rangeOn'] == true) && (pr['accLevelsStr'] as String).isEmpty) out.add('Accuracy / range needs at least one level.');
    return out;
  }

  bool _solve() {
    try {
      final req = toRequest();
      result = solveDissDesign(DissDesignRequest.fromJson(req), overrides: overrides());
      calcReq = req;
      _protocol = null;
      error = null;
      return true;
    } catch (e) {
      error = 'The design could not be calculated: $e';
      return false;
    }
  }

  bool calculate() {
    errors = validate();
    error = null;
    if (errors.isNotEmpty) {
      notifyListeners();
      return false;
    }
    final ok = _solve();
    if (ok) tab = DissTab.sol;
    notifyListeners();
    return ok;
  }
}
