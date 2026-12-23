// Purpose : Related-substances (organic impurities) validation design solver - LabQuants /v1/rs/design
//           reconstructed from captured server responses: solution list, glassware volumes, impurity stocks,
//           concentrations, uncertainties, material requirements, bench instructions, notes/warnings.
// Status  : partial. The server optimiser is not available, so its rules are inferred. Whole responses match for
//           299 of 1001 captured cases (mostly the default glassware set); see
//           test/engines/design/rs_design_solver_test.dart. Not reproduced: intermediate dilutions (INT-n),
//           multiple LOD solutions, spiking the linearity stock from the standard solution, off-default glassware.
//
// Pure Dart, no Flutter imports, no packages.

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
  0.5: 0.006, 1: 0.008, 2: 0.01, 3: 0.01, 4: 0.015, 5: 0.015, 6: 0.02, 7: 0.02, 8: 0.02, 9: 0.02,
  10: 0.02, 15: 0.03, 20: 0.03, 25: 0.03, 50: 0.05,
};
// graduated pipette tolerance by nominal range; above 25 mL it is 0.4 % of the volume
const List<List<double>> _gradTol = [
  [1, 0.006], [2, 0.01], [5, 0.03], [10, 0.05], [25, 0.1],
];

double _pipTol(double v, bool grad) {
  final tab = _pipTolMap[v];
  if (!grad && tab != null) return tab;
  for (final e in _gradTol) {
    if (v <= e[0] + 1e-9) return e[1];
  }
  return 0.004 * v;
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
    // levels work in flasks up to 100 mL; larger ones only when nothing else exists
    final l = all.where((f) => f <= g.maxFlaskMl).toList();
    final small = l.where((f) => f <= 100).toList().reversed;
    return [...small, ...l.where((f) => f > 100)];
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

/// The server keeps 10 % dead volume on every stock and mix stock.
const double _margin = 1.1;

double _times(double need, double flask) => jsMax([1, (need * _margin / flask - 1e-9).ceilToDouble()]);

/// Aliquot + flask for a dilution level: a bulb pipette hitting the target in the largest flask wins,
/// otherwise the largest flask where a graduated volume is within tolerance.
({double F, _Picked p})? _pickLevel(RsGlassware g, double Function(double F) rawOf, double tolPct) {
  final flasks = _flaskCandidates(g, 'level', 0);
  // working flasks (>= 50 mL) first: bulb, then graduated; only then the small ones
  for (final group in [flasks.where((f) => f >= 50), flasks.where((f) => f < 50)]) {
    ({double F, _Picked p})? fallback;
    for (final F in group) {
      final p = _pickVolume(g, rawOf(F), tolPct);
      if (p == null) continue;
      if (!p.grad && p.err < 1e-9) return (F: F, p: p);
      fallback ??= (F: F, p: p);
    }
    if (fallback != null) return fallback;
  }
  return null;
}

/// Impurity stock: conc = 100 x the level at limit; smallest flask that gives a weighable (0.1 mg) mass
/// and covers the demand. Weight is never below the approach minimum.
({double w, double F, double times}) _sizeStock(
    RsGlassware g, double atLim, double pot, double cf, double need, double wMin, bool tune, double fixedF) {
  final conc = 100 * atLim; // ug/mL of pure impurity
  final all = _sortedAsc(g.flasks);
  var flasks = all.where((f) => f <= g.maxFlaskMl).toList();
  if (flasks.isEmpty) flasks = all.isEmpty ? [100] : [all.first];
  double pure(double F) => conc * F / 1000;
  double weigh(double F) {
    final raw = jsMax([pure(F) / ((pot / 100) * cf), wMin]);
    final w = tune ? jsRound(raw * 10) / 10 : or(jsRound(raw * 2) / 2, jsRound(raw * 10) / 10);
    return w > 0 ? w : jsRound(raw * 100) / 100;
  }

  double F;
  if (fixedF > 0) {
    F = fixedF;
  } else {
    double mass(double F) => pure(F) / ((pot / 100) * cf); // what actually goes on the balance
    final inRange = flasks.where((f) => mass(f) >= wMin - 1e-9 && mass(f) <= g.maxWeightMg + 1e-9).toList();
    if (inRange.isNotEmpty) {
      var enough = inRange.where((f) => f >= need * _margin - 1e-9).toList();
      if (enough.isEmpty) {
        // a flask above the working maximum is better than preparing the stock twice
        enough = all.where((f) => f >= need * _margin - 1e-9 && mass(f) >= wMin - 1e-9 && mass(f) <= g.maxWeightMg + 1e-9).toList();
      }
      final exact = enough.where((f) => (pure(f) * 10 - jsRound(pure(f) * 10)).abs() < 1e-6).toList();
      F = exact.isNotEmpty ? exact.first : (enough.isNotEmpty ? enough.first : inRange.last);
    } else if (mass(flasks.last) < wMin) {
      F = flasks.last; // too dilute to weigh: take the minimum weight in the largest working flask
    } else {
      F = flasks.first;
    }
  }
  return (w: jsMin([weigh(F), g.maxWeightMg]), F: F, times: _times(need, F));
}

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

  // ---- impurity stocks
  final stocks = <String, _Stk>{};
  final needed = <String, double>{};

  double loqMult = 20, linMult = 10, mixMult = 10;
  var lodStockUsed = false;

  void designPass() {
    lodStockUsed = false;
    solutions.clear();
    order = 0;
    conc.clear();
    double stockConcOf(String id) => stocks[id]!.conc;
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

    RsComponent comp(String parentId, double v) {
      final x = _isBulb(g, _tidy(v)) ? _tidy(v) : jsRound(v * 10) / 10;
      return RsComponent(parentId, x, !_isBulb(g, x));
    }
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

    final spikeDemand = spikeKinds.fold<double>(0, (a, x) => a + (x.pct / 1000) * r.testFlaskMl * x.reps);
    final recDemand = recLevels.fold<double>(0, (a, l) => a + (l / 1000) * r.testFlaskMl * reps(st.recReps));
    final loqDemand = 2.5 + (st.recOn ? 2.5 * reps(st.recReps) : 0);

    if (imps.isEmpty) return; // nothing to validate without impurities

    if (needS1) {
      // choose the LOQ stock multiple (x LOQ), its flask, and the LOQ solution flask together
      final apiLoq = (st.loqPct / 100) * ct;
      final s1Flasks = <double>[
        ...[50.0, 100.0].where(g.flasks.contains),
        ..._flaskCandidates(g, 'inter', loqDemand).where((f) => f != 50 && f != 100),
      ];
      ({double mult, double F, List<RsComponent> comps, double Floq, double vS1, double? Fint, double a, double vApi, List<double> cost})? best;
      for (final mult in const [20.0, 25.0, 40.0, 50.0, 100.0, 200.0]) {
        for (var fi = 0; fi < s1Flasks.length; fi++) {
          final F = s1Flasks[fi];
          final comps = impComps(F, (i) => mult * ((loqPctOf(i) / 100) * ct), g.tolLoqPct);
          if (comps == null) continue;
          final s1Grad = comps.where((c) => c.isGraduated).length.toDouble();
          var s1Err = 0.0;
          for (var k = 0; k < comps.length; k++) {
            final want = mult * ((loqPctOf(imps[k]) / 100) * ct) * F / stockConcOf(imps[k].id);
            s1Err = jsMax([s1Err, (comps[k].volume - want).abs() / want]);
          }
          for (final Floq in _flaskCandidates(g, 'level', 0)) {
            final vS1 = _pickVolume(g, Floq / mult, g.tolLoqPct);
            if (vS1 == null) continue;
            final mass = apiLoq * Floq;
            double? fint;
            var a = 1.0;
            _Picked? va = _pickVolume(g, mass / stdStock, 0.5);
            if (va != null && va.grad) va = null;
            if (va == null) {
              List<double>? apiCost;
              for (final ai in const [1.0, 2.0, 5.0, 10.0]) {
                if (!_isBulb(g, ai)) continue;
                for (final fc in const [10.0, 20.0, 25.0, 50.0, 100.0]) {
                  if (!g.flasks.contains(fc)) continue;
                  final p = _pickVolume(g, mass / (stdStock * ai / fc), g.tolLoqPct);
                  if (p == null) continue;
                  final c = <double>[jsRound(p.err * 100), ai, (p.v - 5).abs(), p.grad ? 1 : 0];
                  if (apiCost == null || _lexLess(c, apiCost)) {
                    apiCost = c;
                    fint = fc;
                    a = ai;
                    va = p;
                  }
                }
              }
            }
            if (va == null) continue;
            final rank = _flaskCandidates(g, 'level', 0).indexOf(Floq).toDouble();
            final cost = <double>[rank, jsRound(va.err * 100), fi.toDouble(), jsRound(s1Err * 100), s1Grad, vS1.grad ? 1 : 0, mult];
            if (best == null || _lexLess(cost, best.cost)) {
              best = (mult: mult, F: F, comps: comps, Floq: Floq, vS1: vS1.v, Fint: fint, a: a, vApi: va.v, cost: cost);
            }
          }
        }
      }
      final tg = <String, double>{};
      for (final i in imps) {
        tg[i.id] = loqPctOf(i);
      }
      tg[rsApiAnalyte] = st.loqPct;
      if (best != null) {
        loqMult = best.mult;
        place('sol_loq_stock', 'S1', 'LOQ Stock (impurities)', 'loqStock', 'Stock', best.F, best.comps, {});
        if (best.Fint != null) {
          place('sol_api_loq_inter', 'INT-API', 'API Intermediate Dilution (for LOQ)', 'apiInter', 'Inter', best.Fint!, [comp(rsRawApi, best.a)], {});
        }
        place('sol_loq_sol', 'LOQ', 'LOQ Solution', 'loqSol', 'LOQ', best.Floq,
            [comp('sol_loq_stock', best.vS1), comp(best.Fint != null ? 'sol_api_loq_inter' : rsRawApi, best.vApi)], tg);
      } else {
        loqMult = 40;
        final F = s1Flasks.isEmpty ? 50.0 : s1Flasks.first;
        place('sol_loq_stock', 'S1', 'LOQ Stock (impurities)', 'loqStock', 'Stock', F, lastResort(F, (i) => loqMult * ((loqPctOf(i) / 100) * ct)), {});
        place('sol_api_loq_inter', 'INT-API', 'API Intermediate Dilution (for LOQ)', 'apiInter', 'Inter', 50, [RsComponent(rsRawApi, 1, false)], {});
        place('sol_loq_sol', 'LOQ', 'LOQ Solution', 'loqSol', 'LOQ', 100, [
          comp('sol_loq_stock', 100 / loqMult),
          comp('sol_api_loq_inter', jsMax([g.minPipetteMl, (apiLoq * 100) / conc['sol_api_loq_inter']![rsApiAnalyte]!])),
        ], tg);
      }
      // LOD: dilute LOQ solution by lodRatio
      final lodTg = <String, double>{};
      for (final i in imps) {
        lodTg[i.id] = lodPctOf(i);
      }
      lodTg[rsApiAnalyte] = (truthy(st.unknownLodPct) && st.unknownLodPct! > 0) ? st.unknownLodPct! : _round(st.loqPct * st.lodRatio, 6);
      // one LOQ dilution only works when every analyte has the same LOD / LOQ ratio
      final ratio = lodTg[rsApiAnalyte]! / st.loqPct;
      final uniform = imps.every((i) => (lodPctOf(i) / loqPctOf(i) - ratio).abs() < 1e-6);
      ({double F, double v, List<double> cost})? lod;
      if (uniform) {
        final lodFlasks = _sortedAsc(g.flasks).where((f) => f >= 10).toList();
        for (var k = 0; k < lodFlasks.length; k++) {
          final F = lodFlasks[k];
          final p = _pickVolume(g, ratio * F, g.tolLoqPct);
          if (p == null) continue;
          var worst = 0.0;
          for (final e in lodTg.entries) {
            final want = e.value / 100 * ct;
            final got = (conc['sol_loq_sol']![e.key] ?? 0) * p.v / F;
            if (want > 0) worst = jsMax([worst, (got - want).abs() / want]);
          }
          final cost = <double>[jsRound(worst * 1000), F >= 20 ? 0 : 1, F];
          if (lod == null || _lexLess(cost, lod.cost)) lod = (F: F, v: p.v, cost: cost);
        }
      }
      if (lod != null) {
        place('sol_lod_sol', 'LOD', 'LOD Solution', 'lodSol', 'LOD', lod.F, [comp('sol_loq_sol', lod.v)], lodTg);
      } else {
        // LOD stock (S1-LOD): every analyte at a multiple of its own LOD, then one dilution
        final flasks = _sortedAsc(g.flasks);
        ({double mult, double Fs, double Fd, List<RsComponent> comps, List<double> cost})? bs;
        for (final mult in const [50.0, 100.0, 200.0, 20.0]) {
          final Fd = flasks.where((f) => f >= mult).toList();
          if (Fd.isEmpty || !_isBulb(g, Fd.first / mult)) continue;
          for (final Fs in [100.0, 50.0, 25.0].where(flasks.contains)) {
            final wanted = <String, double>{
              rsRawApi: mult * (lodTg[rsApiAnalyte]! / 100 * ct) * Fs / stdStock,
              for (final i in imps) rsRawId(i.id): mult * ((lodPctOf(i) / 100) * ct) * Fs / stockConcOf(i.id),
            };
            final comps = <RsComponent>[];
            for (final e in wanted.entries) {
              final p = _pickVolume(g, e.value, 3);
              if (p != null) comps.add(comp(e.key, p.v));
            }
            if (comps.length != wanted.length) continue;
            final cost = <double>[comps.where((c) => c.isGraduated).length.toDouble()];
            if (bs == null || _lexLess(cost, bs.cost)) bs = (mult: mult, Fs: Fs, Fd: Fd.first, comps: comps, cost: cost);
          }
        }
        final mult = bs?.mult ?? 50.0;
        final Fs = bs?.Fs ?? 100.0;
        final Fd = bs?.Fd ?? 50.0;
        final comps = bs?.comps ??
            [
              comp(rsRawApi, jsMax([g.minPipetteMl, mult * (lodTg[rsApiAnalyte]! / 100 * ct) * Fs / stdStock])),
              for (final i in imps) comp(rsRawId(i.id), jsMax([g.minPipetteMl, mult * ((lodPctOf(i) / 100) * ct) * Fs / stockConcOf(i.id)])),
            ];
        lodStockUsed = true;
        place('sol_lod_stock', 'S1-LOD', 'LOD Stock (impurities)', 'lodStock', 'Stock', Fs, comps, {});
        place('sol_lod_sol', 'LOD', 'LOD Solution', 'lodSol', 'LOD', Fd, [comp('sol_lod_stock', Fd / mult)], lodTg);
      }
    }

    // linearity: one stock at m x spec level, chosen so that stock and level aliquots are bulb-pipettable
    if (needS2) {
      final s2Flasks = <double>[
        ...[50.0, 100.0].where(g.flasks.contains),
        ..._flaskCandidates(g, 'inter', 0).where((f) => f < 50),
      ];
      if (s2Flasks.isEmpty) s2Flasks.addAll(_flaskCandidates(g, 'inter', 0));
      ({double m, double F, List<RsComponent> comps, List<double> cost})? best;
      for (final m in const [10.0, 20.0, 40.0, 50.0, 100.0]) {
        var levelGrad = 0.0, levelMiss = 0.0;
        for (final lv in st.linLevels) {
          final p = _pickLevel(g, (F) => F * lv / 100 / m, g.tolLevelPct);
          if (p == null) {
            levelMiss++;
          } else if (p.p.grad) {
            levelGrad++;
          }
        }
        for (var fi = 0; fi < s2Flasks.length; fi++) {
          final F = s2Flasks[fi];
          final ic = impComps(F, (i) => m * atLimit(r, i), 1);
          if (ic == null) continue;
          final vApi = _pickVolume(g, (m * apiAtDesign * F) / stdStock, 1);
          if (vApi == null) continue;
          final comps = [...ic, comp(rsRawApi, vApi.v)];
          final cost = <double>[levelMiss, comps.where((c) => c.isGraduated).length.toDouble(), fi.toDouble(), levelGrad, m];
          if (best == null || _lexLess(cost, best.cost)) best = (m: m, F: F, comps: comps, cost: cost);
        }
      }
      final F2 = best?.F ?? (s2Flasks.isEmpty ? 50.0 : s2Flasks.first);
      linMult = best?.m ?? 10;
      final comps = best?.comps ??
          [...lastResort(F2, (i) => linMult * atLimit(r, i)), comp(rsRawApi, jsMax([g.minPipetteMl, (linMult * apiAtDesign * F2) / stdStock]))];
      place('sol_lin_stock', 'S2', 'Linearity Stock', 'linStock', 'Stock', F2, comps, {});
      final apiStockOf = conc['sol_lin_stock']![rsApiAnalyte]!;
      for (var k = 0; k < st.linLevels.length; k++) {
        final lv = st.linLevels[k];
        final tg = <String, double>{};
        for (final i in imps) {
          tg[i.id] = (lv / 100) * i.specLimit;
        }
        tg[rsApiAnalyte] = (lv / 100) * r.designSpecPct;
        final picked = _pickLevel(g, (F) => ((lv / 100) * apiAtDesign * F) / apiStockOf, g.tolLevelPct);
        final fc = _flaskCandidates(g, 'level', 0);
        final F = picked?.F ?? (fc.isEmpty ? 50.0 : fc.last);
        final v = picked?.p.v ?? jsMax([g.minPipetteMl, ((lv / 100) * apiAtDesign * F) / apiStockOf]);
        place('sol_lin_${k + 1}', 'L${k + 1}', 'Linearity ${_pctName(lv)}%', 'linLevel', _pctName(lv), F, [comp('sol_lin_stock', v)], tg);
      }
    }

    // impurity mix stock: 10 x (or 20 x when that pipettes better) spec level
    double F3 = 0;
    if (needS3) {
      final flasks = _sortedAsc(g.flasks);
      ({double mult, double F, double times, List<RsComponent> comps, List<double> cost})? best;
      for (final m in const [10.0, 20.0]) {
        double aliquot(RsImpurity i, double F) => (m * atLimit(r, i) * F) / stockConcOf(i.id);
        // the LOQ recovery level also draws on the mix stock when there is no LOQ stock
        var loqFromMix = 0.0;
        if (st.recOn && !needS1 && imps.isNotEmpty) {
          var acc = 0.0;
          for (final i in imps) {
            acc += loqPctOf(i) / (m * i.specLimit);
          }
          loqFromMix = jsMax([g.minPipetteMl, acc / imps.length * r.testFlaskMl]) * reps(st.recReps);
        }
        final demand = (recDemand + spikeDemand) * 10 / m + loqFromMix;
        double F;
        double times = 1;
        if (demand <= 0) {
          F = flasks.contains(50.0) ? 50 : (flasks.contains(25.0) ? 25 : (flasks.isEmpty ? 50 : flasks.last));
        } else {
          final enough = flasks.where((f) => f >= 50 && f >= demand * _margin - 1e-9).toList();
          if (enough.isNotEmpty) {
            F = enough.first;
          } else {
            bool bulbs(double f) => imps.every((i) {
                  final p = _pickVolume(g, aliquot(i, f), 1);
                  return p != null && !p.grad;
                });
            final fit = flasks.where(bulbs).toList();
            final from = fit.isNotEmpty ? fit : (flasks.isEmpty ? [100.0] : [flasks.last]);
            F = from.first;
            for (final f in from) {
              if (f * _times(demand, f) <= F * _times(demand, F)) F = f;
            }
            times = _times(demand, F);
          }
        }
        var err = 0.0;
        final comps = imps.map((i) {
          final want = aliquot(i, F);
          final raw = jsMax([g.minPipetteMl, want]);
          final p = _pickVolume(g, raw, 0.5);
          final c = comp(rsRawId(i.id), p?.v ?? jsRound(raw * 10) / 10);
          err = jsMax([err, (c.volume - want).abs() / want]);
          return c;
        }).toList();
        final cost = <double>[comps.where((c) => c.isGraduated).length.toDouble(), jsRound(err * 100), m];
        if (best == null || _lexLess(cost, best.cost)) best = (mult: m, F: F, times: times, comps: comps, cost: cost);
      }
      F3 = best!.F;
      mixMult = best.mult;
      place('sol_mix_stock', 'S3', 'Impurity Mix Stock', 'mixStock', 'Stock', F3, best.comps, {}, best.times);
      void levelSolution(String id, String code, String name, String role, String level, double pct, String parent, double nRep, double tolPct, [bool lq = false]) {
        final tg = <String, double>{};
        for (final i in imps) {
          tg[i.id] = lq ? loqPctOf(i) : (pct / 100) * i.specLimit;
        }
        final double frac;
        if (lq) {
          if (needS1) {
            frac = 1 / loqMult;
          } else {
            var acc = 0.0;
            for (final i in imps) {
              acc = acc + (((loqPctOf(i) / 100) * ct) / (conc['sol_mix_stock']![i.id] ?? double.nan));
            }
            frac = acc / jsMax([1, imps.length]);
          }
        } else {
          frac = pct / 100 / mixMult;
        }
        final F = r.testFlaskMl;
        final raw = jsMax([g.minPipetteMl, frac * F]);
        final p = _pickVolume(g, raw, 0.5);
        final v = p != null ? p.v : jsRound(raw * 10) / 10;
        place(id, code, name, role, level, F, [comp(parent, v)], tg, 1);
      }

      if (st.recOn) {
        levelSolution('sol_rec_loq', 'R0', 'Recovery LOQ (spiked sample)', 'recLevel', 'LOQ', 0, needS1 ? 'sol_loq_stock' : 'sol_mix_stock', reps(st.recReps), g.tolLoqPct, true);
        for (var k = 0; k < recLevels.length; k++) {
          final lv = recLevels[k];
          levelSolution('sol_rec_${k + 1}', 'R${k + 1}', 'Recovery ${_pctName(lv)}% (spiked sample)', 'recLevel', _pctName(lv), lv, 'sol_mix_stock', reps(st.recReps), g.tolLevelPct);
        }
      }
      for (final s in spikeKinds) {
        levelSolution(const {'MP': 'sol_method_precision_spike', 'SP': 'sol_spec_spike', 'IP': 'sol_ip_spike', 'ROB': 'sol_rob_spike', 'STAB': 'sol_stab_spike'}[s.code]!, s.code, s.name, s.role, s.level, s.pct, 'sol_mix_stock', s.reps, g.tolLevelPct);
      }
    }
    // individual impurity solutions
    if (st.indivOn) {
      for (var k = 0; k < imps.length; k++) {
        final i = imps[k];
        final tg = <String, double>{i.id: (st.indivPct / 100) * i.specLimit};
        final stockC = stockConcOf(i.id);
        double rawOf(double F) => (((st.indivPct / 100) * atLimit(r, i)) * F) / stockC;
        final picked = _pickLevel(g, rawOf, g.tolLevelPct);
        final fc = _flaskCandidates(g, 'level', 0);
        final F = picked?.F ?? (fc.isEmpty ? 50.0 : fc.last);
        final v = picked?.p.v ?? jsMax([g.minPipetteMl, rawOf(F)]);
        place('sol_indiv_${i.id}', 'ID-${k + 1}', '${i.name} Individual Solution (${_pctName(st.indivPct)}% of limit)', 'indivSol', _pctName(st.indivPct), F, [comp(rsRawId(i.id), v)], tg);
      }
    }
  }

  // ---- size the stocks without demand, design, then re-size them for the measured demand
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
        if (c.parentId == parentId) d += c.volume * runsOf(s);
      }
    }
    return d;
  }

  void sizeStocks() {
    for (final i in imps) {
      final manual = r.existingStocks[i.id];
      final need = demandOf(rsRawId(i.id));
      needed[i.id] = need;
      final pot = i.purityPct;
      final cf = or(i.convFactor, 1);
      if (manual != null && manual.isAutoDesigned == false) {
        final mp = manual.potencyPct ?? pot;
        final mc = manual.convFactor ?? cf;
        stocks[i.id] = _Stk(chainConc(manual.weightMg, mp, mc, manual.volumeMl, []), manual.weightMg, manual.volumeMl, or(manual.makeTimes, 1), mp, mc, true);
        continue;
      }
      final fixedF = (manual != null && manual.volumeMl > 0) ? manual.volumeMl : 0.0;
      final z = _sizeStock(g, atLimit(r, i), pot, cf, need, wMin, g.tuneWeights, fixedF);
      stocks[i.id] = _Stk(chainConc(z.w, pot, cf, z.F, []), z.w, z.F, z.times, pot, cf, false);
    }
  }

  sizeStocks();
  designPass();
  for (var n = 0; n < 3; n++) {
    sizeStocks();
    designPass();
  }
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
    if (used.isEmpty && id != rsRawApi && kind != 'intermediate') return;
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
  if (needS1 && imps.isNotEmpty) notes.add('LOQ chain: LOQ Stock holds impurities at ${jsNum(loqMult)}× LOQ; LOQ and LOD solutions designed on target.');
  if (lodStockUsed) {
    notes.add('LOD Stock holds every impurity at ${jsNum(_round(solutions.firstWhere((s) => s.id == 'sol_lod_sol').finalVolume / solutions.firstWhere((s) => s.id == 'sol_lod_sol').components.first.volume, 2))}× its own LOD, pipetted from the impurity stocks already weighed for this design — no extra weighing. One dilution then puts every analyte on its LOD at once, with nothing carried at an LOQ level.');
  }
  if (needS2 && imps.isNotEmpty) notes.add('Linearity: single Linearity Stock holding all analytes at ${jsNum(linMult)}× spec level. All ${st.linLevels.length} levels hit target simultaneously.');
  if (needS3 && imps.isNotEmpty) {
    RsSolution? s3;
    for (final s in solutions) {
      if (s.id == 'sol_mix_stock') {
        s3 = s;
        break;
      }
    }
    var mix = 10.0;
    if (s3 != null && imps.isNotEmpty) {
      mix = _round((conc['sol_mix_stock']![imps.first.id] ?? double.nan) / atLimit(r, imps.first), 1);
    }
    notes.add('Recovery & Spikes: Spikes designed directly in the ${jsNum(r.testFlaskMl)} mL primary flask from Impurity Mix Stock (${jsNum(mix)}× spec).');
    if (s3 != null && demandOf('sol_mix_stock') > 0 && (s3.finalVolume > 50 || s3.makeTimes > 1)) {
      if (s3.makeTimes > 1) {
        notes.add('Impurity Mix Stock: prepare ${jsNum(s3.makeTimes)} times (${fmt1(demandOf('sol_mix_stock'))} mL required).');
      } else {
        notes.add('Impurity Mix Stock scaled to ${jsNum(s3.finalVolume)} mL to supply ${fmt1(demandOf('sol_mix_stock'))} mL across all replicates${r.autoSizeForStudy ? ' with zero shortfall' : ''}.');
      }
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
