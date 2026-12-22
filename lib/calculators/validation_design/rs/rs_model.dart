import 'package:flutter/foundation.dart';

import '../../../engines/design/js_compat.dart';
import '../../../engines/design/rs_design_solver.dart';
import '../../../engines/protocol/protocol_build.dart';
import '../../../engines/protocol/protocol_design_examples.dart';
import '../../../ui/ui.dart' show parseNum;

/// One impurity row of the form: name + limit / LOQ / LOD / purity / factor as typed.
class RsImpRow {
  RsImpRow(this.id, this.name, {this.limit = '', this.loq = '', this.lod = '', this.purity = '100', this.factor = '1'});
  final String id;
  String name, limit, loq, lod, purity, factor;
}

String _s(Object? v) => v == null ? '' : jsNum(v as num);

/// State of the Related Substances validation design screen (form + solver result), held as typed text.
class RsModel extends ChangeNotifier {
  RsModel() {
    loadFrom(rsDesignExample());
  }

  // ---- form state ----
  final Map<String, String> f = {}; // scalar fields as typed
  final Map<String, bool> sw = {}; // switches
  List<List<String>> testDil = [], stdDil = []; // [aliquot mL, into flask mL]
  List<RsImpRow> imps = [];
  List<String> linLevels = [], recLevels = [];
  List<double> pipettes = [], flasks = [];
  String approach = 'balanced';
  final Map<String, List<String>> manual = {}; // stock id (or 'API') -> [weight, flask]
  int _impSeq = 0;

  // ---- result / view state ----
  RsResult? result;
  RsRequest? solvedReq;
  bool stale = false;
  String? error;
  int tab = 0;
  String solFilter = 'all', solText = '', flowFilter = 'all';
  bool showAllSolutions = false;
  final Set<String> expanded = {};

  bool get calculated => result != null;

  // ------------------------------------------------------------------------------------------ load / clear
  void loadFrom(Map<String, dynamic> m) {
    f
      ..clear()
      ..['apiName'] = (m['apiName'] ?? '') as String
      ..['productName'] = (m['productName'] ?? '') as String;
    for (final k in ['testEquivMg', 'testFlaskMl', 'stdWeightMg', 'stdFlaskMl', 'stdPotencyPct', 'stdConvFactor', 'designSpecPct']) {
      f[k] = _s(m[k]);
    }
    List<List<String>> dil(Object? v) => [for (final d in (v as List? ?? [])) [_s((d as Map)['aliquotMl']), _s(d['toVolumeMl'])]];
    testDil = dil(m['testDilutions']);
    stdDil = dil(m['stdDilutions']);
    imps = [];
    for (final e in (m['impurities'] as List)) {
      final i = e as Map;
      imps.add(RsImpRow(i['id'] as String, (i['name'] ?? '') as String,
          limit: _s(i['specLimit']), loq: _s(i['loqPct']), lod: _s(i['lodPct']), purity: _s(i['purityPct']), factor: _s(i['convFactor'])));
    }
    _impSeq = imps.length;
    final g = m['glassware'] as Map;
    for (final k in ['minPipetteMl', 'maxFlaskMl', 'gradMaxMl', 'tolLoqPct', 'tolLevelPct', 'minWeightMg', 'maxWeightMg', 'balanceMinMg', 'balanceUMg', 'maxUPct']) {
      f[k] = _s(g[k]);
    }
    pipettes = [for (final x in g['pipettes'] as List) (x as num).toDouble()];
    flasks = [for (final x in g['flasks'] as List) (x as num).toDouble()];
    sw['allowGrad'] = g['allowGrad'] as bool;
    sw['tuneWeights'] = g['tuneWeights'] as bool;
    final st = m['studies'] as Map;
    for (final k in ['sysPrecInj', 'loqPct', 'lodRatio', 'unknownLodPct', 'indivPct', 'specSpikePct', 'mpPct', 'mpReps', 'ipPct', 'ipReps', 'recReps', 'robPct', 'robN', 'stabPct']) {
      f[k] = _s(st[k]);
    }
    for (final k in ['sysPrecOn', 'loqOn', 'linOn', 'recOn', 'mpOn', 'ipOn', 'robOn', 'stabOn', 'indivOn', 'specSpikeOn', 'stabAsIs']) {
      sw[k] = st[k] as bool;
    }
    linLevels = [for (final x in st['linLevels'] as List) _s(x)];
    recLevels = [for (final x in st['recLevels'] as List) _s(x)];
    approach = m['approach'] as String;
    sw['autoSizeForStudy'] = m['autoSizeForStudy'] as bool;
    sw['useSeparateApiStock'] = m['useSeparateApiStock'] as bool;
    manual.clear();
    result = null;
    solvedReq = null;
    stale = false;
    error = null;
    expanded.clear();
    showAllSolutions = false;
    solFilter = 'all';
    solText = '';
    flowFilter = 'all';
    tab = 0;
  }

  void loadExample() {
    loadFrom(rsDesignExample());
    notifyListeners();
  }

  void clear() => loadExample();

  // ------------------------------------------------------------------------------------------ editing
  void _touch() {
    if (calculated) stale = true;
    notifyListeners();
  }

  void setF(String k, String v) {
    f[k] = v;
    _touch();
  }

  void setSw(String k, bool v) {
    sw[k] = v;
    _touch();
  }

  void setApproach(String a) {
    approach = a;
    _touch();
  }

  void setTab(int i) {
    tab = i;
    notifyListeners();
  }

  void mutate(void Function() fn) {
    fn();
    _touch();
  }

  void addImpurity() {
    _impSeq += 1;
    final letter = String.fromCharCode('A'.codeUnitAt(0) + (imps.length % 26));
    imps.add(RsImpRow('imp_${DateTime.now().microsecondsSinceEpoch}_$_impSeq', 'Impurity $letter', limit: '0.2', purity: '100', factor: '1'));
    _touch();
  }

  void removeImpurity(int i) {
    manual.remove(imps[i].id);
    imps.removeAt(i);
    _touch();
  }

  void toggleGlass(bool pipette, double v) {
    final l = pipette ? pipettes : flasks;
    l.contains(v) ? l.remove(v) : l.add(v);
    l.sort();
    _touch();
  }

  void setGlassText(bool pipette, String text) {
    final l = [for (final p in text.split(RegExp(r'[,;\s]+'))) if ((parseNum(p) ?? 0) > 0) parseNum(p)!]..sort();
    if (pipette) {
      pipettes = l;
    } else {
      flasks = l;
    }
    _touch();
  }

  // ------------------------------------------------------------------------------------------ derived numbers
  double _n(String k, double d) => parseNum(f[k]) ?? d;
  List<RsDilution> _dils(List<List<String>> l) => [for (final r in l) RsDilution(parseNum(r[0]) ?? 0, parseNum(r[1]) ?? 0)];

  double get testConcUgMl => chainConc(_n('testEquivMg', 0), 100, 1, _n('testFlaskMl', 0), _dils(testDil));
  double get stdStockUgMl => chainConc(_n('stdWeightMg', 0), _n('stdPotencyPct', 100), _n('stdConvFactor', 1), _n('stdFlaskMl', 0), []);
  double get stdWorkUgMl => chainConc(_n('stdWeightMg', 0), _n('stdPotencyPct', 100), _n('stdConvFactor', 1), _n('stdFlaskMl', 0), _dils(stdDil));
  double stepConc(List<List<String>> dils, double start, int k) {
    var c = start;
    for (var i = 0; i <= k; i++) {
      final a = parseNum(dils[i][0]) ?? 0, v = parseNum(dils[i][1]) ?? 0;
      c = v > 0 ? c * a / v : double.nan;
    }
    return c;
  }

  int get studiesOn => ['sysPrecOn', 'specOn', 'loqOn', 'linOn', 'mpOn', 'ipOn', 'recOn', 'robOn', 'stabOn'].where(studyOn).length;
  bool studyOn(String k) => k == 'specOn' ? (sw['indivOn']! || sw['specSpikeOn']!) : sw[k]!;

  // ------------------------------------------------------------------------------------------ request / solve
  Map<String, dynamic> toRequest() {
    double n(String k, double d) => _n(k, d);
    double? nn(String k) => parseNum(f[k]);
    List<double> lv(List<String> l) => [for (final x in l) if ((parseNum(x) ?? 0) > 0) parseNum(x)!];
    List<Map<String, dynamic>> dl(List<List<String>> l) => [
          for (final r in l) {'aliquotMl': parseNum(r[0]) ?? 0, 'toVolumeMl': parseNum(r[1]) ?? 0}
        ];
    final existing = <String, dynamic>{};
    for (final i in imps) {
      final m = manual[i.id];
      if (m == null) continue;
      final w = parseNum(m[0]), v = parseNum(m[1]);
      final prev = result?.updatedImpurityStocks[i.id];
      if (w == null || v == null) continue;
      existing[i.id] = {'weightMg': w, 'volumeMl': v, 'potencyPct': parseNum(i.purity) ?? 100, 'convFactor': parseNum(i.factor) ?? 1, 'isAutoDesigned': false, 'makeTimes': prev?.makeTimes ?? 1};
    }
    Map<String, dynamic>? api;
    final am = manual['API'];
    if (am != null && sw['useSeparateApiStock']! && parseNum(am[0]) != null && parseNum(am[1]) != null) {
      api = {'weightMg': parseNum(am[0]), 'volumeMl': parseNum(am[1]), 'potencyPct': n('stdPotencyPct', 100), 'convFactor': n('stdConvFactor', 1), 'isAutoDesigned': false, 'makeTimes': result?.updatedApiStock?.makeTimes ?? 1};
    }
    return {
      'apiName': f['apiName'],
      'productName': f['productName'],
      'testEquivMg': n('testEquivMg', 0),
      'testFlaskMl': n('testFlaskMl', 0),
      'testDilutions': dl(testDil),
      'stdWeightMg': n('stdWeightMg', 0),
      'stdFlaskMl': n('stdFlaskMl', 0),
      'stdPotencyPct': n('stdPotencyPct', 100),
      'stdConvFactor': n('stdConvFactor', 1),
      'stdDilutions': dl(stdDil),
      'designSpecPct': n('designSpecPct', 0.1),
      'impurities': [
        for (final i in imps)
          {'id': i.id, 'name': i.name, 'rrt': null, 'rrf': null, 'specLimit': parseNum(i.limit) ?? 0, 'loqPct': parseNum(i.loq), 'lodPct': parseNum(i.lod), 'purityPct': parseNum(i.purity) ?? 100, 'convFactor': parseNum(i.factor) ?? 1}
      ],
      'glassware': {
        'pipettes': pipettes,
        'minPipetteMl': n('minPipetteMl', 1),
        'flasks': flasks,
        'maxFlaskMl': n('maxFlaskMl', 100),
        'allowGrad': sw['allowGrad'],
        'gradMaxMl': n('gradMaxMl', 10),
        'tuneWeights': sw['tuneWeights'],
        'tolLoqPct': n('tolLoqPct', 10),
        'tolLevelPct': n('tolLevelPct', 2),
        'minWeightMg': n('minWeightMg', 2.5),
        'maxWeightMg': n('maxWeightMg', 25),
        'balanceMinMg': nn('balanceMinMg'),
        'balanceUMg': n('balanceUMg', 0.02),
        'maxUPct': n('maxUPct', 2),
      },
      'studies': {
        'sysPrecOn': sw['sysPrecOn'], 'sysPrecInj': n('sysPrecInj', 6),
        'loqOn': sw['loqOn'], 'linOn': sw['linOn'], 'linLevels': lv(linLevels), 'recLevels': lv(recLevels), 'recOn': sw['recOn'], 'recReps': n('recReps', 3),
        'mpOn': sw['mpOn'], 'mpReps': n('mpReps', 6), 'mpPct': n('mpPct', 100),
        'loqPct': n('loqPct', 0.05), 'lodRatio': n('lodRatio', 0.33), 'unknownLodPct': nn('unknownLodPct'),
        'indivOn': sw['indivOn'], 'indivPct': n('indivPct', 100), 'specSpikeOn': sw['specSpikeOn'], 'specSpikePct': n('specSpikePct', 100),
        'ipOn': sw['ipOn'], 'ipPct': n('ipPct', 100), 'ipReps': n('ipReps', 6),
        'robOn': sw['robOn'], 'robPct': n('robPct', 100), 'robN': n('robN', 6),
        'stabOn': sw['stabOn'], 'stabPct': n('stabPct', 100), 'stabAsIs': sw['stabAsIs'],
      },
      'approach': approach,
      'autoSizeForStudy': sw['autoSizeForStudy'],
      'useSeparateApiStock': sw['useSeparateApiStock'],
      'existingApiStock': api,
      'existingStocks': existing,
    };
  }

  /// First blocking input problem, or null.
  String? validate() {
    for (final k in ['testEquivMg', 'testFlaskMl', 'stdWeightMg', 'stdFlaskMl', 'stdPotencyPct']) {
      if ((parseNum(f[k]) ?? 0) <= 0) return 'Enter a positive number for ${_label[k]}.';
    }
    if (imps.isEmpty) return 'Add at least one impurity.';
    for (final i in imps) {
      if (i.name.trim().isEmpty) return 'Every impurity needs a name.';
      if ((parseNum(i.limit) ?? 0) <= 0) return 'Enter a limit % for ${i.name}.';
    }
    if (pipettes.isEmpty || flasks.isEmpty) return 'Select at least one pipette and one flask size.';
    return null;
  }

  static const _label = {'testEquivMg': 'the sample equivalent to API', 'testFlaskMl': 'the primary flask', 'stdWeightMg': 'the standard weight', 'stdFlaskMl': 'the stock flask', 'stdPotencyPct': 'the standard potency'};

  bool calculate() {
    final bad = validate();
    if (bad != null) {
      error = bad;
      notifyListeners();
      return false;
    }
    try {
      final req = RsRequest.fromJson(toRequest());
      result = solveRs(req);
      solvedReq = req;
      stale = false;
      error = null;
      expanded.clear();
      return true;
    } catch (e) {
      error = 'The design could not be calculated: $e';
      return false;
    } finally {
      notifyListeners();
    }
  }

  /// Reset every manual stock back to the automatic design (and recalculate).
  void resetStocksToAuto() {
    manual.clear();
    calculate();
  }

  void setManual(String id, {String? weight, String? flask}) {
    final cur = manual[id] ?? _currentStock(id);
    manual[id] = [weight ?? cur[0], flask ?? cur[1]];
    notifyListeners();
  }

  List<String> _currentStock(String id) {
    final s = id == 'API' ? result?.updatedApiStock : result?.updatedImpurityStocks[id];
    return [s == null ? '' : jsNum(s.weightMg), s == null ? '' : jsNum(s.volumeMl)];
  }

  // ------------------------------------------------------------------------------------------ protocol
  BuiltProtocol protocol() => buildFromDesign(DesignKind.rs, toRequest());

  void setSolFilter(String v) {
    solFilter = v;
    notifyListeners();
  }

  void setSolText(String v) {
    solText = v;
    notifyListeners();
  }

  void setFlowFilter(String v) {
    flowFilter = v;
    notifyListeners();
  }

  void toggleExpanded(String id) {
    expanded.contains(id) ? expanded.remove(id) : expanded.add(id);
    notifyListeners();
  }

  void toggleAllExpanded(List<String> ids) {
    if (expanded.length >= ids.length) {
      expanded.clear();
    } else {
      expanded.addAll(ids);
    }
    notifyListeners();
  }

  void toggleShowAll() {
    showAllSolutions = !showAllSolutions;
    notifyListeners();
  }
}
