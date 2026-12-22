// Assay design: form <-> request conversion and the example / blank forms.
import 'dart:convert';

import '../../../engines/protocol/protocol_design_examples.dart';
import '../common/ad_widgets.dart';

String _t(Object? v) => v == null ? '' : (v is num ? fmt(v, 6) : v.toString());

Map<String, dynamic> _step(Object? a, Object? b) => {'aliquot': _t(a), 'to': _t(b)};

/// Form of a solver request (the captured examples).
Map<String, dynamic> formFromRequest(Map<String, dynamic> r) {
  final p = r['params'] as Map, g = r['glassware'] as Map;
  List<String> lv(Object? l) => [for (final x in (l as List)) _t(x)];
  return {
    'type': p['productType'],
    'product': r['productName'],
    'protocolNo': r['protocolNo'],
    'actives': [for (final a in r['actives'] as List) {'id': a['id'], 'name': a['name'], 'potency': _t(a['potencyPct']), 'conv': _t(a['convFactor'])}],
    'strengths': [
      for (final s in r['strengths'] as List)
        {
          'id': s['id'],
          'name': s['name'],
          'avgWt': _t(s['avgWeightMg']),
          'placebo': _t(s['placeboWeightMg']),
          'claims': {for (final e in (s['labelClaims'] as Map).entries) e.key: _t(e.value)},
          'cuFlask': _t(s['cuFlaskMl']),
          'cuAl': _t(s['cuDilAliquot']),
          'cuDil': _t(s['cuDilFlask']),
        }
    ],
    'valId': r['valStrengthId'],
    'refId': r['testRefActiveId'],
    'testEquiv': _t(r['testEquivMg']),
    'testFlask': _t(r['testFlaskMl']),
    'testDil': [for (final d in r['testDilutions'] as List) _step(d['aliquotMl'], d['toVolumeMl'])],
    'stdW': {for (final e in (r['stdWeights'] as Map).entries) e.key: _t(e.value)},
    'stdFlask': _t(r['stdFlaskMl']),
    'stdDil': [for (final d in r['stdDilutions'] as List) _step(d['aliquotMl'], d['toVolumeMl'])],
    'imps': [for (final i in r['impurities'] as List) {'id': i['id'], 'name': i['name'], 'of': i['ofActiveId'], 'potency': _t(i['potencyPct']), 'conv': _t(i['convFactor'])}],
    'p': {
      'sstOn': p['sstOn'], 'sstCount': _t(p['sstCount']),
      'specOn': p['specOn'], 'specSpike': _t(p['specSpikePct']), 'specIndiv': p['specIndiv'], 'specPlacebo': p['specPlacebo'],
      'linOn': p['linOn'], 'lin': lv(p['linLevels']), 'linSrc': p['linSource'],
      'mpOn': p['mpOn'], 'mpCount': _t(p['mpCount']), 'mpPer': p['mpPerStrength'],
      'ipOn': p['ipOn'], 'ipCount': _t(p['ipCount']),
      'accOn': p['accOn'], 'acc': lv(p['accLevels']), 'accReps': _t(p['accReps']), 'accMode': p['accMode'], 'accCorners': p['accPerStrengthCorners'],
      'applyPotency': p['applyPotency'],
      'rangeOn': p['rangeOn'], 'rangeCount': _t(p['rangeCount']),
      'robOn': p['robOn'], 'robConds': _t(p['robConditions']), 'robReps': _t(p['robReps']),
      'filtOn': p['filtOn'], 'filtFilters': _t(p['filtFilters']), 'stabOn': p['stabOn'],
      'cuOn': p['cuOn'], 'cuUnits': _t(p['cuUnits']), 'cuFlask': _t(p['cuFlaskMl']), 'cuAl': _t(p['cuDilAliquot']), 'cuDil': _t(p['cuDilFlask']),
    },
    'g': {
      'pipettes': (g['pipettes'] as List).join(', '),
      'flasks': (g['flasks'] as List).join(', '),
      'maxFlask': _t(g['maxFlaskMl']), 'minPipette': _t(g['minPipetteMl']), 'tol': _t(g['tolPct']),
      'apiMin': _t(g['apiMinMg']), 'apiMax': _t(g['apiMaxMg']), 'impMin': _t(g['impMinMg']), 'impMax': _t(g['impMaxMg']),
      'balMin': _t(g['balanceMinMg']), 'allowGrad': g['allowGrad'], 'gradMax': _t(g['gradMaxMl']),
    },
  };
}

Map<String, dynamic> exampleFormulationForm() => formFromRequest(assayDesignExample());

Map<String, dynamic> exampleApiForm() {
  final f = formFromRequest(assayDesignExample());
  f['type'] = 'API';
  f['product'] = 'Paracetamol (API)';
  f['protocolNo'] = 'VAL-ASSAY-API-001';
  f['actives'] = [
    {'id': 'a1', 'name': 'Paracetamol', 'potency': '99.8', 'conv': '1'}
  ];
  f['strengths'] = [
    {'id': 's1', 'name': 'API 1', 'avgWt': '100', 'placebo': '', 'claims': {'a1': '100'}, 'cuFlask': '', 'cuAl': '', 'cuDil': ''}
  ];
  f['valId'] = 's1';
  f['refId'] = 'a1';
  f['stdW'] = {'a1': '50'};
  f['imps'] = [
    {'id': 'i1', 'name': '4-Aminophenol', 'of': 'a1', 'potency': '100', 'conv': '1'}
  ];
  final p = f['p'] as Map<String, dynamic>;
  p['specPlacebo'] = false;
  p['mpPer'] = false;
  p['cuOn'] = false;
  return f;
}

/// Blank form (defaults of glassware / parameters kept).
Map<String, dynamic> clearedForm(String type, [Map<String, dynamic>? keep]) {
  final f = jsonDecode(jsonEncode(keep ?? exampleFormulationForm())) as Map<String, dynamic>;
  f['type'] = type;
  f['product'] = '';
  f['protocolNo'] = '';
  f['actives'] = [
    {'id': 'a1', 'name': '', 'potency': '100', 'conv': '1'}
  ];
  f['strengths'] = [
    {'id': 's1', 'name': '', 'avgWt': '', 'placebo': '', 'claims': {'a1': ''}, 'cuFlask': '', 'cuAl': '', 'cuDil': ''}
  ];
  f['valId'] = 's1';
  f['refId'] = 'a1';
  f['testEquiv'] = '';
  f['testFlask'] = '';
  f['testDil'] = <Map<String, dynamic>>[];
  f['stdW'] = {'a1': ''};
  f['stdFlask'] = '';
  f['stdDil'] = <Map<String, dynamic>>[];
  f['imps'] = <Map<String, dynamic>>[];
  (f['p'] as Map<String, dynamic>)['productType'] = type;
  return f;
}
