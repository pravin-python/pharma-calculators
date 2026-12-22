// Purpose : Assay validation design solver (port of LabQuants POST /v1/assay/design): standards chain, placebo,
//           specificity stocks/spiked solutions, linearity, precision, accuracy/range, robustness/filter/stability,
//           content uniformity, stock-volume check, bench instructions.
// Corpus  : corpus/assay_design.json (120 live-API cases, set 'main') + assay_design_v2.json (12, set 'v2');
//           fixture test_fixtures/assay_design_cases.json.gz also carries the TypeScript port's output (`ts`).
// Result  : Dart == TypeScript port on 132/132 cases (see test). Vs the live API the TS port (and so this port) is NOT
//           exact: 15/120 'main' cases fully identical (glassware optimiser of the original is private; linearity
//           stock, accuracy spiking stock, content uniformity glassware and long warnings are heuristics).
//
// Pure Dart. Operand order of every float expression mirrors the TypeScript source.

import 'js_compat.dart';

class DAActive {
  DAActive(this.id, this.name, this.potencyPct, this.convFactor);
  factory DAActive.fromJson(Map j) => DAActive(js(j['id']), js(j['name']), jd(j['potencyPct']), jd(j['convFactor']));
  final String id;
  final String name;
  final double potencyPct;
  final double convFactor;
}

class DAStrength {
  DAStrength(this.id, this.name, this.avgWeightMg, this.placeboWeightMg, this.labelClaims, this.cuFlaskMl, this.cuDilAliquot, this.cuDilFlask);
  factory DAStrength.fromJson(Map j) => DAStrength(js(j['id']), js(j['name']), jd(j['avgWeightMg']), jdn(j['placeboWeightMg']), jdm(j['labelClaims']),
      jdn(j['cuFlaskMl']), jdn(j['cuDilAliquot']), jdn(j['cuDilFlask']));
  final String id;
  final String name;
  final double avgWeightMg;
  final double? placeboWeightMg;
  final Map<String, double> labelClaims;
  final double? cuFlaskMl;
  final double? cuDilAliquot;
  final double? cuDilFlask;
}

class DAImpurity {
  DAImpurity(this.id, this.name, this.ofActiveId, this.potencyPct, this.convFactor);
  factory DAImpurity.fromJson(Map j) => DAImpurity(js(j['id']), js(j['name']), js(j['ofActiveId']), jd(j['potencyPct']), jd(j['convFactor']));
  final String id;
  final String name;
  final String ofActiveId;
  final double potencyPct;
  final double convFactor;
}

class DADilution {
  DADilution(this.aliquotMl, this.toVolumeMl);
  factory DADilution.fromJson(Map j) => DADilution(jd(j['aliquotMl']), jd(j['toVolumeMl']));
  final double aliquotMl;
  final double toVolumeMl;
}

class DAParams {
  DAParams.fromJson(Map j)
      : sstOn = jb(j['sstOn']),
        sstCount = jd(j['sstCount']),
        specOn = jb(j['specOn']),
        specSpikePct = jd(j['specSpikePct']),
        specIndiv = jb(j['specIndiv']),
        specPlacebo = jb(j['specPlacebo']),
        linOn = jb(j['linOn']),
        linLevels = jdl(j['linLevels']),
        linSource = js(j['linSource']),
        mpOn = jb(j['mpOn']),
        mpCount = jd(j['mpCount']),
        mpPerStrength = jb(j['mpPerStrength']),
        ipOn = jb(j['ipOn']),
        ipCount = jd(j['ipCount']),
        ipPerStrength = jb(j['ipPerStrength']),
        accOn = jb(j['accOn']),
        accLevels = jdl(j['accLevels']),
        accReps = jd(j['accReps']),
        accMode = js(j['accMode']),
        accPerStrengthCorners = jb(j['accPerStrengthCorners']),
        applyPotency = jb(j['applyPotency']),
        rangeOn = jb(j['rangeOn']),
        rangeCount = jd(j['rangeCount']),
        robOn = jb(j['robOn']),
        robConditions = jd(j['robConditions']),
        robReps = jd(j['robReps']),
        filtOn = jb(j['filtOn']),
        filtFilters = jd(j['filtFilters']),
        stabOn = jb(j['stabOn']),
        cuOn = jb(j['cuOn']),
        cuUnits = jd(j['cuUnits']),
        cuFlaskMl = jd(j['cuFlaskMl']),
        cuDilAliquot = jd(j['cuDilAliquot']),
        cuDilFlask = jd(j['cuDilFlask']),
        productType = js(j['productType']);
  final bool sstOn;
  final double sstCount;
  final bool specOn;
  final double specSpikePct;
  final bool specIndiv;
  final bool specPlacebo;
  final bool linOn;
  final List<double> linLevels;
  final String linSource;
  final bool mpOn;
  final double mpCount;
  final bool mpPerStrength;
  final bool ipOn;
  final double ipCount;
  final bool ipPerStrength;
  final bool accOn;
  final List<double> accLevels;
  final double accReps;
  final String accMode;
  final bool accPerStrengthCorners;
  final bool applyPotency;
  final bool rangeOn;
  final double rangeCount;
  final bool robOn;
  final double robConditions;
  final double robReps;
  final bool filtOn;
  final double filtFilters;
  final bool stabOn;
  final bool cuOn;
  final double cuUnits;
  final double cuFlaskMl;
  final double cuDilAliquot;
  final double cuDilFlask;
  final String productType;
}

class DAGlassware {
  DAGlassware.fromJson(Map j)
      : pipettes = jdl(j['pipettes']),
        flasks = jdl(j['flasks']),
        maxFlaskMl = jd(j['maxFlaskMl']),
        allowGrad = jb(j['allowGrad']),
        gradMaxMl = jd(j['gradMaxMl']),
        tolPct = jd(j['tolPct']),
        apiMinMg = jd(j['apiMinMg']),
        apiMaxMg = jd(j['apiMaxMg']),
        impMinMg = jd(j['impMinMg']),
        impMaxMg = jd(j['impMaxMg']),
        balanceMinMg = jdn(j['balanceMinMg']),
        minPipetteMl = jdn(j['minPipetteMl']);
  final List<double> pipettes;
  final List<double> flasks;
  final double maxFlaskMl;
  final bool allowGrad;
  final double gradMaxMl;
  final double tolPct;
  final double apiMinMg;
  final double apiMaxMg;
  final double impMinMg;
  final double impMaxMg;
  final double? balanceMinMg;
  final double? minPipetteMl;
}

class AssayDesignRequest {
  AssayDesignRequest.fromJson(Map j)
      : productName = js(j['productName']),
        protocolNo = js(j['protocolNo']),
        actives = (j['actives'] as List).map((e) => DAActive.fromJson(e as Map)).toList(),
        strengths = (j['strengths'] as List).map((e) => DAStrength.fromJson(e as Map)).toList(),
        valStrengthId = js(j['valStrengthId']),
        testRefActiveId = js(j['testRefActiveId']),
        testEquivMg = jd(j['testEquivMg']),
        testFlaskMl = jd(j['testFlaskMl']),
        testDilutions = (j['testDilutions'] as List).map((e) => DADilution.fromJson(e as Map)).toList(),
        stdWeights = jdm(j['stdWeights']),
        stdFlaskMl = jd(j['stdFlaskMl']),
        stdDilutions = (j['stdDilutions'] as List).map((e) => DADilution.fromJson(e as Map)).toList(),
        impurities = (j['impurities'] as List).map((e) => DAImpurity.fromJson(e as Map)).toList(),
        params = DAParams.fromJson(j['params'] as Map),
        glassware = DAGlassware.fromJson(j['glassware'] as Map);
  final String productName;
  final String protocolNo;
  final List<DAActive> actives;
  final List<DAStrength> strengths;
  final String valStrengthId;
  final String testRefActiveId;
  final double testEquivMg;
  final double testFlaskMl;
  final List<DADilution> testDilutions;
  final Map<String, double> stdWeights;
  final double stdFlaskMl;
  final List<DADilution> stdDilutions;
  final List<DAImpurity> impurities;
  final DAParams params;
  final DAGlassware glassware;
}

class DAComponent {
  DAComponent({this.src, this.vol, this.weighAnalyte, this.weighMg, this.matrix, this.strengthId, this.matrixMg, this.eqMg, this.units});
  String? src;
  double? vol;
  String? weighAnalyte;
  double? weighMg;
  String? matrix;
  String? strengthId;
  double? matrixMg;
  double? eqMg;
  double? units;

  Map<String, dynamic> toJson() => {
        'src': src,
        'vol': _n(vol),
        'weighAnalyte': weighAnalyte,
        'weighMg': _n(weighMg),
        'matrix': matrix,
        'strengthId': strengthId,
        'matrixMg': _n(matrixMg),
        'eqMg': _n(eqMg),
        'units': _n(units),
      };
}

class DASolution {
  DASolution({
    required this.id,
    required this.code,
    required this.name,
    required this.group,
    required this.role,
    required this.finalVolumeMl,
    required this.components,
    required this.reps,
    required this.thenDilute,
    required this.prepNote,
    this.makeTimes = 1,
  });
  final String id;
  final String code;
  final String name;
  final String group;
  final String role;
  int order = 0;
  double finalVolumeMl;
  final List<DAComponent> components;
  Map<String, double> targets = {};
  final double reps;
  double makeTimes;
  final bool thenDilute;
  final String prepNote;

  Map<String, dynamic> toJson() => {
        'makeTimes': _n(makeTimes),
        'id': id,
        'code': code,
        'name': name,
        'group': group,
        'role': role,
        'finalVolumeMl': _n(finalVolumeMl),
        'components': components.map((c) => c.toJson()).toList(),
        'targets': targets.map((k, v) => MapEntry(k, _n(v))),
        'reps': _n(reps),
        'thenDilute': thenDilute,
        'prepNote': prepNote,
        'order': order,
      };
}

class DABenchInstruction {
  DABenchInstruction(this.code, this.solutionName, this.group, this.flaskMl, this.reps, this.steps, this.resultingSummary);
  final String code;
  final String solutionName;
  final String group;
  final double flaskMl;
  final double reps;
  final List<String> steps;
  final String resultingSummary;
  Map<String, dynamic> toJson() => {
        'code': code,
        'solutionName': solutionName,
        'group': group,
        'flaskMl': _n(flaskMl),
        'reps': _n(reps),
        'steps': steps,
        'resultingSummary': resultingSummary,
      };
}

class DAMaterial {
  DAMaterial(this.name, this.totalVolumeNeeded, this.flaskVolume, this.isShortfall, this.usedInSolutions);
  final String name;
  final double totalVolumeNeeded;
  final double flaskVolume;
  final bool isShortfall;
  final List<String> usedInSolutions;
  Map<String, dynamic> toJson() => {
        'name': name,
        'totalVolumeNeeded': _n(totalVolumeNeeded),
        'flaskVolume': _n(flaskVolume),
        'isShortfall': isShortfall,
        'usedInSolutions': usedInSolutions,
      };
}

class AssayDesignResult {
  AssayDesignResult(this.solutions, this.benchInstructions, this.materialRequirements, this.warnings, this.notes, this.concentrations);
  final List<DASolution> solutions;
  final List<DABenchInstruction> benchInstructions;
  final List<DAMaterial> materialRequirements;
  final List<String> warnings;
  final List<String> notes;
  final Map<String, Map<String, double>> concentrations;

  Map<String, dynamic> toJson() => {
        'solutions': solutions.map((s) => s.toJson()).toList(),
        'benchInstructions': benchInstructions.map((s) => s.toJson()).toList(),
        'materialRequirements': materialRequirements.map((s) => s.toJson()).toList(),
        'warnings': warnings,
        'notes': notes,
        'concentrations': concentrations.map((k, v) => MapEntry(k, v.map((a, b) => MapEntry(a, _n(b))))),
      };
}

/// Per-solution manual overrides (keyed by solution code).
class DAOverride {
  DAOverride({this.finalVolumeMl, this.weights, this.vols});
  double? finalVolumeMl;
  Map<String, double>? weights;
  Map<String, double>? vols;
}

typedef DAOverrides = Map<String, DAOverride>;

double? _n(double? x) => (x == null || !x.isFinite) ? null : x;

double _r1(double x) => jsRound(x * 10 + 1e-9) / 10;

double _potF(double potencyPct, double convFactor, bool apply) => (apply ? potencyPct / 100 : 1) * convFactor;

class _PipVol {
  _PipVol(this.vol, this.grad);
  final double vol;
  final bool grad;
}

List<_PipVol> _pipetteVolumes(DAGlassware gw) {
  final out = <_PipVol>[for (final v in gw.pipettes.where((v) => v > 0)) _PipVol(v, false)];
  if (gw.allowGrad) {
    final have = gw.pipettes.toSet();
    final n = jsRound(gw.gradMaxMl * 10).toInt();
    for (var t = 1; t <= n; t++) {
      final v = t / 10;
      if (!have.contains(v)) out.add(_PipVol(v, true));
    }
  }
  return out;
}

class _Pick {
  _Pick(this.vol, this.flask, this.err, this.grad);
  final double vol;
  final double flask;
  final double err;
  final bool grad;
}

class _Stock {
  _Stock(this.flask, this.w, this.conc, this.score, this.picks);
  final double flask;
  final Map<String, double> w;
  final double conc;
  final double score;
  final List<_Pick?> picks;
}

List<double> _sorted(Iterable<double> v) => (v.toList()..sort((a, b) => a.compareTo(b)));

AssayDesignResult solveAssayDesign(AssayDesignRequest req, [DAOverrides overrides = const {}]) {
  final p = req.params;
  final gw = req.glassware;
  final apply = p.applyPotency;
  final warnings = <String>[];
  final notes = <String>[];
  final sols = <DASolution>[];
  var order = 0;
  final api = p.productType == 'API';

  final List<DAStrength> strengths = api ? [] : req.strengths;
  final DAStrength? valStr = req.strengths.where((s) => s.id == req.valStrengthId).isNotEmpty
      ? req.strengths.firstWhere((s) => s.id == req.valStrengthId)
      : (req.strengths.isNotEmpty ? req.strengths.first : null);
  final String? refId = req.testRefActiveId.isNotEmpty ? req.testRefActiveId : (req.actives.isNotEmpty ? req.actives.first.id : null);
  DAActive? act(String? id) {
    for (final a in req.actives) {
      if (a.id == id) return a;
    }
    return null;
  }

  DAImpurity? impOf(String? id) {
    for (final i in req.impurities) {
      if (i.id == id) return i;
    }
    return null;
  }

  var testDilFactor = 1.0;
  for (final d in req.testDilutions) {
    testDilFactor = testDilFactor * (d.toVolumeMl > 0 ? d.aliquotMl / d.toVolumeMl : 1);
  }
  final thenDilute = req.testDilutions.isNotEmpty;
  final testFlask = req.testFlaskMl;

  DASolution add(DASolution sol) {
    order += 1;
    sol.order = order;
    final ov = overrides[sol.code];
    if (ov != null) {
      if (truthy(ov.finalVolumeMl) && ov.finalVolumeMl! > 0) sol.finalVolumeMl = ov.finalVolumeMl!;
      for (final c in sol.components) {
        if (c.weighAnalyte != null && ov.weights != null && ov.weights!.containsKey(c.weighAnalyte)) c.weighMg = ov.weights![c.weighAnalyte];
        if (c.src != null && ov.vols != null && ov.vols!.containsKey(c.src)) c.vol = ov.vols![c.src];
      }
    }
    sols.add(sol);
    return sol;
  }

  DASolution? byId(String id) {
    for (final s in sols) {
      if (s.id == id) return s;
    }
    return null;
  }

  DASolution mk(String id, String code, String name, String group, String role, double finalVolumeMl, List<DAComponent> components, double reps, bool thenDil, String prepNote, {double makeTimes = 1}) =>
      add(DASolution(id: id, code: code, name: name, group: group, role: role, finalVolumeMl: finalVolumeMl, components: components, reps: reps, thenDilute: thenDil, prepNote: prepNote, makeTimes: makeTimes));

  Map<String, double> concOf(DASolution s) {
    final out = <String, double>{};
    final V = s.finalVolumeMl;
    for (final c in s.components) {
      if (c.weighAnalyte != null && c.weighMg != null) {
        final aAct = act(c.weighAnalyte);
        final aImp = impOf(c.weighAnalyte);
        final double? pp = aAct?.potencyPct ?? aImp?.potencyPct;
        final double? cf = aAct?.convFactor ?? aImp?.convFactor;
        if (pp != null && cf != null) {
          out[c.weighAnalyte!] = (out[c.weighAnalyte!] ?? 0) + (c.weighMg! * _potF(pp, cf, apply || aImp != null) * 1000) / V;
        }
      } else if (c.src != null && c.vol != null) {
        final src = byId(c.src!);
        if (src != null) {
          for (final e in concOf(src).entries) {
            out[e.key] = (out[e.key] ?? 0) + (e.value * c.vol!) / V;
          }
        }
      }
    }
    return out;
  }

  void setTargets(DASolution s) {
    s.targets = concOf(s);
  }

  // ---- test concentration helpers
  double claimRef(DAStrength s) => or(s.labelClaims[refId], 0);
  double sampleMg(DAStrength s) => claimRef(s) > 0 ? (s.avgWeightMg * req.testEquivMg) / claimRef(s) : 0;
  double placeboUnit(DAStrength s) {
    if (s.placeboWeightMg != null) return s.placeboWeightMg!;
    var t = 0.0;
    for (final a in req.actives) {
      t = t + (s.labelClaims[a.id] ?? 0);
    }
    return s.avgWeightMg - t;
  }

  double placeboMg(DAStrength s) => claimRef(s) > 0 ? (placeboUnit(s) * req.testEquivMg) / claimRef(s) : 0;
  double testConc(DAStrength? s, DAActive a) {
    if (api) return req.testEquivMg > 0 ? (req.testEquivMg * 1000) / testFlask : 0;
    if (s == null) return 0;
    final cr = claimRef(s);
    return cr > 0 ? (((s.labelClaims[a.id] ?? 0) / cr) * req.testEquivMg * 1000) / testFlask : 0;
  }

  final valName = valStr?.name ?? '';
  double nominalInjected(DAActive a) => testConc(valStr, a) * testDilFactor;

  // ============================================================ system suitability standards
  final nStd = p.sstOn ? jsMax([1, p.sstCount]) : 1.0;
  final nd = req.stdDilutions.length;
  List<DAComponent> stdWeigh() => [for (final a in req.actives) DAComponent(weighAnalyte: a.id, weighMg: req.stdWeights[a.id] ?? 0)];
  for (var i = 1; i <= nStd; i++) {
    if (nd == 0) {
      final s = mk('raw_STD-$i', 'STD-$i', 'Standard Solution $i', 'sst', 'std', req.stdFlaskMl, stdWeigh(), 1, false, i == 1 && p.stabOn ? 'Kept and re-injected for Solution Stability evaluation.' : '');
      setTargets(s);
      continue;
    }
    final stk = mk('raw_STD-$i', 'STD-STK-$i', 'Standard Stock $i', 'sst', 'stdStock', req.stdFlaskMl, stdWeigh(), 1, false, '');
    setTargets(stk);
    var prev = stk;
    for (var j = 0; j < nd; j++) {
      final last = j == nd - 1;
      final d = req.stdDilutions[j];
      final s = mk(
        last ? 'std_sol_$i' : 'std_dil_${i}_${j + 1}',
        last ? 'STD-$i' : 'STD-DIL-$i.${j + 1}',
        last ? 'Standard Solution $i' : 'Standard Intermediate $i.${j + 1}',
        'sst',
        'std',
        d.toVolumeMl,
        [DAComponent(src: prev.id, vol: d.aliquotMl)],
        1,
        false,
        last && i == 1 && p.stabOn ? 'Kept and re-injected for Solution Stability evaluation.' : '',
      );
      setTargets(s);
      prev = s;
    }
  }

  // ============================================================ specificity
  double impConcTarget(DAImpurity imp) {
    final a = act(imp.ofActiveId) ?? req.actives.first;
    return (p.specSpikePct / 100) * testConc(valStr, a);
  }

  final impStockIds = <String>[];
  if (p.specOn) {
    if (p.specPlacebo && !api && valStr != null) {
      final s = mk('spec_placebo', 'PLACEBO', 'Placebo Blank ($valName)', 'spec', 'placebo', testFlask, [DAComponent(matrix: 'placebo', strengthId: valStr.id, matrixMg: placeboMg(valStr))], 1, thenDilute, '');
      s.targets = {};
    }
    for (var k = 0; k < req.impurities.length; k++) {
      final imp = req.impurities[k];
      final T = impConcTarget(imp);
      final f = _potF(imp.potencyPct, imp.convFactor, true);
      final idealConc = (T * testFlask) / 5;
      final flasks = _sorted(gw.flasks);
      var flask = flasks.isNotEmpty ? flasks.last : gw.maxFlaskMl;
      final needMl = 5 * ((p.specIndiv ? 1 : 0) + 1);
      for (final F in flasks) {
        if (F > needMl && _r1((idealConc * F) / (1000 * f)) >= gw.impMinMg - 1e-9) {
          flask = F;
          break;
        }
      }
      final w = _r1((idealConc * flask) / (1000 * f));
      final stk = mk('raw_IMP-${k + 1}', 'IMP-STK-${k + 1}', '${imp.name} Stock', 'stock', 'impStock', flask, [DAComponent(weighAnalyte: imp.id, weighMg: w)], 1, false, '');
      setTargets(stk);
      impStockIds.add(stk.id);
      if (p.specIndiv) {
        final s = mk('spec_indiv_${k + 1}', 'IMP-${k + 1}', '${imp.name} Specificity (${jsNum(p.specSpikePct)}%)', 'spec', 'indiv', testFlask, [DAComponent(src: stk.id, vol: 5)], 1, thenDilute, '');
        setTargets(s);
      }
    }
    if (valStr != null || api) {
      final comps = <DAComponent>[];
      if (valStr != null && !api) comps.add(DAComponent(matrix: 'sample', strengthId: valStr.id, matrixMg: sampleMg(valStr), eqMg: req.testEquivMg));
      if (api) comps.add(DAComponent(weighAnalyte: refId, weighMg: req.testEquivMg));
      for (final id in impStockIds) {
        comps.add(DAComponent(src: id, vol: 5));
      }
      mk('spec_spiked', 'SPEC-SPK', 'Spiked Sample (${jsNum(p.specSpikePct)}%)', 'spec', 'spiked', testFlask, comps, 1, thenDilute, '');
    }
  }

  // ============================================================ linearity
  final levelsAsc = _sorted(p.linLevels);
  var linActive = <double>[];

  void designLinearity(List<double> levels) {
    final pipes = _pipetteVolumes(gw);
    final flasks = _sorted(gw.flasks.where((x) => x <= gw.maxFlaskMl));
    final refA = act(refId) ?? req.actives.first;
    final cn = nominalInjected(refA);
    double pref(double v) => (v - 5).abs();
    final tol = gw.tolPct / 100;
    _Pick? bestFor(double stockConc, double lv) {
      final tgt = cn * lv;
      _Pick? best;
      for (final F in flasks) {
        for (final pp in pipes) {
          if (truthy(gw.minPipetteMl) && pp.vol < gw.minPipetteMl!) continue;
          if (pp.vol >= F) continue;
          final got = (stockConc * pp.vol) / F;
          final err = (got - tgt).abs() / tgt;
          if (err > tol + 1e-12) continue;
          final cand = _Pick(pp.vol, F, err, pp.grad);
          if (best == null) {
            best = cand;
          } else {
            final bs = (best.grad ? 100 : 0) + pref(best.vol) * 1 + jsRound(best.err * 1e6) / 1e3;
            final cs = (cand.grad ? 100 : 0) + pref(cand.vol) * 1 + jsRound(cand.err * 1e6) / 1e3;
            if (cs < bs - 1e-9) best = cand;
          }
        }
      }
      return best;
    }

    _Stock? bestStock;
    final allFlasks = _sorted(gw.flasks);
    const kList = [10.0, 5.0, 20.0, 25.0, 4.0, 8.0, 40.0, 50.0, 100.0, 2.0, 1.0];
    for (var ki = 0; ki < kList.length; ki++) {
      final k = kList[ki];
      for (final F in allFlasks) {
        final w = <String, double>{};
        for (final a in req.actives) {
          w[a.id] = _r1(((testConc(valStr, a) * testDilFactor * k) * F) / (1000 * _potF(a.potencyPct, a.convFactor, apply)));
        }
        final vals = w.values;
        if (jsMax(vals) > gw.apiMaxMg + 1e-9) break;
        if (jsMin(vals) < gw.apiMinMg - 1e-9) continue;
        final conc = (w[refA.id]! * _potF(refA.potencyPct, refA.convFactor, apply) * 1000) / F;
        final picks = [for (final lv in levels) bestFor(conc, lv / 100)];
        final miss = picks.where((x) => x == null).length;
        final grads = picks.where((x) => x != null && x.grad).length;
        final score = miss * 1000 + grads * 20 + ki.toDouble();
        if (bestStock == null || score < bestStock.score) bestStock = _Stock(F, w, conc, score, picks);
        break;
      }
    }
    if (bestStock == null) {
      var F = flasks.isNotEmpty ? flasks.last : 100.0;
      Map<String, double> wOf(double Fl) {
        final w = <String, double>{};
        for (final a in req.actives) {
          w[a.id] = _r1((testConc(valStr, a) * testDilFactor * 10 * Fl) / (1000 * _potF(a.potencyPct, a.convFactor, apply)));
        }
        return w;
      }

      var w = wOf(F);
      for (final Fl in flasks.reversed) {
        final t = wOf(Fl);
        if (jsMax(t.values) <= gw.apiMaxMg) {
          F = Fl;
          w = t;
          break;
        }
        F = Fl;
        w = t;
      }
      final conc = (w[refA.id]! * _potF(refA.potencyPct, refA.convFactor, apply) * 1000) / F;
      bestStock = _Stock(F, w, conc, 0, [for (final lv in levels) bestFor(conc, lv / 100)]);
    }
    final bs = bestStock;
    final stk = mk('raw_LS-1', 'LIN-STK', 'Linearity Stock', 'stock', 'linStock', bs.flask, [for (final a in req.actives) DAComponent(weighAnalyte: a.id, weighMg: bs.w[a.id])], 1, false, '');
    setTargets(stk);
    for (var k = 0; k < levels.length; k++) {
      final lv = levels[k];
      var pick = bs.picks[k];
      if (pick == null) {
        final tgt = cn * (lv / 100);
        _Pick? nb;
        for (final F in flasks) {
          for (final pp in pipes) {
            if (pp.vol >= F) continue;
            final err = ((bs.conc * pp.vol) / F - tgt).abs() / tgt;
            if (nb == null || err < nb.err - 1e-12) nb = _Pick(pp.vol, F, err, pp.grad);
          }
        }
        pick = nb;
        if (pick != null) {
          final used = ((bs.conc * pick.vol) / pick.flask / cn) * 100;
          warnings.add('Linearity ${trimNum(lv)}%: cannot be made within ${trimNum(gw.tolPct)}% with your pipettes and flasks — ${trimNum(used, 0)}% used instead (${trimNum(pick.vol, 1)} mL of LIN-STK → ${jsNum(pick.flask)} mL).');
        }
      }
      if (pick == null) continue;
      final s = mk('lin_lvl_${k + 1}', 'LIN-${k + 1}', 'Linearity Level ${k + 1} (${trimNum(lv)}%)', 'lin', 'lin', pick.flask, [DAComponent(src: stk.id, vol: pick.vol)], 1, false, '');
      setTargets(s);
    }
  }

  if (p.linOn && levelsAsc.isNotEmpty) {
    linActive = levelsAsc;
    designLinearity(levelsAsc);
  }

  // ============================================================ precision
  List<DAComponent> sampleComp(DAStrength s) => api
      ? [DAComponent(weighAnalyte: refId, weighMg: req.testEquivMg)]
      : [DAComponent(matrix: 'sample', strengthId: s.id, matrixMg: sampleMg(s), eqMg: req.testEquivMg)];
  Map<String, double> sampleTargets(DAStrength? s) {
    final t = <String, double>{};
    for (final a in req.actives) {
      t[a.id] = testConc(s, a);
    }
    return t;
  }

  void precision(bool on, bool perStrength, String base, String label, double n, String perId) {
    if (!on) return;
    final List<DAStrength> list = perStrength && !api ? strengths : (valStr != null ? [valStr] : []);
    final baseCode = base == 'mp' ? 'MP' : 'IP';
    for (final s in list) {
      var idx = strengths.indexWhere((x) => x.id == s.id) + 1;
      if (idx == 0) idx = 1;
      final sol = mk(
        '${perId}_${s.id}',
        perStrength && !api ? '$baseCode-$idx' : baseCode,
        api ? '$label (${jsNum(n)} preps)' : '$label — ${s.name} (${jsNum(n)} preps)',
        base,
        base,
        testFlask,
        sampleComp(s),
        n,
        thenDilute,
        '',
      );
      sol.targets = sampleTargets(s);
    }
  }

  precision(p.mpOn, p.mpPerStrength, 'mp', 'Method Precision', p.mpCount, 'mp');
  precision(p.ipOn, p.ipPerStrength, 'ip', 'Intermediate Precision', p.ipCount, 'ip');

  // ============================================================ accuracy / range
  final accAsc = _sorted(p.accLevels);
  final accActive = (p.accOn || p.rangeOn) && accAsc.isNotEmpty;
  final refAct = act(refId) ?? req.actives.first;
  double levelConc(double lv, DAActive a) => (lv / 100) * testConc(valStr, a);
  List<DAComponent> plc(DAStrength? s) => (api || s == null) ? [] : [DAComponent(matrix: 'placebo', strengthId: s.id, matrixMg: placeboMg(s))];
  final rangeLevels = accAsc.length > 1 ? [accAsc.first, accAsc.last] : accAsc;
  List<DAComponent> weighAcc(double lv) => [
        for (final a in req.actives) DAComponent(weighAnalyte: a.id, weighMg: (levelConc(lv, a) * testFlask) / (1000 * _potF(a.potencyPct, a.convFactor, apply)))
      ];

  void designAccStock() {
    final pipes = _pipetteVolumes(gw);
    final vols = pipes.map((x) => x.vol).toList();
    final single = vols.map((v) => jsRound(v * 10).toInt()).toSet();
    final volumetric = pipes.where((x) => !x.grad).map((x) => x.vol).toList();
    List<double>? delivery(double v) {
      final t = jsRound(v * 10).toInt();
      if (single.contains(t)) return [t / 10];
      final vs = volumetric.map((x) => jsRound(x * 10).toInt()).toSet().toList()..sort((x, y) => y - x);
      for (final a in vs) {
        if (single.contains(t - a) && t - a > 0 && a < t) return [a / 10, (t - a) / 10];
      }
      for (final a in vs) {
        for (final b in vs) {
          if (a <= t && b <= t && single.contains(t - a - b) && t - a - b > 0) return [a / 10, b / 10, (t - a - b) / 10];
        }
      }
      return null;
    }

    final lvAllSet = <double>{...(p.accOn ? accAsc : <double>[]), ...(p.rangeOn ? rangeLevels : <double>[])};
    var V100 = 10.0;
    var bestScore = double.infinity;
    for (var t = 20; t <= 500; t++) {
      final v100 = t / 10;
      var miss = 0;
      for (final lv in lvAllSet) {
        final exact = (lv / 100) * v100;
        final r = jsRound(exact * 10) / 10;
        if ((exact - r).abs() > 1e-9 || delivery(r) == null) miss += 1;
      }
      final score = miss * 1000 + (v100 - 10).abs();
      if (score < bestScore - 1e-9) {
        bestScore = score;
        V100 = v100;
      }
    }
    final refTc = testConc(valStr, refAct);
    final stockConcIdeal = (refTc * testFlask) / V100;
    double volFor(double lv) => jsRound(((lv / 100) * V100) * 10) / 10;
    var accSum = 0.0;
    for (final lv in accAsc) {
      accSum = accSum + volFor(lv);
    }
    var rngSum = 0.0;
    for (final lv in rangeLevels) {
      rngSum = rngSum + volFor(lv);
    }
    final accN = p.accOn ? accSum * p.accReps : 0.0;
    final rngN = p.rangeOn ? rngSum * p.rangeCount : 0.0;
    final need = (accN + rngN) * 1.1;
    final flasks = _sorted(gw.flasks);
    double flask = testFlask;
    {
      double? found;
      for (final F in flasks) {
        if (F >= need) {
          found = F;
          break;
        }
      }
      flask = found ?? (flasks.isNotEmpty ? flasks.last : testFlask);
    }
    if (flask > 0 && need > flask) flask = flasks.isNotEmpty ? flasks.last : flask;
    final makeTimes = jsMax([1, (need / flask - 1e-9).ceilToDouble()]);
    final w = <String, double>{};
    for (final a in req.actives) {
      w[a.id] = _r1(((stockConcIdeal * (testConc(valStr, a) / (truthy(refTc) ? refTc : 1))) * flask) / (1000 * _potF(a.potencyPct, a.convFactor, apply)));
    }
    final maxW = jsMax(w.values);
    final mgPerMl = (w[refAct.id] ?? 0) / flask;
    var note = '';
    if (maxW > gw.apiMaxMg) {
      note =
          'Above your maximum weight (${trimNum(gw.apiMaxMg)} mg): ${req.actives.map((a) => '${trimNum(w[a.id]!, 1)} mg ${a.name}').join(', ')} in ${jsNum(flask)} mL${mgPerMl >= 2.5 ? ' (${jsToFixed(mgPerMl, 1)} mg/mL ${refAct.name})' : ''}. ${mgPerMl >= 2.5 ? 'Direct weighing is the better route for this ${jsNum(testFlask)} mL test flask.' : 'Check that it dissolves completely in the diluent.'}';
    }
    if (makeTimes > 1) note += '${note.isNotEmpty ? ' ' : ''}Prepare ${jsNum(makeTimes)} flasks (${jsNum(jsRound(need))} mL needed).';
    final stk = mk('raw_AS-1', 'ACC-STK', 'Accuracy Spiking Stock', 'stock', 'accStock', flask, [for (final a in req.actives) DAComponent(weighAnalyte: a.id, weighMg: w[a.id])], 1, false, note, makeTimes: makeTimes);
    setTargets(stk);
    String splitNote(String code, double v) {
      final parts = delivery(v);
      if (parts == null || parts.length < 2) return '';
      return 'Add ${jsToFixed(v, 1)} mL of $code as ${parts.map((x) => trimNum(x, 1)).join(' mL + ')} mL.';
    }

    if (p.accOn) {
      for (var k = 0; k < accAsc.length; k++) {
        final lv = accAsc[k];
        final v = volFor(lv);
        final s = mk('acc_lvl_${k + 1}', 'ACC-${k + 1}', 'Accuracy ${trimNum(lv)}% (${jsNum(p.accReps)} preps)', 'acc', 'acc', testFlask, [...plc(valStr), DAComponent(src: stk.id, vol: v)], p.accReps, thenDilute, splitNote('ACC-STK', v));
        setTargets(s);
      }
    }
    if (p.rangeOn) {
      for (final lv in rangeLevels) {
        final v = volFor(lv);
        final s = mk('range_${trimNum(lv)}', 'RNG-${trimNum(lv)}', 'Range ${trimNum(lv)}% (${jsNum(p.rangeCount)} preps)', 'range', 'range', testFlask, [...plc(valStr), DAComponent(src: stk.id, vol: v)], p.rangeCount, thenDilute, splitNote('ACC-STK', v));
        setTargets(s);
      }
    }
    notes.add('Accuracy by spiking: ACC-STK sized so the 100 % level is ${jsToFixed(V100, 1)} mL into the ${jsNum(testFlask)} mL test flask.');
    if (maxW > gw.apiMaxMg) warnings.add('Accuracy Spiking Stock (ACC-STK): ${note.split(' Prepare ')[0]}');
  }

  if (accActive && p.accMode == 'weigh') {
    if (p.accOn || p.rangeOn) {
      for (var k = 0; k < accAsc.length; k++) {
        final lv = accAsc[k];
        final s = mk('acc_lvl_${k + 1}', 'ACC-${k + 1}', 'Accuracy ${trimNum(lv)}% (${jsNum(p.accReps)} preps)', 'acc', 'acc', testFlask, [...plc(valStr), ...weighAcc(lv)], p.accReps, thenDilute, '');
        setTargets(s);
      }
    }
    if (p.rangeOn) {
      for (final lv in rangeLevels) {
        mk('range_${trimNum(lv)}', 'RNG-${trimNum(lv)}', 'Range ${trimNum(lv)}% (${jsNum(p.rangeCount)} preps)', 'range', 'range', testFlask, [...plc(valStr), ...weighAcc(lv)], p.rangeCount, thenDilute, '');
      }
    }
  } else if (accActive) {
    designAccStock();
  }

  // corners
  if (accActive && p.accPerStrengthCorners && accAsc.isNotEmpty && !api) {
    var c = 0;
    final lv = accAsc.first;
    for (final s in strengths) {
      if (s.id == req.valStrengthId) continue;
      c += 1;
      final stk = byId('raw_AS-1');
      final comps = <DAComponent>[DAComponent(matrix: 'placebo', strengthId: s.id, matrixMg: placeboMg(s))];
      var note = '';
      if (p.accMode == 'stock' && stk != null) {
        DASolution? accRef;
        for (final x in sols) {
          if (x.id == 'acc_lvl_1') {
            accRef = x;
            break;
          }
        }
        if (accRef == null) {
          for (final x in sols) {
            if (x.role == 'range') {
              accRef = x;
              break;
            }
          }
        }
        double v = 0;
        if (accRef != null) {
          for (final x in accRef.components) {
            if (x.src != null) {
              v = x.vol ?? 0;
              break;
            }
          }
        }
        comps.add(DAComponent(src: stk.id, vol: v));
      } else {
        comps.addAll(weighAcc(lv));
        note = 'Placebo of the ${s.name} strength, spiked to the same API level as the ${trimNum(lv)}% accuracy preparation.';
      }
      final sol = mk('acc_corner_${s.id}', 'ACC-C$c', 'Accuracy Corner — ${s.name} at ${trimNum(lv)}% (${jsNum(p.accReps)} preps)', 'acc', 'acc', testFlask, comps, p.accReps, thenDilute, note);
      setTargets(sol);
    }
  }

  // ============================================================ robustness / filter / stability
  List<DAComponent> testComp() => valStr != null ? sampleComp(valStr) : [];
  if (p.robOn) {
    final n = p.robConditions * jsMax([1, p.robReps]);
    mk('rob_test', 'ROB', 'Robustness (${jsNum(n)} preps)', 'rob', 'rob', testFlask, testComp(), n, thenDilute,
        '${jsNum(p.robConditions)} chromatographic conditions × ${jsNum(jsMax([1, p.robReps]))} prep(s)');
  }
  if (p.filtOn) {
    mk('filt_test', 'FILT', 'Filter Study (${jsNum(p.filtFilters)} filters + centrifuged)', 'filt', 'filt', testFlask, testComp(), p.filtFilters + 1, thenDilute,
        'Test solution filtered through ${jsNum(p.filtFilters)} membrane types + centrifuged un-filtered control');
  }
  if (p.stabOn) {
    mk('stab_test', 'STAB', 'Solution Stability Sample', 'stab', 'stab', testFlask, testComp(), 1, thenDilute, 'Stored at bench / autosampler and injected at 0h, 6h, 12h, 24h, 48h');
  }

  // ============================================================ content uniformity
  if (p.cuOn && !api) {
    for (var k = 0; k < strengths.length; k++) {
      final s = strengths[k];
      final flask = s.cuFlaskMl ?? p.cuFlaskMl;
      final al = s.cuDilAliquot ?? p.cuDilAliquot;
      final df = s.cuDilFlask ?? p.cuDilFlask;
      final stk = mk('cu_s${k + 1}', 'CU-${k + 1}-STK', 'Content Uniformity Stock — ${s.name} (${jsNum(p.cuUnits)} units individual)', 'cu', 'cu', flask, [DAComponent(matrix: 'unit', strengthId: s.id, units: 1)], p.cuUnits, false, '');
      final t = <String, double>{};
      for (final a in req.actives) {
        t[a.id] = ((s.labelClaims[a.id] ?? 0) * 1000) / flask;
      }
      stk.targets = t;
      final d = mk('cu_s${k + 1}_d', 'CU-${k + 1}', 'Content Uniformity — ${s.name} (${jsNum(p.cuUnits)} units individual)', 'cu', 'cu', df, al > 0 ? [DAComponent(src: stk.id, vol: al)] : [], p.cuUnits, false, '');
      d.targets = t.map((kk, v) => MapEntry(kk, al > 0 ? (v * al) / df : v));
    }
  }

  // ============================================================ notes + render layer
  notes.insert(0, 'System suitability standards designed for similarity factor verification.');
  if (linActive.isNotEmpty) notes.insert(1, 'Linearity designed across ${linActive.length} levels (${linActive.map((x) => '${trimNum(x)}%').join(', ')}).');
  if (!p.sstOn) notes.removeAt(0);

  final materials = <DAMaterial>[];
  final needVol = <String, double>{};
  final needUsers = <String, List<String>>{};
  for (final s in sols) {
    for (final c in s.components) {
      if (c.src != null && c.vol != null) {
        needVol[c.src!] = (needVol[c.src!] ?? 0) + c.vol! * s.reps * (truthy(s.makeTimes) ? s.makeTimes : 1);
        final users = needUsers.putIfAbsent(c.src!, () => []);
        if (!users.contains(s.name)) users.add(s.name);
      }
    }
  }
  for (final id in needVol.keys) {
    final src = byId(id);
    if (src == null) continue;
    final vol = needVol[id]!;
    materials.add(DAMaterial(src.name, jsRound(vol * 1000) / 1000, src.finalVolumeMl, vol > src.finalVolumeMl * (truthy(src.makeTimes) ? src.makeTimes : 1) + 1e-9, needUsers[id]!));
  }
  int rank(String name) {
    for (final s in sols) {
      if (s.name == name) return s.order;
    }
    return 9999;
  }

  final idx = List<int>.generate(materials.length, (i) => i);
  idx.sort((a, b) {
    final c = rank(materials[a].name).compareTo(rank(materials[b].name));
    return c != 0 ? c : a.compareTo(b);
  });
  final matSorted = [for (final i in idx) materials[i]];

  final concentrations = <String, Map<String, double>>{};
  for (final s in sols) {
    concentrations[s.id] = concOf(s);
  }

  final bench = [for (final s in sols) benchOf(req, s, sols, apply)];
  return AssayDesignResult(sols, bench, matSorted, warnings, notes, concentrations);
}

String _nameOfAnalyte(AssayDesignRequest req, String id) {
  for (final a in req.actives) {
    if (a.id == id) return a.name;
  }
  for (final i in req.impurities) {
    if (i.id == id) return i.name;
  }
  return id;
}

/// API-style bench instruction ("Accurately weigh 50.0 mg ...") for a solution.
DABenchInstruction benchOf(AssayDesignRequest req, DASolution s, List<DASolution> all, bool apply) {
  final steps = <String>[];
  final V = s.finalVolumeMl;
  final weighs = s.components.where((c) => c.weighAnalyte != null).toList();
  final srcs = s.components.where((c) => c.src != null).toList();
  DAComponent? matrix;
  for (final c in s.components) {
    if (c.matrix != null) {
      matrix = c;
      break;
    }
  }
  var first = true;
  String flaskTxt(bool f) => f ? 'a ${jsNum(V)} mL flask' : 'the same flask';
  if (matrix != null && matrix.matrix == 'placebo') {
    steps.add('Weigh ${jsToFixed(_r1(matrix.matrixMg ?? 0), 1)} mg of placebo powder into ${flaskTxt(first)}.');
    first = false;
  } else if (matrix != null && matrix.matrix == 'sample') {
    steps.add('Weigh sample powder ${jsToFixed(_r1(matrix.matrixMg ?? 0), 1)} mg (≡ ${jsToFixed(matrix.eqMg ?? 0, 1)} mg API) into ${flaskTxt(first)}.');
    first = false;
  } else if (matrix != null && matrix.matrix == 'unit') {
    steps.add('Place ${jsNum(matrix.units ?? 1)} intact unit (tablet/capsule) into ${flaskTxt(first)}.');
    first = false;
  }
  for (final w in weighs) {
    final label = req.impurities.any((i) => i.id == w.weighAnalyte) && weighs.length == 1 && s.role == 'impStock' ? 'Standard' : _nameOfAnalyte(req, w.weighAnalyte ?? '');
    steps.add('Accurately weigh ${jsToFixed(_r1(w.weighMg ?? 0), 1)} mg of $label standard into ${flaskTxt(first)}.');
    first = false;
  }
  for (final c in srcs) {
    DASolution? src;
    for (final x in all) {
      if (x.id == c.src) {
        src = x;
        break;
      }
    }
    steps.add('Pipette ${jsToFixed(c.vol ?? 0, 1)} mL of ${src?.name ?? ''} (${src?.code ?? ''}) into ${flaskTxt(first)}.');
    first = false;
  }
  final dissolve = weighs.isNotEmpty || matrix != null;
  steps.add(dissolve ? 'Dissolve in diluent, make up to ${jsNum(V)} mL with diluent and mix.' : 'Make up to ${jsNum(V)} mL with diluent and mix.');
  if (s.thenDilute && req.testDilutions.isNotEmpty) {
    steps.add('Dilute further exactly as the method test preparation (${req.testDilutions.map((d) => '${jsToFixed(d.aliquotMl, 1)} mL → ${jsNum(d.toVolumeMl)} mL').join(', ')}).');
  }
  if (s.prepNote.isNotEmpty) steps.add('Note: ${s.prepNote}');
  final summary = s.targets.entries.map((e) => '${_nameOfAnalyte(req, e.key)}: ${jsToFixed(e.value, 3)} µg/mL').join(' | ');
  return DABenchInstruction(s.code, s.name, s.group == 'stock' ? 'stock' : s.group, V, s.reps, steps, summary);
}
