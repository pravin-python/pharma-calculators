// Purpose : Related-substances (organic impurities) validation design solver - Dart port of the TypeScript
//           rsDesignSolver.ts (LabQuants /v1/rs/design reconstruction): solution list, glassware volumes,
//           impurity stocks, concentrations, uncertainties, material requirements, bench instructions, notes/warnings.
// Corpus  : test_fixtures/rs_design_cases.json.gz (147 cases: 'main' + 'v2'; request / live API result / TS output).
// Result  : see test/engines/design/rs_design_solver_test.dart - Dart output == TS output for 147/147 cases and the
//           corpus metrics against the live API results equal those of the TS solver
//           (n=147: list 81, fv 8, comps 3, stocks 46, unc 3, conc 3, names 63, mat 3, bench 2, warn 21, all 3).
//
// Pure Dart, no Flutter imports, no packages. Behaviour (numerics, rounding, text) mirrors the TS reference exactly.

import 'dart:math' as math;

import 'js_compat.dart';

const String rsRawApi = 'RAW_API_STOCK';
const String rsRawStd = 'RAW_STD_SOLUTION';
const String rsApiAnalyte = 'API';
const String rsRawApiSep = 'RAW_API_SEP_STOCK';
String rsRawId(String impId) => 'RAW_STOCK_$impId';

const double _jsEpsilon = 2.220446049250313e-16; // Number.EPSILON

dynamic _n(double v) => v.isFinite ? v : null; // JSON.stringify: NaN / Infinity -> null

// ------------------------------------------------------------------------------------------------ request model
class RsImpurity {
  final String id;
  final String name;
  final double? rrt;
  final double? rrf;
  final double specLimit;
  final double? loqPct;
  final double? lodPct;
  final double purityPct;
  final double convFactor;
  RsImpurity({
    required this.id,
    required this.name,
    this.rrt,
    this.rrf,
    required this.specLimit,
    this.loqPct,
    this.lodPct,
    required this.purityPct,
    required this.convFactor,
  });
  factory RsImpurity.fromJson(Map j) => RsImpurity(
        id: j['id'] as String,
        name: j['name'] as String,
        rrt: jdn(j['rrt']),
        rrf: jdn(j['rrf']),
        specLimit: jd(j['specLimit']),
        loqPct: jdn(j['loqPct']),
        lodPct: jdn(j['lodPct']),
        purityPct: jd(j['purityPct']),
        convFactor: jd(j['convFactor']),
      );
}

class RsDilution {
  final double aliquotMl;
  final double toVolumeMl;
  RsDilution(this.aliquotMl, this.toVolumeMl);
  factory RsDilution.fromJson(Map j) => RsDilution(jd(j['aliquotMl']), jd(j['toVolumeMl']));
}

class RsGlassware {
  final List<double> pipettes;
  final double minPipetteMl;
  final List<double> flasks;
  final double maxFlaskMl;
  final bool allowGrad;
  final double gradMaxMl;
  final bool tuneWeights;
  final double tolLoqPct;
  final double tolLevelPct;
  final double minWeightMg;
  final double maxWeightMg;
  final double? balanceMinMg;
  final double balanceUMg;
  final double maxUPct;
  RsGlassware({
    required this.pipettes,
    required this.minPipetteMl,
    required this.flasks,
    required this.maxFlaskMl,
    required this.allowGrad,
    required this.gradMaxMl,
    required this.tuneWeights,
    required this.tolLoqPct,
    required this.tolLevelPct,
    required this.minWeightMg,
    required this.maxWeightMg,
    required this.balanceMinMg,
    required this.balanceUMg,
    required this.maxUPct,
  });
  factory RsGlassware.fromJson(Map j) => RsGlassware(
        pipettes: jdl(j['pipettes']),
        minPipetteMl: jd(j['minPipetteMl']),
        flasks: jdl(j['flasks']),
        maxFlaskMl: jd(j['maxFlaskMl']),
        allowGrad: jb(j['allowGrad']),
        gradMaxMl: jd(j['gradMaxMl']),
        tuneWeights: jb(j['tuneWeights']),
        tolLoqPct: jd(j['tolLoqPct']),
        tolLevelPct: jd(j['tolLevelPct']),
        minWeightMg: jd(j['minWeightMg']),
        maxWeightMg: jd(j['maxWeightMg']),
        balanceMinMg: jdn(j['balanceMinMg']),
        balanceUMg: jd(j['balanceUMg']),
        maxUPct: jd(j['maxUPct']),
      );
}

class RsStudies {
  final bool sysPrecOn;
  final double sysPrecInj;
  final bool loqOn;
  final bool linOn;
  final List<double> linLevels;
  final List<double> recLevels;
  final bool recOn;
  final double recReps;
  final bool mpOn;
  final double mpReps;
  final double mpPct;
  final double loqPct;
  final double lodRatio;
  final double? unknownLodPct;
  final bool indivOn;
  final double indivPct;
  final bool specSpikeOn;
  final double specSpikePct;
  final bool ipOn;
  final double ipPct;
  final double ipReps;
  final bool robOn;
  final double robPct;
  final double robN;
  final bool stabOn;
  final double stabPct;
  final bool stabAsIs;
  RsStudies({
    required this.sysPrecOn,
    required this.sysPrecInj,
    required this.loqOn,
    required this.linOn,
    required this.linLevels,
    required this.recLevels,
    required this.recOn,
    required this.recReps,
    required this.mpOn,
    required this.mpReps,
    required this.mpPct,
    required this.loqPct,
    required this.lodRatio,
    required this.unknownLodPct,
    required this.indivOn,
    required this.indivPct,
    required this.specSpikeOn,
    required this.specSpikePct,
    required this.ipOn,
    required this.ipPct,
    required this.ipReps,
    required this.robOn,
    required this.robPct,
    required this.robN,
    required this.stabOn,
    required this.stabPct,
    required this.stabAsIs,
  });
  factory RsStudies.fromJson(Map j) => RsStudies(
        sysPrecOn: jb(j['sysPrecOn']),
        sysPrecInj: jd(j['sysPrecInj']),
        loqOn: jb(j['loqOn']),
        linOn: jb(j['linOn']),
        linLevels: jdl(j['linLevels']),
        recLevels: jdl(j['recLevels']),
        recOn: jb(j['recOn']),
        recReps: jd(j['recReps']),
        mpOn: jb(j['mpOn']),
        mpReps: jd(j['mpReps']),
        mpPct: jd(j['mpPct']),
        loqPct: jd(j['loqPct']),
        lodRatio: jd(j['lodRatio']),
        unknownLodPct: jdn(j['unknownLodPct']),
        indivOn: jb(j['indivOn']),
        indivPct: jd(j['indivPct']),
        specSpikeOn: jb(j['specSpikeOn']),
        specSpikePct: jd(j['specSpikePct']),
        ipOn: jb(j['ipOn']),
        ipPct: jd(j['ipPct']),
        ipReps: jd(j['ipReps']),
        robOn: jb(j['robOn']),
        robPct: jd(j['robPct']),
        robN: jd(j['robN']),
        stabOn: jb(j['stabOn']),
        stabPct: jd(j['stabPct']),
        stabAsIs: jb(j['stabAsIs']),
      );
}

class RsStock {
  final double weightMg;
  final double volumeMl;
  final double? potencyPct;
  final double? convFactor;
  final bool? isAutoDesigned;
  final double? makeTimes;
  final Map<String, dynamic>? _raw; // `{...existing}` copies the original keys
  RsStock({
    required this.weightMg,
    required this.volumeMl,
    this.potencyPct,
    this.convFactor,
    this.isAutoDesigned,
    this.makeTimes,
    Map<String, dynamic>? raw,
  }) : _raw = raw;
  factory RsStock.fromJson(Map j) => RsStock(
        weightMg: jdn(j['weightMg']) ?? double.nan,
        volumeMl: jdn(j['volumeMl']) ?? double.nan,
        potencyPct: jdn(j['potencyPct']),
        convFactor: jdn(j['convFactor']),
        isAutoDesigned: j['isAutoDesigned'] as bool?,
        makeTimes: jdn(j['makeTimes']),
        raw: Map<String, dynamic>.from(j),
      );
  Map<String, dynamic> toJson() {
    final r = _raw;
    if (r != null) return Map<String, dynamic>.from(r);
    return {
      'weightMg': _n(weightMg),
      'volumeMl': _n(volumeMl),
      'potencyPct': potencyPct == null ? null : _n(potencyPct!),
      'convFactor': convFactor == null ? null : _n(convFactor!),
      'isAutoDesigned': isAutoDesigned,
      'makeTimes': makeTimes == null ? null : _n(makeTimes!),
    };
  }
}

class RsRequest {
  final String apiName;
  final String productName;
  final double testEquivMg;
  final double testFlaskMl;
  final List<RsDilution> testDilutions;
  final double stdWeightMg;
  final double stdFlaskMl;
  final double stdPotencyPct;
  final double stdConvFactor;
  final List<RsDilution> stdDilutions;
  final double designSpecPct;
  final List<RsImpurity> impurities;
  final RsGlassware glassware;
  final RsStudies studies;
  final String approach;
  final bool autoSizeForStudy;
  final bool useSeparateApiStock;
  final RsStock? existingApiStock;
  final Map<String, RsStock> existingStocks;
  RsRequest({
    required this.apiName,
    required this.productName,
    required this.testEquivMg,
    required this.testFlaskMl,
    required this.testDilutions,
    required this.stdWeightMg,
    required this.stdFlaskMl,
    required this.stdPotencyPct,
    required this.stdConvFactor,
    required this.stdDilutions,
    required this.designSpecPct,
    required this.impurities,
    required this.glassware,
    required this.studies,
    required this.approach,
    required this.autoSizeForStudy,
    required this.useSeparateApiStock,
    required this.existingApiStock,
    required this.existingStocks,
  });
  factory RsRequest.fromJson(Map j) {
    List<RsDilution> dl(Object? v) => (v as List).map((e) => RsDilution.fromJson(e as Map)).toList();
    final es = <String, RsStock>{};
    final raw = j['existingStocks'];
    if (raw is Map) {
      raw.forEach((k, v) => es[k as String] = RsStock.fromJson(v as Map));
    }
    final ea = j['existingApiStock'];
    return RsRequest(
      apiName: (j['apiName'] as String?) ?? '',
      productName: (j['productName'] as String?) ?? '',
      testEquivMg: jd(j['testEquivMg']),
      testFlaskMl: jd(j['testFlaskMl']),
      testDilutions: dl(j['testDilutions']),
      stdWeightMg: jd(j['stdWeightMg']),
      stdFlaskMl: jd(j['stdFlaskMl']),
      stdPotencyPct: jd(j['stdPotencyPct']),
      stdConvFactor: jd(j['stdConvFactor']),
      stdDilutions: dl(j['stdDilutions']),
      designSpecPct: jd(j['designSpecPct']),
      impurities: (j['impurities'] as List).map((e) => RsImpurity.fromJson(e as Map)).toList(),
      glassware: RsGlassware.fromJson(j['glassware'] as Map),
      studies: RsStudies.fromJson(j['studies'] as Map),
      approach: j['approach'] as String,
      autoSizeForStudy: jb(j['autoSizeForStudy']),
      useSeparateApiStock: jb(j['useSeparateApiStock']),
      existingApiStock: ea == null ? null : RsStock.fromJson(ea as Map),
      existingStocks: es,
    );
  }
}

// ------------------------------------------------------------------------------------------------ result model
class RsComponent {
  final String parentId;
  final double volume;
  final bool isGraduated;
  RsComponent(this.parentId, this.volume, this.isGraduated);
  Map<String, dynamic> toJson() => {'parentId': parentId, 'volume': _n(volume), 'isGraduated': isGraduated};
}

class RsSolution {
  final String id;
  final String name;
  final String role;
  final String level;
  final String basis;
  final int order;
  final double finalVolume;
  final List<RsComponent> components;
  final Map<String, double> targets;
  final bool isLocked;
  final String? lockedBy;
  final double makeTimes;
  final String code;
  RsSolution({
    required this.id,
    required this.name,
    required this.role,
    required this.level,
    required this.basis,
    required this.order,
    required this.finalVolume,
    required this.components,
    required this.targets,
    required this.isLocked,
    required this.lockedBy,
    required this.makeTimes,
    required this.code,
  });
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role,
        'level': level,
        'basis': basis,
        'order': order,
        'finalVolume': _n(finalVolume),
        'components': components.map((c) => c.toJson()).toList(),
        'targets': targets.map((k, v) => MapEntry(k, _n(v))),
        'isLocked': isLocked,
        'lockedBy': lockedBy,
        'makeTimes': _n(makeTimes),
        'code': code,
      };
}

class RsMaterial {
  final String id;
  final String code;
  final String name;
  final String kind;
  final double totalVolumeNeeded;
  final double flaskVolume;
  final double makeTimes;
  final bool isShortfall;
  final List<String> usedInSolutions;
  RsMaterial({
    required this.id,
    required this.code,
    required this.name,
    required this.kind,
    required this.totalVolumeNeeded,
    required this.flaskVolume,
    required this.makeTimes,
    required this.isShortfall,
    required this.usedInSolutions,
  });
  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'kind': kind,
        'totalVolumeNeeded': _n(totalVolumeNeeded),
        'flaskVolume': _n(flaskVolume),
        'makeTimes': _n(makeTimes),
        'isShortfall': isShortfall,
        'usedInSolutions': usedInSolutions,
      };
}

class RsBench {
  final String solutionName;
  final String code;
  final double flaskMl;
  final List<String> steps;
  final String resultingSummary;
  final double expandedUncertaintyPct;
  RsBench({
    required this.solutionName,
    required this.code,
    required this.flaskMl,
    required this.steps,
    required this.resultingSummary,
    required this.expandedUncertaintyPct,
  });
  Map<String, dynamic> toJson() => {
        'solutionName': solutionName,
        'code': code,
        'flaskMl': _n(flaskMl),
        'steps': steps,
        'resultingSummary': resultingSummary,
        'expandedUncertaintyPct': _n(expandedUncertaintyPct),
      };
}

Map<String, dynamic> _nested(Map<String, Map<String, double>> m) =>
    m.map((k, v) => MapEntry(k, v.map((a, x) => MapEntry(a, _n(x)))));

class RsResult {
  final List<RsSolution> solutions;
  final Map<String, RsStock> updatedImpurityStocks;
  final RsStock? updatedApiStock;
  final Map<String, Map<String, double>> resolvedConcentrations;
  final Map<String, Map<String, double>> uncertainties;
  final List<RsMaterial> materialRequirements;
  final List<RsBench> benchInstructions;
  final List<String> notes;
  final List<String> warnings;
  RsResult({
    required this.solutions,
    required this.updatedImpurityStocks,
    required this.updatedApiStock,
    required this.resolvedConcentrations,
    required this.uncertainties,
    required this.materialRequirements,
    required this.benchInstructions,
    required this.notes,
    required this.warnings,
  });
  Map<String, dynamic> toJson() => {
        'solutions': solutions.map((s) => s.toJson()).toList(),
        'updatedImpurityStocks': updatedImpurityStocks.map((k, v) => MapEntry(k, v.toJson())),
        'updatedApiStock': updatedApiStock?.toJson(),
        'resolvedConcentrations': _nested(resolvedConcentrations),
        'uncertainties': _nested(uncertainties),
        'materialRequirements': materialRequirements.map((m) => m.toJson()).toList(),
        'benchInstructions': benchInstructions.map((b) => b.toJson()).toList(),
        'notes': notes,
        'warnings': warnings,
      };
}

// ------------------------------------------------------------------------------------------------ helpers
double _flaskTolTable(double f) {
  if (f == 1 || f == 2 || f == 5 || f == 10) return 0.025;
  if (f == 20 || f == 25) return 0.04;
  if (f == 50) return 0.06;
  if (f == 100) return 0.1;
  if (f == 200 || f == 250) return 0.15;
  if (f == 500) return 0.25;
  if (f == 1000) return 0.4;
  return double.nan; // marker for "undefined"
}

double _flaskTol(double f) {
  final t = _flaskTolTable(f);
  if (!t.isNaN) return t;
  return 0.0012 * math.sqrt(f) * 2; // f ** 0.5 (fdlibm pow(x, .5) == sqrt(x))
}

final Map<double, double> _pipTolMap = {
  0.5: 0.006, 1: 0.008, 2: 0.01, 3: 0.015, 4: 0.015, 5: 0.015, 6: 0.02, 7: 0.02, 8: 0.02, 9: 0.02,
  10: 0.02, 15: 0.03, 20: 0.03, 25: 0.03, 50: 0.05,
};
const List<List<double>> _gradTol = [
  [1, 0.01], [2, 0.02], [5, 0.03], [10, 0.05], [25, 0.1], [50, 0.2],
];

double _pipTol(double v, bool grad) {
  final tab = _pipTolMap[v];
  if (!grad && tab != null) return tab;
  List<double>? t;
  for (final e in _gradTol) {
    if (v <= e[0] + 1e-9) {
      t = e;
      break;
    }
  }
  t ??= _gradTol.last;
  return grad || tab == null ? t[1] : tab;
}

double _round(double n, double dp) {
  final m = jsPow(10, dp);
  return jsRound((n + _jsEpsilon * jsSign(n)) * m) / m;
}

String _pctName(double n) => jsNum(_round(n, 4));

double _tidy(double v) => jsRound(v * 1e6) / 1e6;

/// V8 Math.hypot (scaled, Kahan summation).
double _hypot(List<double> v) {
  double mx = 0;
  bool anyNaN = false;
  for (final x in v) {
    if (x.isInfinite) return double.infinity;
    if (x.isNaN) {
      anyNaN = true;
    } else {
      final a = x.abs();
      if (a > mx) mx = a;
    }
  }
  if (anyNaN) return double.nan;
  if (mx == 0) return 0;
  double sum = 0, comp = 0;
  for (final x in v) {
    final n = x.abs() / mx;
    final summand = n * n - comp;
    final prelim = sum + summand;
    comp = (prelim - sum) - summand;
    sum = prelim;
  }
  return math.sqrt(sum) * mx;
}

double chainConc(double weightMg, double potencyPct, double conv, double flaskMl, List<RsDilution> dil) {
  double c = flaskMl > 0 ? (weightMg * (potencyPct / 100) * conv * 1000) / flaskMl : 0;
  for (final d in dil) {
    c *= d.toVolumeMl > 0 ? d.aliquotMl / d.toVolumeMl : 0;
  }
  return c;
}

double testConc(RsRequest r) => chainConc(r.testEquivMg, 100, 1, r.testFlaskMl, r.testDilutions);
double stdStockConc(RsRequest r) => chainConc(r.stdWeightMg, r.stdPotencyPct, r.stdConvFactor, r.stdFlaskMl, []);
double stdWorkingConc(RsRequest r) =>
    chainConc(r.stdWeightMg, r.stdPotencyPct, r.stdConvFactor, r.stdFlaskMl, r.stdDilutions);

/// Concentration (ug/mL) of an impurity at 100 % of its limit.
double atLimit(RsRequest r, RsImpurity imp) => (imp.specLimit / 100) * testConc(r);

class _Picked {
  final double v;
  final bool grad;
  final double err;
  _Picked(this.v, this.grad, this.err);
}

_Picked? _pickVolume(RsGlassware g, double target, double tolPct) {
  final hi = jsMin([g.gradMaxMl, or(jsMax([...g.pipettes, 0]), g.gradMaxMl)]);
  final lo = g.minPipetteMl;
  _Picked? best;
  void consider(double v, bool grad) {
    if (v < lo - 1e-9 || v > jsMax([hi, g.gradMaxMl]) + 1e-9) return;
    final err = (v - target).abs() / target;
    if (err * 100 > tolPct + 1e-9) return;
    final b = best;
    if (b == null || err < b.err - 1e-12 || ((err - b.err).abs() < 1e-12 && !grad && b.grad)) {
      best = _Picked(v, grad, err);
    }
  }

  for (final p in g.pipettes) {
    if (p <= g.gradMaxMl + 1e-9) consider(p, false);
  }
  if (g.allowGrad) consider(jsRound(target * 10) / 10, true);
  return best;
}

bool _isBulb(RsGlassware g, double v) => g.pipettes.any((p) => (p - v).abs() < 1e-9);

List<double> _sortedAsc(List<double> l) {
  final c = [...l];
  c.sort((a, b) => a.compareTo(b));
  return c;
}

List<double> _flaskCandidates(RsGlassware g, String kind, double demand) {
  final all = _sortedAsc(g.flasks);
  if (kind == 'level') {
    final l = all.where((f) => f <= g.maxFlaskMl).toList();
    l.sort((a, b) => b.compareTo(a));
    return l;
  }
  final upper = jsMax([50, jsMin([g.maxFlaskMl, 50])]);
  final mid = all.where((f) => f >= 25 && f <= upper).toList();
  final ok = [...mid, ...all.where((f) => !mid.contains(f))];
  final enough = ok.where((f) => f >= demand).toList();
  return [...enough, ...ok.where((f) => !(f >= demand) && f < demand)];
}

bool _lexLess(List<double> cost, List<double> best) {
  for (var k = 0; k < cost.length; k++) {
    final x = cost[k];
    var eq = true;
    for (var j = 0; j < k; j++) {
      if (!(cost[j] == best[j])) {
        eq = false;
        break;
      }
    }
    if (eq ? x < best[k] : false) return true;
  }
  return false;
}

List<String> _analytesOf(RsRequest r) => [rsApiAnalyte, ...r.impurities.map((i) => i.id)];

class _Stk {
  final double conc;
  final double w;
  final double f;
  final double times;
  final double potency;
  final double conv;
  final bool manual;
  _Stk(this.conc, this.w, this.f, this.times, this.potency, this.conv, this.manual);
}

// ------------------------------------------------------------------------------------------------ the solver
RsResult solveRs(RsRequest req) {
  final r = req;
  final g = r.glassware;
  final st = r.studies;
  final ct = testConc(r);
  final notes = <String>[];
  final warnings = <String>[];
  final imps = r.impurities;
  final stdStock = stdStockConc(r);
  final stdWork = stdWorkingConc(r);
  final apiAtDesign = (r.designSpecPct / 100) * ct;
  double loqPctOf(RsImpurity i) => (truthy(i.loqPct) && i.loqPct! > 0) ? i.loqPct! : st.loqPct;
  double lodPctOf(RsImpurity i) =>
      (truthy(i.lodPct) && i.lodPct! > 0) ? i.lodPct! : _round(loqPctOf(i) * st.lodRatio, 6);
  final approachMinW = r.approach == 'accurate'
      ? jsMax([g.minWeightMg, 10])
      : r.approach == 'balanced'
          ? jsMax([g.minWeightMg, 5])
          : g.minWeightMg;
  final wMin = jsMin([approachMinW, g.maxWeightMg]);

  // ---- what solutions are needed (structure)
  double reps(double n) => jsMax([1, jsRound(n)]);
  final needS1 = st.loqOn;
  final needS2 = st.linOn;
  final spikeKinds = <({String code, String name, String role, double pct, double reps, String level})>[];
  if (st.mpOn) {
    spikeKinds.add((code: 'MP', name: 'Method Precision — Spiked Test (${_pctName(st.mpPct)}%)', role: 'spike', pct: st.mpPct, reps: reps(st.mpReps), level: '100'));
  }
  if (st.specSpikeOn) {
    spikeKinds.add((code: 'SP', name: 'Specificity — Spiked Test (${_pctName(st.specSpikePct)}%)', role: 'specSpike', pct: st.specSpikePct, reps: 1, level: '100'));
  }
  if (st.ipOn) {
    spikeKinds.add((code: 'IP', name: 'Intermediate Precision — Spiked Test (${_pctName(st.ipPct)}%)', role: 'ipSpike', pct: st.ipPct, reps: reps(st.ipReps), level: '100'));
  }
  if (st.robOn) {
    spikeKinds.add((code: 'ROB', name: 'Robustness — Spiked Test (${_pctName(st.robPct)}%)', role: 'robSpike', pct: st.robPct, reps: reps(st.robN), level: '100'));
  }
  if (st.stabOn) {
    spikeKinds.add((code: 'STAB', name: 'Solution Stability — Spiked Test (${_pctName(st.stabPct)}%)', role: 'stabSpike', pct: st.stabPct, reps: 1, level: '100'));
  }
  final recLevels = st.recOn ? st.recLevels.where((x) => x > 0).toList() : <double>[];
  const needS3 = true;

  final solutions = <RsSolution>[];
  final conc = <String, Map<String, double>>{};
  var order = 0;
  RsSolution mk(String id, String code, String name, String role, String level, double finalVolume, List<RsComponent> components, Map<String, double> targets, double makeTimes) {
    final s = RsSolution(
      id: id,
      name: name,
      role: role,
      level: level,
      basis: 'final',
      order: ++order,
      finalVolume: finalVolume,
      components: components,
      targets: targets,
      isLocked: false,
      lockedBy: null,
      makeTimes: makeTimes,
      code: code,
    );
    solutions.add(s);
    return s;
  }

  // ---- impurity stocks: nominal first (100x at limit), demand is measured after the volumes are designed
  double nominalConc(RsImpurity i) => 100 * atLimit(r, i);
  final stocks = <String, _Stk>{};
  final needed = <String, double>{};

  void designPass(int pass) {
    solutions.clear();
    order = 0;
    conc.clear();
    double stockConcOf(String id) => pass == 1 ? nominalConc(imps.firstWhere((i) => i.id == id)) : stocks[id]!.conc;
    conc[rsRawApi] = {rsApiAnalyte: stdStock};
    conc[rsRawStd] = {rsApiAnalyte: stdWork};
    for (final i in imps) {
      conc[rsRawId(i.id)] = {i.id: stockConcOf(i.id)};
    }
    Map<String, double> compConc(List<RsComponent> comps, double F) {
      final out = <String, double>{};
      for (final a in _analytesOf(r)) {
        out[a] = 0;
      }
      for (final c in comps) {
        final pc = conc[c.parentId];
        if (pc == null) continue;
        for (final e in pc.entries) {
          out[e.key] = (out[e.key] ?? 0) + (e.value * c.volume) / F;
        }
      }
      return out;
    }

    RsComponent comp(String parentId, double v) => RsComponent(parentId, _tidy(v), !_isBulb(g, _tidy(v)));
    void place(String id, String code, String name, String role, String level, double F, List<RsComponent> comps, Map<String, double> targets, [double makeTimes = 1]) {
      mk(id, code, name, role, level, F, comps, targets, makeTimes);
      conc[id] = compConc(comps, F);
    }

    // all impurity stock components sharing one flask: volume = target conc x F / stock conc
    List<RsComponent>? impComps(double F, double Function(RsImpurity) targetOf, double tolPct) {
      final out = <RsComponent>[];
      for (final i in imps) {
        final raw = (targetOf(i) * F) / stockConcOf(i.id);
        final p = _pickVolume(g, raw, tolPct);
        if (p == null) return null;
        out.add(RsComponent(rsRawId(i.id), _tidy(p.v), p.grad || !_isBulb(g, p.v)));
      }
      return out;
    }

    List<RsComponent> lastResort(double F, double Function(RsImpurity) targetOf) => imps.map((i) {
          final raw = (targetOf(i) * F) / stockConcOf(i.id);
          return comp(rsRawId(i.id), jsMax([raw, g.minPipetteMl]));
        }).toList();

    final spikeDemand = spikeKinds.fold<double>(0, (a, s) => a + (s.pct / 1000) * r.testFlaskMl * s.reps);
    final recDemand = recLevels.fold<double>(0, (a, l) => a + (l / 1000) * r.testFlaskMl * reps(st.recReps));
    final loqDemand = 2.5 + (st.recOn ? 2.5 * reps(st.recReps) : 0);

    if (needS1) {
      const mult = 40.0;
      double target(RsImpurity i) => mult * ((loqPctOf(i) / 100) * ct);
      ({double F, List<RsComponent> comps, List<double> cost})? bestS1;
      for (final F in _flaskCandidates(g, 'inter', loqDemand)) {
        final comps = impComps(F, target, g.tolLoqPct);
        if (comps == null) continue;
        final raws = imps.map((i) => (target(i) * F) / stockConcOf(i.id)).toList();
        final maxErr = jsMax([for (var k = 0; k < comps.length; k++) (comps[k].volume - raws[k]).abs() / raws[k]]);
        final cost = <double>[maxErr <= 0.0101 ? 0.0 : 1 + jsRound(maxErr * 1000), 0, F];
        if (bestS1 == null || _lexLess(cost, bestS1.cost)) bestS1 = (F: F, comps: comps, cost: cost);
      }
      if (bestS1 != null) {
        place('sol_loq_stock', 'S1', 'LOQ Stock (impurities)', 'loqStock', 'Stock', bestS1.F, bestS1.comps, {});
      } else {
        final fc = _flaskCandidates(g, 'inter', loqDemand);
        final F = fc.isEmpty ? 50.0 : fc[0];
        place('sol_loq_stock', 'S1', 'LOQ Stock (impurities)', 'loqStock', 'Stock', F, lastResort(F, target), {});
      }
    }
    if (st.loqOn) {
      // API intermediate: STD stock -> INT (F) such that LOQ takes a pipettable volume
      final apiLoq = (st.loqPct / 100) * ct;
      var placedInt = false;
      ({double Fint, double a, double Floq, double vInt, double vS1, List<double> cost})? bestI;
      final s1 = solutions.where((x) => x.id == 'sol_loq_stock').toList();
      final s1F = s1.isEmpty ? 50.0 : s1.first.finalVolume;
      final intFlasks = _flaskCandidates(g, 'inter', 5);
      final midFlasks = intFlasks.where((f) => f >= 25 && f <= 50).toList();
      for (final Fint in (midFlasks.isNotEmpty ? midFlasks : intFlasks)) {
        for (final a in const [1.0, 2.0, 3.0, 4.0, 5.0, 10.0]) {
          if (!_isBulb(g, a)) continue;
          final cInt = (stdStock * a) / Fint;
          for (final Floq in _flaskCandidates(g, 'level', 0)) {
            final vInt = _pickVolume(g, (apiLoq * Floq) / cInt, g.tolLoqPct);
            final vS1 = needS1 ? _pickVolume(g, (Floq * 1) / 40, g.tolLoqPct) : null;
            if (vInt == null || (needS1 && vS1 == null)) continue;
            final cost = <double>[
              jsRound(jsMax([vInt.err, vS1 != null ? vS1.err : 0]) * 1000),
              ((vInt.grad ? 1 : 0) + (vS1 != null && vS1.grad ? 1 : 0)).toDouble(),
              -Floq,
              Fint,
            ];
            if (bestI == null || _lexLess(cost, bestI.cost)) {
              bestI = (Fint: Fint, a: a, Floq: Floq, vInt: vInt.v, vS1: vS1 != null ? vS1.v : 0, cost: cost);
            }
          }
        }
      }
      if (bestI != null) {
        place('sol_api_loq_inter', 'INT-API', 'API Intermediate Dilution (for LOQ)', 'apiInter', 'Inter', bestI.Fint, [RsComponent(rsRawApi, bestI.a, false)], {});
        final comps = [comp('sol_loq_stock', or(bestI.vS1, s1F / 20)), comp('sol_api_loq_inter', bestI.vInt)];
        final tg = <String, double>{};
        for (final i in imps) {
          tg[i.id] = loqPctOf(i);
        }
        tg[rsApiAnalyte] = st.loqPct;
        place('sol_loq_sol', 'LOQ', 'LOQ Solution', 'loqSol', 'LOQ', bestI.Floq, comps, tg);
        placedInt = true;
      }
      if (!placedInt) {
        place('sol_api_loq_inter', 'INT-API', 'API Intermediate Dilution (for LOQ)', 'apiInter', 'Inter', 50, [RsComponent(rsRawApi, 1, false)], {});
        final tg = <String, double>{};
        for (final i in imps) {
          tg[i.id] = loqPctOf(i);
        }
        tg[rsApiAnalyte] = st.loqPct;
        place('sol_loq_sol', 'LOQ', 'LOQ Solution', 'loqSol', 'LOQ', 100, [
          comp('sol_loq_stock', 2.5),
          comp('sol_api_loq_inter', jsMax([g.minPipetteMl, (apiLoq * 100) / conc['sol_api_loq_inter']![rsApiAnalyte]!])),
        ], tg);
      }
      // LOD: dilute LOQ solution by lodRatio
      final tg = <String, double>{};
      for (final i in imps) {
        tg[i.id] = lodPctOf(i);
      }
      tg[rsApiAnalyte] = (truthy(st.unknownLodPct) && st.unknownLodPct! > 0) ? st.unknownLodPct! : _round(st.loqPct * st.lodRatio, 6);
      var lodDone = false;
      final lodFlasks = _flaskCandidates(g, 'inter', 0).where((f) => f >= 10).toList();
      for (final F in lodFlasks) {
        final p = _pickVolume(g, st.lodRatio * F, g.tolLoqPct);
        if (p != null) {
          place('sol_lod_sol', 'LOD', 'LOD Solution', 'lodSol', 'LOD', F, [comp('sol_loq_sol', p.v)], tg);
          lodDone = true;
          break;
        }
      }
      if (!lodDone) {
        // LOD stock (S1-LOD): every analyte at 200x its LOD from the stocks already weighed, then one 1 -> 200 dilution
        final fl = _flaskCandidates(g, 'inter', 0).where((f) => f >= 25 && f <= 50).toList();
        final Fl = fl.isEmpty ? 25.0 : fl[0];
        const mult = 200.0;
        final comps = <RsComponent>[];
        final apiLod = tg[rsApiAnalyte]! / 100 * ct;
        comps.add(comp(rsRawApi, jsMax([g.minPipetteMl, (mult * apiLod * Fl) / stdStock])));
        for (final i in imps) {
          comps.add(comp(rsRawId(i.id), jsMax([g.minPipetteMl, (mult * ((lodPctOf(i) / 100) * ct) * Fl) / stockConcOf(i.id)])));
        }
        place('sol_lod_stock', 'S1-LOD', 'LOD Stock (impurities)', 'lodStock', 'Stock', Fl, comps, {});
        final fdl = _sortedAsc(g.flasks).where((f) => f >= mult).toList();
        final Fd = fdl.isNotEmpty ? fdl[0] : jsMax([...g.flasks, 200]);
        place('sol_lod_sol', 'LOD', 'LOD Solution', 'lodSol', 'LOD', Fd, [RsComponent('sol_lod_stock', _tidy(Fd / mult), !_isBulb(g, _tidy(Fd / mult)))], tg);
      }
    }

    // linearity
    if (needS2) {
      const apiMult = 10.0;
      double target(RsImpurity i) => apiMult * atLimit(r, i);
      double F2 = 0;
      List<RsComponent>? comps;
      final demandLin = st.linLevels.fold<double>(0, (a, l) {
        for (final F in _flaskCandidates(g, 'level', 0)) {
          final p = _pickVolume(g, (l / 1000) * F, g.tolLevelPct);
          if (p != null) return a + p.v;
        }
        return a + (l / 1000) * 50;
      });
      for (final F in _flaskCandidates(g, 'inter', demandLin)) {
        final ic = impComps(F, target, 1);
        if (ic == null) continue;
        final vApi = _pickVolume(g, (apiMult * apiAtDesign * F) / stdStock, 1);
        if (vApi == null) continue;
        F2 = F;
        comps = [...ic, comp(rsRawApi, vApi.v)];
        break;
      }
      if (comps == null) {
        final fc = _flaskCandidates(g, 'inter', demandLin);
        F2 = fc.isEmpty ? 50.0 : fc[0];
        comps = [...lastResort(F2, target), comp(rsRawApi, jsMax([g.minPipetteMl, (apiMult * apiAtDesign * F2) / stdStock]))];
      }
      place('sol_lin_stock', 'S2', 'Linearity Stock', 'linStock', 'Stock', F2, comps, {});
      final apiStockOf = conc['sol_lin_stock']![rsApiAnalyte]!;
      for (var k = 0; k < st.linLevels.length; k++) {
        final lv = st.linLevels[k];
        final tg = <String, double>{};
        for (final i in imps) {
          tg[i.id] = (lv / 100) * i.specLimit;
        }
        tg[rsApiAnalyte] = (lv / 100) * r.designSpecPct;
        var done = false;
        for (final F in _flaskCandidates(g, 'level', 0)) {
          final raw = ((lv / 100) * apiAtDesign * F) / apiStockOf;
          final p = _pickVolume(g, raw, g.tolLevelPct);
          if (p != null) {
            place('sol_lin_${k + 1}', 'L${k + 1}', 'Linearity ${_pctName(lv)}%', 'linLevel', _pctName(lv), F, [comp('sol_lin_stock', p.v)], tg);
            done = true;
            break;
          }
        }
        if (!done) {
          final fc = _flaskCandidates(g, 'level', 0);
          final F = fc.isEmpty ? 50.0 : fc.last;
          place('sol_lin_${k + 1}', 'L${k + 1}', 'Linearity ${_pctName(lv)}%', 'linLevel', _pctName(lv), F, [comp('sol_lin_stock', jsMax([g.minPipetteMl, ((lv / 100) * apiAtDesign * F) / apiStockOf]))], tg);
        }
      }
    }

    // impurity mix stock
    double F3 = 0;
    if (needS3) {
      final demand = recDemand + spikeDemand;
      final f3l = _sortedAsc(g.flasks).where((f) => f >= demand).toList();
      F3 = f3l.isNotEmpty ? f3l[0] : jsMax([...g.flasks, 100]);
      double target(RsImpurity i) => 10 * atLimit(r, i);
      final comps = imps.map((i) => comp(rsRawId(i.id), (target(i) * F3) / stockConcOf(i.id))).toList();
      place('sol_mix_stock', 'S3', 'Impurity Mix Stock', 'mixStock', 'Stock', F3, comps, {});
      void levelSolution(String id, String code, String name, String role, String level, double pct, String parent, double nRep, double tolPct, [bool lq = false]) {
        final tg = <String, double>{};
        for (final i in imps) {
          tg[i.id] = lq ? loqPctOf(i) : (pct / 100) * i.specLimit;
        }
        final double frac;
        if (lq) {
          if (needS1) {
            frac = 1 / 40;
          } else {
            var acc = 0.0;
            for (final i in imps) {
              acc = acc + (((loqPctOf(i) / 100) * ct) / (conc['sol_mix_stock']![i.id] ?? double.nan));
            }
            frac = acc / jsMax([1, imps.length]);
          }
        } else {
          frac = pct / 100 / 10;
        }
        final F = r.testFlaskMl;
        final raw = frac * F;
        final p = _pickVolume(g, raw, tolPct);
        final v = p != null ? p.v : jsRound(raw * 10) / 10;
        place(id, code, name, role, level, F, [RsComponent(parent, _tidy(v), !_isBulb(g, _tidy(v)))], tg, 1);
      }

      if (st.recOn) {
        levelSolution('sol_rec_0', 'R0', 'Recovery LOQ (spiked sample)', 'recLevel', 'LOQ', 0, needS1 ? 'sol_loq_stock' : 'sol_mix_stock', reps(st.recReps), g.tolLoqPct, true);
        for (var k = 0; k < recLevels.length; k++) {
          final lv = recLevels[k];
          levelSolution('sol_rec_${k + 1}', 'R${k + 1}', 'Recovery ${_pctName(lv)}% (spiked sample)', 'recLevel', _pctName(lv), lv, 'sol_mix_stock', reps(st.recReps), g.tolLevelPct);
        }
      }
      for (final s in spikeKinds) {
        levelSolution('sol_${s.code.toLowerCase()}', s.code, s.name, s.role, s.level, s.pct, 'sol_mix_stock', s.reps, g.tolLevelPct);
      }
    }
    // individual impurity solutions
    if (st.indivOn) {
      for (var k = 0; k < imps.length; k++) {
        final i = imps[k];
        final tg = <String, double>{i.id: (st.indivPct / 100) * i.specLimit};
        final stockC = stockConcOf(i.id);
        var done = false;
        for (final F in _flaskCandidates(g, 'level', 0)) {
          final p = _pickVolume(g, (((st.indivPct / 100) * atLimit(r, i)) * F) / stockC, g.tolLevelPct);
          if (p != null) {
            place('sol_indiv_${k + 1}', 'ID-${k + 1}', '${i.name} Individual Solution (${_pctName(st.indivPct)}% of limit)', 'indivSol', _pctName(st.indivPct), F, [comp(rsRawId(i.id), p.v)], tg);
            done = true;
            break;
          }
        }
        if (!done) {
          final fc = _flaskCandidates(g, 'level', 0);
          final F = fc.isEmpty ? 50.0 : fc.last;
          place('sol_indiv_${k + 1}', 'ID-${k + 1}', '${i.name} Individual Solution (${_pctName(st.indivPct)}% of limit)', 'indivSol', _pctName(st.indivPct), F, [comp(rsRawId(i.id), jsMax([g.minPipetteMl, (((st.indivPct / 100) * atLimit(r, i)) * F) / stockC]))], tg);
        }
      }
    }
  }

  // ---- pass 1: nominal stocks -> demand -> real stocks
  designPass(1);
  double runsOf(RsSolution s) {
    if (s.role == 'recLevel') return reps(st.recReps);
    if (s.role == 'spike') return reps(st.mpReps);
    if (s.role == 'ipSpike') return reps(st.ipReps);
    if (s.role == 'robSpike') return reps(st.robN);
    return 1;
  }

  double demandOf(String parentId) {
    double d = 0;
    for (final s in solutions) {
      for (final c in s.components) {
        if (c.parentId == parentId) d += c.volume * runsOf(s) * s.makeTimes;
      }
    }
    return d;
  }

  final sortedFlasks = _sortedAsc(g.flasks);
  for (final i in imps) {
    final manual = r.existingStocks[i.id];
    final need = demandOf(rsRawId(i.id));
    needed[i.id] = need;
    final pot = i.purityPct;
    final cf = or(i.convFactor, 1);
    final nominal = nominalConc(i);
    double weightFor(double F) => (nominal * F) / (1000 * (pot / 100) * cf);
    if (manual != null && manual.isAutoDesigned == false) {
      final mp = manual.potencyPct ?? pot;
      final mc = manual.convFactor ?? cf;
      stocks[i.id] = _Stk(chainConc(manual.weightMg, mp, mc, manual.volumeMl, []), manual.weightMg, manual.volumeMl, or(manual.makeTimes, 1), mp, mc, true);
      continue;
    }
    double F = 0;
    double times = 1;
    final fits = sortedFlasks.where((f) => weightFor(f) >= wMin - 1e-9 && weightFor(f) <= g.maxWeightMg + 1e-9).toList();
    final enoughL = fits.where((f) => f >= need).toList();
    final double? enough = enoughL.isEmpty ? null : enoughL.first;
    if (truthy(enough)) {
      F = enough!;
    } else if (fits.isNotEmpty) {
      F = fits.last;
      times = (need / F).ceilToDouble();
    } else {
      // no flask puts the weight in range: closest to the range
      var best = sortedFlasks.isEmpty ? 100.0 : sortedFlasks[0];
      for (final f in sortedFlasks) {
        best = math.log(weightFor(f) / wMin).abs() < math.log(weightFor(best) / wMin).abs() ? f : best;
      }
      F = best;
    }
    final flaskOverride = (manual != null && manual.volumeMl > 0) ? manual.volumeMl : 0.0;
    if (truthy(flaskOverride)) F = flaskOverride;
    double w = weightFor(F);
    w = g.tuneWeights ? jsRound(w * 10) / 10 : or(jsRound(w * 2) / 2, jsRound(w * 10) / 10);
    if (w <= 0) w = jsRound(weightFor(F) * 100) / 100;
    stocks[i.id] = _Stk(chainConc(w, pot, cf, F, []), w, F, times, pot, cf, false);
  }
  designPass(2);
  // ---- separate API stock (API-1) is reported when requested
  RsStock? apiStock;
  if (r.useSeparateApiStock) {
    final ex = r.existingApiStock;
    apiStock = ex != null
        ? RsStock(weightMg: ex.weightMg, volumeMl: ex.volumeMl, potencyPct: ex.potencyPct, convFactor: ex.convFactor, isAutoDesigned: ex.isAutoDesigned, makeTimes: ex.makeTimes, raw: ex.toJson())
        : RsStock(
            weightMg: jsMax([1, _round(apiAtDesign * 10 * 10 / 1000, 1)]),
            volumeMl: 10,
            potencyPct: r.stdPotencyPct,
            convFactor: r.stdConvFactor,
            isAutoDesigned: true,
            makeTimes: 1,
          );
  }

  // ---- uncertainties (relative standard uncertainties, k=1, combined in quadrature down the chain)
  final sqrt3 = math.sqrt(3);
  final uRel = <String, Map<String, double>>{};
  final wu = g.balanceUMg;
  double stockU(double w, double F) {
    final a = wu / w;
    final b = _flaskTol(F) / sqrt3 / F;
    return math.sqrt(a * a + b * b);
  }

  uRel[rsRawApi] = {rsApiAnalyte: stockU(r.stdWeightMg, r.stdFlaskMl)};
  double uStd = uRel[rsRawApi]![rsApiAnalyte]!;
  for (final d in r.stdDilutions) {
    uStd = _hypot([uStd, _pipTol(d.aliquotMl, !_isBulb(g, d.aliquotMl)) / sqrt3 / d.aliquotMl, _flaskTol(d.toVolumeMl) / sqrt3 / d.toVolumeMl]);
  }
  uRel[rsRawStd] = {rsApiAnalyte: uStd};
  for (final i in imps) {
    uRel[rsRawId(i.id)] = {i.id: stockU(stocks[i.id]!.w, stocks[i.id]!.f)};
  }
  for (final s in solutions) {
    final out = <String, double>{};
    for (final a in _analytesOf(r)) {
      double acc = 0;
      var any = false;
      for (final c in s.components) {
        final pu = uRel[c.parentId]?[a];
        if (pu == null || !((conc[c.parentId]?[a] ?? double.nan) > 0)) continue;
        any = true;
        final pip = _pipTol(c.volume, c.isGraduated) / sqrt3 / c.volume;
        acc += pu * pu + pip * pip;
      }
      if (any) {
        final fq = _flaskTol(s.finalVolume) / sqrt3 / s.finalVolume;
        out[a] = math.sqrt(acc + fq * fq);
      }
    }
    uRel[s.id] = out;
  }

  // ---- material requirements
  String nameOf(String id) {
    if (id == rsRawApi) return 'Standard Stock Solution';
    if (id.startsWith('RAW_STOCK_')) return 'Impurity Stock (${id.substring('RAW_STOCK_'.length)})';
    for (final s in solutions) {
      if (s.id == id) return s.name;
    }
    return id;
  }

  String fmt1(double v) => jsToFixed(v, 1);
  final materials = <RsMaterial>[];
  void addMaterial(String id, String code, String kind, double flask, double makeTimes) {
    double total = 0;
    final used = <String>[];
    for (final s in solutions) {
      for (final c in s.components) {
        if (c.parentId != id) continue;
        final n = runsOf(s);
        total += c.volume * n * s.makeTimes;
        used.add('${s.name} (${fmt1(c.volume)} mL × ${jsNum(n)})');
      }
    }
    if (used.isEmpty) return;
    materials.add(RsMaterial(
      id: id,
      code: code,
      name: nameOf(id),
      kind: kind == 'intermediate' ? 'intermediate_stock' : kind,
      totalVolumeNeeded: _round(total, 6),
      flaskVolume: flask,
      makeTimes: makeTimes,
      isShortfall: total > flask * makeTimes + 1e-9,
      usedInSolutions: used,
    ));
  }

  addMaterial(rsRawApi, 'STD', 'raw_stock', r.stdFlaskMl, 1);
  for (final i in imps) {
    addMaterial(rsRawId(i.id), 'IMP', 'raw_stock', stocks[i.id]!.f, stocks[i.id]!.times);
  }
  for (final s in solutions) {
    if (const ['loqStock', 'lodStock', 'apiInter', 'linStock', 'mixStock'].contains(s.role)) {
      addMaterial(s.id, s.role == 'mixStock' ? 'S3' : s.code, 'intermediate', s.finalVolume, s.makeTimes);
    }
  }

  // ---- bench instructions
  String impName(String id) {
    for (final i in imps) {
      if (i.id == id) return i.name;
    }
    return id;
  }

  final apiLabel = r.apiName.isNotEmpty ? r.apiName : 'API';
  String parentLabel(String id) {
    if (id == rsRawApi) return 'Standard Stock Solution';
    if (id.startsWith('RAW_STOCK_')) return '${impName(id.substring('RAW_STOCK_'.length))} Stock Solution';
    for (final s in solutions) {
      if (s.id == id) return s.name;
    }
    return id;
  }

  double maxU(Iterable<double> us) => jsMax(us);
  final bench = solutions.map((s) {
    final steps = <String>[];
    for (var k = 0; k < s.components.length; k++) {
      final c = s.components[k];
      steps.add('Pipette ${fmt1(c.volume)} mL of ${parentLabel(c.parentId)} into ${k == 0 ? 'a ${jsNum(s.finalVolume)} mL flask' : 'the same flask'}.');
    }
    steps.add('Dilute to volume with diluent and mix well.');
    final cc = conc[s.id] ?? <String, double>{};
    final parts = <String>[];
    if ((cc[rsApiAnalyte] ?? double.nan) > 0) parts.add('API: ${jsToFixed(cc[rsApiAnalyte]!, 3)} µg/mL');
    for (final i in imps) {
      if ((cc[i.id] ?? double.nan) > 0) parts.add('${i.name}: ${jsToFixed(cc[i.id]!, 3)} µg/mL');
    }
    final us = (uRel[s.id] ?? <String, double>{}).values.toList();
    return RsBench(
      solutionName: s.name,
      code: s.code,
      flaskMl: s.finalVolume,
      steps: steps,
      resultingSummary: parts.join(' | '),
      expandedUncertaintyPct: us.isNotEmpty ? 2 * maxU(us) * 100 : 0,
    );
  }).toList();

  // ---- notes / warnings
  if (needS1) notes.add('LOQ chain: LOQ Stock holds impurities at 40× LOQ; LOQ and LOD solutions designed on target.');
  if (needS2) notes.add('Linearity: single Linearity Stock holding all analytes at 10× spec level. All ${st.linLevels.length} levels hit target simultaneously.');
  if (needS3) {
    RsSolution? s3;
    for (final s in solutions) {
      if (s.id == 'sol_mix_stock') {
        s3 = s;
        break;
      }
    }
    notes.add('Recovery & Spikes: Spikes designed directly in the ${jsNum(r.testFlaskMl)} mL primary flask from Impurity Mix Stock (10× spec).');
    if (s3 != null) {
      notes.add('Impurity Mix Stock scaled to ${jsNum(s3.finalVolume)} mL to supply ${fmt1(demandOf('sol_mix_stock'))} mL across all replicates${r.autoSizeForStudy ? ' with zero shortfall' : ''}.');
    }
  }
  for (final i in imps) {
    final s = stocks[i.id]!;
    if (s.w >= 10 || s.times > 1) {
      notes.add('${i.name} Stock sized to ${jsToFixed(s.w, 1)} mg / ${jsNum(s.f)} mL${s.times > 1 ? ' × ${jsNum(s.times)} preparations' : ''} to supply ${fmt1(needed[i.id] ?? 0)} mL (max ${jsNum(g.maxWeightMg)} mg per weighing).');
    }
    if (truthy(g.balanceMinMg) && s.w < g.balanceMinMg!) {
      warnings.add('${i.name} stock weight ${jsNum(s.w)} mg is below the balance minimum weight ${jsNum(g.balanceMinMg!)} mg (USP <41>).');
    }
  }
  notes.add('Designed ${solutions.length} validation solutions (${r.approach[0].toUpperCase() + r.approach.substring(1)} approach).');
  notes.add('Glassware used: Volumetric bulb pipettes${g.allowGrad ? ' + 0.1 mL graduated grid' : ''}.');
  // off-target check
  double tolFor(RsSolution s) => (s.role == 'loqSol' || s.role == 'lodSol') ? g.tolLoqPct : g.tolLevelPct;
  for (final s in solutions) {
    final bad = <String>[];
    for (final e in s.targets.entries) {
      final a = e.key;
      final t = e.value;
      final want = (t / 100) * ct;
      final got = conc[s.id]?[a] ?? 0;
      if (want > 0) {
        final dev = ((got - want) / want) * 100;
        if (dev.abs() > tolFor(s) + 1e-6) {
          bad.add('${a == rsApiAnalyte ? apiLabel : impName(a)} ${dev >= 0 ? '+' : ''}${jsToFixed(dev, 1)}%');
        }
      }
    }
    if (bad.isNotEmpty) warnings.add('${s.code} ${s.name}: off target (${bad.join(', ')}; allowed ±${jsNum(tolFor(s))}%).');
  }
  for (final m in materials) {
    if (m.isShortfall) {
      warnings.add('${m.name}: shortfall - needs ${jsToFixed(m.totalVolumeNeeded, 1)} mL, prepared ${jsNum(m.flaskVolume * m.makeTimes)} mL.');
    }
  }
  for (final s in solutions) {
    final us = (uRel[s.id] ?? <String, double>{}).values.toList();
    if (us.isNotEmpty && 2 * maxU(us) * 100 > g.maxUPct + 1e-9) {
      warnings.add('${s.code} ${s.name}: U (k=2) ${jsToFixed(2 * maxU(us) * 100, 2)} % exceeds ${jsNum(g.maxUPct)} %.');
    }
  }

  final updatedImpurityStocks = <String, RsStock>{};
  for (final i in imps) {
    final s = stocks[i.id]!;
    updatedImpurityStocks[i.id] = RsStock(weightMg: s.w, volumeMl: s.f, potencyPct: s.potency, convFactor: s.conv, isAutoDesigned: !s.manual, makeTimes: s.times);
  }
  return RsResult(
    solutions: solutions,
    updatedImpurityStocks: updatedImpurityStocks,
    updatedApiStock: apiStock,
    resolvedConcentrations: conc,
    uncertainties: uRel,
    materialRequirements: materials,
    benchInstructions: bench,
    notes: notes,
    warnings: warnings,
  );
}

/// U (k=2) in % of the worst analyte of a solution.
double solutionU(RsResult res, String id) {
  final us = (res.uncertainties[id] ?? <String, double>{}).values.toList();
  return us.isNotEmpty ? 2 * jsMax(us) * 100 : 0;
}

/// Default request = the sheet's "Load example" (Paracetamol tablets), also the page's startup state.
RsRequest defaultRsRequest() {
  RsImpurity imp(int n, String name, double spec, double loq) =>
      RsImpurity(id: 'imp_$n', name: name, rrt: null, rrf: null, specLimit: spec, loqPct: loq, lodPct: null, purityPct: 100, convFactor: 1);
  return RsRequest(
    apiName: 'Paracetamol',
    productName: 'Paracetamol Tablets 500 mg',
    testEquivMg: 100,
    testFlaskMl: 100,
    testDilutions: [],
    stdWeightMg: 25,
    stdFlaskMl: 50,
    stdPotencyPct: 100,
    stdConvFactor: 1,
    stdDilutions: [RsDilution(2, 100), RsDilution(5, 50)],
    designSpecPct: 0.1,
    impurities: [
      imp(1, '4-Aminophenol (Imp K)', 0.1, 0.03),
      imp(2, '4-Nitrophenol (Imp F)', 0.05, 0.015),
      imp(3, '4-Hydroxyacetophenone (Imp E)', 0.15, 0.03),
      imp(4, 'Propanamide analogue (Imp B)', 0.2, 0.03),
      imp(5, '4-Acetamidophenyl acetate (Imp H)', 0.3, 0.05),
    ],
    glassware: RsGlassware(
      pipettes: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
      minPipetteMl: 1,
      flasks: [10, 20, 25, 50, 100, 200, 250, 500],
      maxFlaskMl: 100,
      allowGrad: true,
      gradMaxMl: 10,
      tuneWeights: true,
      tolLoqPct: 10,
      tolLevelPct: 2,
      minWeightMg: 2.5,
      maxWeightMg: 25,
      balanceMinMg: null,
      balanceUMg: 0.02,
      maxUPct: 2,
    ),
    studies: RsStudies(
      sysPrecOn: true,
      sysPrecInj: 6,
      loqOn: true,
      linOn: true,
      linLevels: [50, 80, 100, 120, 150],
      recLevels: [50, 100, 150],
      recOn: true,
      recReps: 3,
      mpOn: true,
      mpReps: 6,
      mpPct: 100,
      loqPct: 0.05,
      lodRatio: 0.33,
      unknownLodPct: null,
      indivOn: false,
      indivPct: 100,
      specSpikeOn: false,
      specSpikePct: 100,
      ipOn: false,
      ipPct: 100,
      ipReps: 6,
      robOn: false,
      robPct: 100,
      robN: 6,
      stabOn: false,
      stabPct: 100,
      stabAsIs: false,
    ),
    approach: 'balanced',
    autoSizeForStudy: true,
    useSeparateApiStock: false,
    existingApiStock: null,
    existingStocks: {},
  );
}
