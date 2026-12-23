// Purpose : Assay validation design solver (port of LabQuants POST /v1/assay/design): standards chain, placebo,
//           specificity stocks/spiked solutions, linearity, precision, accuracy/range, robustness/filter/stability,
//           content uniformity, stock-volume check, bench instructions.
// Corpus  : live-API captures labquants_capture/corpus/assay_design{,_v2,_example,_more}.json; fixture
//           test_fixtures/assay_design_cases.json.gz. The server is the reference (not the older TypeScript port).
// Result  : partial parity, see the counts asserted in the test. Rules recovered from server behaviour: accuracy
//           spiking volume / flask, linearity stock and level flasks, content-uniformity sizing, warnings. The server's
//           optimisers are private, so the scoring weights below are FITTED to captures, not exact.
//           Not ported: the server's re-design of linearity levels when content uniformity needs a wider range.
//
// Pure Dart. Operand order of every float expression mirrors the TypeScript source.

import 'dart:math' as math;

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

List<double> _sorted(Iterable<double> v) => (v.toList()..sort((a, b) => a.compareTo(b)));

/// Cost of one linearity level pick (fitted). [kind]: 0 volumetric, 1 graduated, 2 two pipettes.
double _linPickCost(double v, double flask, double err, int kind) {
  final l = math.log(v / 5);
  return -0.25 * (v - 5).abs() / 5 +
      0.1 * math.max(0, -l) +
      1.465 * math.max(0, l) -
      0.233 * l * l +
      0.345 / v +
      78.18 * err -
      (err > 1e-6 ? 0.604 : 0.0) +
      (kind == 1 ? 1.791 : 0.0) +
      (kind == 2 ? 4.006 : 0.0) -
      2.24 * math.log(flask / 10) +
      3.138 * flask / 100 +
      (v < 1 ? 0.809 : 0.0) +
      (v != v.roundToDouble() ? 0.094 : 0.0) +
      (v / flask < 0.02 ? 0.2 : 0.0) -
      (v / flask > 0.3 ? 0.03 : 0.0) +
      0.025 * v;
}

/// Volume of accuracy spiking stock that gives the 100 % level. Candidates go up to twice the largest
/// pipette; the score over volume, pipette kinds and roundness is fitted to server captures.
double _accVolume(DAGlassware gw, List<double> levels) {
  bool allowed(int t) => !truthy(gw.minPipetteMl) || t / 10 >= gw.minPipetteMl!;
  final vol = <int>{for (final v in gw.pipettes) if (v > 0) jsRound(v * 10).toInt()}.where(allowed).toSet();
  final grad = <int>{if (gw.allowGrad) for (var t = 1; t <= jsRound(gw.gradMaxMl * 10).toInt(); t++) if (allowed(t)) t};
  final single = {...vol, ...grad};
  final two = <int>{for (final a in vol) for (final b in single) a + b};
  final three = <int>{for (final a in vol) for (final t in two) a + t};
  var top = 0;
  for (final v in vol) {
    if (v > top) top = v;
  }
  if (top == 0) top = 100;
  final mx = 2 * top / 10;
  final cands = _sorted(<double>{
    for (var t = 10; t <= 1000; t++)
      if (t / 10 <= mx + 1e-9) t / 10,
    for (final t in {...single, ...two})
      for (final l in levels)
        if (l > 0 && t * 10 / l >= 1 - 1e-9 && t * 10 / l <= mx + 1e-9) t * 10 / l,
  });
  final n = levels.length;
  var best = 10.0;
  var bestScore = double.infinity;
  for (final V in cands) {
    final cnt = [0, 0, 0, 0];
    var logSum = 0.0, minV = 1e9, sum = 0.0;
    var inexact = 0, inVol = 0;
    for (final l in levels) {
      final exact = l * V / 100;
      final t = (exact * 10 + 0.5 + 1e-7).floor();
      if ((exact * 10 - t).abs() > 1e-6) inexact++;
      final v = t / 10;
      if (vol.contains(t)) {
        inVol++;
      } else if (grad.contains(t)) {
        cnt[0]++;
      } else if (two.contains(t)) {
        cnt[1]++;
      } else if (three.contains(t)) {
        cnt[2]++;
      } else {
        cnt[3]++;
      }
      logSum += math.log(math.max(v, 0.1));
      minV = math.min(minV, v);
      sum += v;
    }
    final score = -5.028 * V / 10 -
        2.811 * math.log(V) -
        1.879 / V +
        13.262 * V / top +
        2.087 * math.max(0, V - 10) / 10 -
        2.8 * math.max(0, 10 - V) / 10 -
        3.257 * cnt[0] / n -
        2.428 * cnt[1] / n +
        1.168 * cnt[2] / n +
        0.5 * cnt[3] / n +
        0.5 * cnt[0] +
        1.522 * cnt[1] +
        5.244 * cnt[2] +
        13.084 * cnt[3] -
        0.909 * logSum / n -
        0.4 * math.log(math.max(minV, 0.1)) -
        2.078 * minV / 10 +
        5.075 * sum / n / 10 +
        19.39 * inexact +
        0.438 * inexact / n +
        347.6 * ((V * 2) != (V * 2).roundToDouble() ? 1 : 0) +
        0.085 * (vol.contains(jsRound(V * 10).toInt()) ? 1 : 0) -
        0.683 * (grad.contains(jsRound(V * 10).toInt()) ? 1 : 0) -
        3.212 * inVol / n;
    if (score < bestScore - 1e-9) {
      bestScore = score;
      best = V;
    }
  }
  return best;
}

class _Cu {
  _Cu(this.s, this.flask, this.al, this.df, this.ratio, this.sized);
  final DAStrength s;
  final double flask;
  final double al;
  final double df;
  final double ratio; // injected concentration / assay test concentration
  final bool sized;
}

/// Content-uniformity sizing: (flask, aliquot or 0, dilution flask, ratio). Closest to 100 % of the test
/// concentration, then a stock flask of at least the entered size, then an aliquot near 5 mL.
(double, double, double, double)? _designCu(DAGlassware gw, double entered, double labelMg, double cn) {
  final pip = _sorted(gw.pipettes.where((v) => v > 0));
  final all = _sorted(gw.flasks.where((v) => v > 0));
  final fl = all.where((x) => x <= gw.maxFlaskMl).toList();
  (double, double, double, double)? best;
  List<double>? bestKey;
  void offer(double f, double v, double d) {
    final r = (labelMg * 1000 / f) * (v > 0 ? v / d : 1) / cn;
    final err = (r - 1).abs();
    final key = [jsRound(err * 10000), f < entered ? entered - f : 0.0, v > 0 ? (v - 5).abs() : 0.0, v > 0 ? 1.0 : 0.0, err];
    if (bestKey != null) {
      var i = 0;
      while (i < key.length - 1 && key[i] == bestKey![i]) {
        i++;
      }
      if (key[i] >= bestKey![i]) return;
    }
    bestKey = key;
    best = (f, v, d, r);
  }

  for (final f in fl.isNotEmpty ? fl : all.take(1)) {
    offer(f, 0, 0);
    for (final d in fl) {
      for (final v in pip) {
        if (v < d) offer(f, v, d);
      }
    }
  }
  return best;
}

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

  if (req.actives.isEmpty) {
    return AssayDesignResult([], [], [], ['Enter at least one active ingredient name.'], [], {});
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

  final withConc = <String>{};
  void setTargets(DASolution s) {
    s.targets = concOf(s);
    withConc.add(s.id);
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
  // Standard weights outside the balance window (server: once per active).
  void stdWeightWarnings() {
    for (final a in req.actives) {
      final w = req.stdWeights[a.id] ?? 0;
      if (w > gw.apiMaxMg) {
        warnings.add('Standard: ${jsToFixed(w, 1)} mg ${a.name} is above your maximum weight (${trimNum(gw.apiMaxMg)} mg).');
      } else if (w > 0 && w < gw.apiMinMg) {
        warnings.add('Standard: ${jsToFixed(w, 1)} mg ${a.name} is below your minimum weight (${jsToFixed(gw.apiMinMg, 1)} mg).');
      }
    }
  }

  double impConcTarget(DAImpurity imp) {
    final a = act(imp.ofActiveId) ?? req.actives.first;
    return (p.specSpikePct / 100) * testConc(valStr, a);
  }

  final impStockIds = <String>[];
  if (p.specOn) {
    if (p.specPlacebo && !api && valStr != null) {
      final s = mk('spec_placebo', 'PLACEBO', 'Placebo Blank ($valName)', 'spec', 'placebo', testFlask, [DAComponent(matrix: 'placebo', strengthId: valStr.id, matrixMg: placeboMg(valStr))], 1, thenDilute, '');
      s.targets = {};
      withConc.add(s.id);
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
      if (w < gw.impMinMg - 1e-9) {
        warnings.add('${imp.name} stock: ${jsToFixed(w, 1)} mg is below your minimum weight (${trimNum(gw.impMinMg)} mg) even in ${jsNum(flask)} mL — prepare a stronger stock and dilute it.');
      } else if (w > gw.impMaxMg + 1e-9) {
        warnings.add('${imp.name} stock: ${jsToFixed(w, 1)} mg is above your maximum weight (${trimNum(gw.impMaxMg)} mg).');
      }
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
    final allFlasks = _sorted(gw.flasks);
    final refA = act(refId) ?? req.actives.first;
    final cn = nominalInjected(refA);
    final tol = gw.tolPct / 100;
    final minPip = truthy(gw.minPipetteMl) ? gw.minPipetteMl! : 0.0;

    // Single pipettes (volumetric = 0, graduated = 1) and two volumetric pipettes combined (2).
    final single = [for (final pp in pipes) if (pp.vol >= minPip) pp];
    final kinds = <double, int>{for (final pp in single) pp.vol: pp.grad ? 1 : 0};
    final vol = [for (final pp in single) if (!pp.grad) pp.vol];
    for (final a in vol) {
      for (final b in vol) {
        kinds.putIfAbsent(jsRound((a + b) * 1000) / 1000, () => 2);
      }
    }

    Map<String, double> weightsFor(double k, double F) => {
          for (final a in req.actives) a.id: _r1(((testConc(valStr, a) * testDilFactor * k) * F) / (1000 * _potF(a.potencyPct, a.convFactor, apply))),
        };
    double concFor(Map<String, double> w, double F) => (w[refA.id]! * _potF(refA.potencyPct, refA.convFactor, apply) * 1000) / F;

    // Stock flask (server rule): smallest that holds the aliquots (+10 %) with every weight above the minimum.
    double stockFlask(double k, double used) {
      final big = [for (final F in allFlasks) if (F >= 1.1 * used - 1e-9) F];
      for (final F in big) {
        if (jsMin(weightsFor(k, F).values) >= gw.apiMinMg - 0.05) return F;
      }
      return big.isNotEmpty ? big.first : (allFlasks.isNotEmpty ? allFlasks.last : 100.0);
    }

    // Fitted to the server: k = stock strength / test strength; every level picks (pipette, flask).
    const kList = [10.0, 5.0, 20.0, 25.0, 4.0, 8.0, 40.0, 50.0, 100.0, 2.0, 1.0];
    ({double k, double flask, List<_Pick?> picks})? best;
    for (var pass = 0; pass < 2 && best == null; pass++) {
      var bestScore = double.infinity;
      for (var ki = 0; ki < 7; ki++) {
        final k = kList[ki];
        final conc = k * cn;
        // Cheapest (volume, flask) per level and level flask.
        final perLevel = <Map<double, (double, _Pick)>>[];
        final usable = <double>{};
        for (final lv in levels) {
          final tgt = cn * lv / 100;
          final m = <double, (double, _Pick)>{};
          for (final F in flasks) {
            for (final e in kinds.entries) {
              final v = e.key;
              if (v >= F) continue;
              final err = ((conc * v) / F - tgt).abs() / tgt;
              if (!(err <= tol + 1e-12)) continue;
              final cost = _linPickCost(v, F, err, e.value);
              final cur = m[F];
              if (cur == null || cost < cur.$1 - 1e-9 || (cost < cur.$1 + 1e-9 && v < cur.$2.vol)) m[F] = (cost, _Pick(v, F, err, e.value == 1));
            }
          }
          usable.addAll(m.keys);
          perLevel.add(m);
        }
        if (pass == 0 && perLevel.any((m) => m.isEmpty)) continue;
        // Best set of at most four level flasks.
        final us = _sorted(usable);
        final maxSize = levels.length < 4 ? levels.length : 4;
        final subset = <double>[];
        void visit(int from) {
          if (subset.isNotEmpty) {
            var total = 0.0;
            var used = 0.0;
            final picks = <_Pick?>[];
            final distinct = <double>{};
            var ok = true;
            for (final m in perLevel) {
              (double, _Pick)? pick;
              for (final F in subset) {
                final c = m[F];
                if (c != null && (pick == null || c.$1 < pick.$1)) pick = c;
              }
              if (pick == null) {
                if (m.isNotEmpty || pass == 0) {
                  ok = false;
                  break;
                }
                total += 10000;
                picks.add(null);
                continue;
              }
              total += pick.$1;
              used += pick.$2.vol;
              distinct.add(pick.$2.flask);
              picks.add(pick.$2);
            }
            if (ok) {
              final F = stockFlask(k, used);
              var sumF = 0.0;
              for (final x in distinct) {
                sumF += x;
              }
              final score = total +
                  0.584 * distinct.length -
                  0.749 * sumF / 100 +
                  0.148 * math.log(F) +
                  0.078 * F / 100 +
                  2.5 * ki -
                  (ki != 0 ? 1.0 : 0.0);
              if (score < bestScore - 1e-9) {
                bestScore = score;
                best = (k: k, flask: F, picks: picks);
              }
            }
          }
          if (subset.length == maxSize) return;
          for (var i = from; i < us.length; i++) {
            subset.add(us[i]);
            visit(i + 1);
            subset.removeLast();
          }
        }

        visit(0);
      }
    }
    final chosen = best ?? (k: 10.0, flask: flasks.isNotEmpty ? flasks.last : 100.0, picks: List<_Pick?>.filled(levels.length, null));
    final F0 = chosen.flask;
    final w = weightsFor(chosen.k, F0);
    final conc = concFor(w, F0);

    final over = w.values.any((x) => x > gw.apiMaxMg);
    final under = [for (final a in req.actives) if (w[a.id]! < gw.apiMinMg) a];
    var note = '';
    if (over) {
      note = 'Above your maximum weight (${trimNum(gw.apiMaxMg)} mg): ${req.actives.where((a) => w[a.id]! > gw.apiMaxMg).map((a) => '${jsToFixed(w[a.id]!, 1)} mg ${a.name}').join(', ')} in ${jsNum(F0)} mL. Check that it dissolves completely in the diluent.';
    } else if (under.isNotEmpty) {
      note = 'Below your minimum weight: ${under.map((a) => '${jsToFixed(w[a.id]!, 1)} mg ${a.name}').join(', ')}.';
    }
    final stk = mk('raw_LS-1', 'LIN-STK', 'Linearity Stock', 'stock', 'linStock', F0, [for (final a in req.actives) DAComponent(weighAnalyte: a.id, weighMg: w[a.id])], 1, false, note);
    setTargets(stk);
    final missWarnings = <String>[];
    for (var k = 0; k < levels.length; k++) {
      final lv = levels[k];
      var pick = chosen.picks[k];
      if (pick == null) {
        final tgt = cn * (lv / 100);
        _Pick? nb;
        for (final F in flasks) {
          for (final pp in pipes) {
            if (pp.vol >= F) continue;
            final err = ((conc * pp.vol) / F - tgt).abs() / tgt;
            if (nb == null || err < nb.err - 1e-12) nb = _Pick(pp.vol, F, err, pp.grad);
          }
        }
        pick = nb;
        if (pick != null) {
          final used = ((conc * pick.vol) / pick.flask / cn) * 100;
          missWarnings.add('Linearity ${trimNum(lv, 0)}%: cannot be made within ${trimNum(gw.tolPct)}% with your pipettes and flasks — ${trimNum(used, 0)}% used instead (${jsToFixed(pick.vol, 1)} mL of LIN-STK → ${jsNum(pick.flask)} mL).');
        }
      }
      if (pick == null) continue;
      final s = mk('lin_lvl_${k + 1}', 'LIN-${k + 1}', 'Linearity Level ${k + 1} (${trimNum(lv)}%)', 'lin', 'lin', pick.flask, [DAComponent(src: stk.id, vol: pick.vol)], 1, false, '');
      setTargets(s);
    }
    if (note.isNotEmpty) warnings.add('Linearity Stock (LIN-STK): $note');
    warnings.addAll(missWarnings);
  }

  // Content-uniformity sizing is decided first: its warnings lead the list.
  final cu = <_Cu>[];
  if (p.cuOn && !api && strengths.isNotEmpty) {
    final refA = act(refId);
    final cn = refA == null ? 0.0 : nominalInjected(refA);
    final lo = levelsAsc.isEmpty ? 0.0 : levelsAsc.first;
    final hi = levelsAsc.isEmpty ? 0.0 : levelsAsc.last;
    for (final s in strengths) {
      final flask = s.cuFlaskMl ?? p.cuFlaskMl;
      final al = s.cuDilAliquot ?? p.cuDilAliquot;
      final df = s.cuDilFlask ?? p.cuDilFlask;
      final lab = or(s.labelClaims[refId], 0);
      double ratioOf(double f, double v, double d) => cn > 0 ? (lab * 1000 / f) * (v > 0 ? v / d : 1) / cn : 1;
      var c = _Cu(s, flask, al > 0 ? al : 0, df, ratioOf(flask, al, df), false);
      final inside = levelsAsc.isEmpty || (70 * c.ratio >= lo - 1e-6 && 130 * c.ratio <= hi + 1e-6);
      if (!inside && cn > 0 && lab > 0) {
        final d = _designCu(gw, flask, lab, cn);
        if (d != null && (d.$4 - 1).abs() < (c.ratio - 1).abs() - 1e-9) c = _Cu(s, d.$1, d.$2, d.$3, d.$4, true);
      }
      cu.add(c);
    }
    if (levelsAsc.isNotEmpty) {
      final range = '${trimNum(lo)}–${trimNum(hi)}%';
      final sized = [
        for (final c in cu)
          if (c.sized)
            '${c.s.name}: one unit → ${jsNum(c.flask)} mL${c.al > 0 ? ', then ${jsToFixed(c.al, 1)} mL → ${jsNum(c.df)} mL' : ''} (${jsNum(jsRound(c.ratio * 100))}% of test)'
      ];
      if (sized.isNotEmpty) {
        warnings.add('Content uniformity: the preparation as entered would put units at 70–130% of claim outside the $range range that linearity validates, so the designer has set it per strength — ${sized.join('; ')}. One unit of a higher strength is far more concentrated than the assay test preparation, so strengths cannot share one CU dilution.');
      }
    }
  }

  // Linearity is widened to cover content-uniformity units that sizing could not bring inside the range.
  // (The server also re-spaces the inner levels in most such cases; that part is not ported.)
  var linDesigned = levelsAsc;
  if (p.linOn && levelsAsc.isNotEmpty) {
    final lo = levelsAsc.first;
    final hi = levelsAsc.last;
    final out = [for (final c in cu) if (70 * c.ratio < lo - 1e-6 || 130 * c.ratio > hi + 1e-6) c];
    if (out.isNotEmpty) {
      var newLo = lo;
      var newHi = hi;
      for (final c in out) {
        newLo = math.min(newLo, jsRound(70 * c.ratio));
        newHi = math.max(newHi, jsRound(130 * c.ratio));
      }
      linDesigned = _sorted(<double>{...levelsAsc, newLo, newHi});
      final names = out.map((c) => '${c.s.name} (${jsNum(jsRound(70 * c.ratio))}–${jsNum(jsRound(130 * c.ratio))}%)').join(', ');
      warnings.add('Linearity extended to ${trimNum(newLo)}–${trimNum(newHi)}% so it covers content uniformity units at 70–130% of claim for $names. No flask and pipette combination in your glassware settings could bring those preparations far enough inside the entered range.');
    }
  }

  stdWeightWarnings();
  if (p.linOn && linDesigned.isNotEmpty) {
    linActive = linDesigned;
    designLinearity(linDesigned);
  }

  if (cu.isNotEmpty && levelsAsc.isNotEmpty) {
    final lo = linDesigned.first;
    final hi = linDesigned.last;
    var allInside = true;
    for (final c in cu) {
      if (70 * c.ratio >= lo - 1e-6 && 130 * c.ratio <= hi + 1e-6) continue;
      allInside = false;
      if (!p.linOn) {
        warnings.add('Content uniformity — ${c.s.name}: injected at ${jsNum(jsRound(c.ratio * 100))}% of the assay test concentration, so units at 70–130% of claim fall outside ${trimNum(lo)}–${trimNum(hi)}%, and linearity is switched off so the range cannot be widened to cover them.');
      }
    }
    if (allInside && p.linOn && !cu.any((c) => c.sized)) notes.add('Content uniformity preparations keep units at 70–130% of claim inside the ${trimNum(lo)}–${trimNum(hi)}% range covered by linearity.');
  }
  final cuNotes = List<String>.of(notes);
  notes.clear();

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
    final lvAll = <double>{...(p.accOn ? accAsc : <double>[]), ...(p.rangeOn ? rangeLevels : <double>[])}.toList();
    final V100 = _accVolume(gw, lvAll);
    final refTc = testConc(valStr, refAct);
    final stockConcIdeal = (refTc * testFlask) / V100;

    // Deliveries are in 0.1 mL steps: single pipette, or two / three volumetric ones.
    final single = pipes.map((x) => jsRound(x.vol * 10).toInt()).toSet();
    final volumetric = pipes.where((x) => !x.grad).map((x) => jsRound(x.vol * 10).toInt()).toSet().toList()..sort((x, y) => y - x);
    List<double>? delivery(double v) {
      final t = jsRound(v * 10).toInt();
      if (single.contains(t)) return [t / 10];
      for (final a in volumetric) {
        if (a < t && single.contains(t - a)) return [a / 10, (t - a) / 10];
      }
      for (final a in volumetric) {
        for (final b in volumetric) {
          if (a + b < t && single.contains(t - a - b)) return [a / 10, b / 10, (t - a - b) / 10];
        }
      }
      return null;
    }

    double volFor(double lv) => jsRound(((lv / 100) * V100) * 10 + 1e-7) / 10;
    final inexact = lvAll.any((lv) => ((lv / 100) * V100 - volFor(lv)).abs() > 1e-6 || delivery(volFor(lv)) == null);
    if (inexact) warnings.add('Accuracy stock: the spiking volumes cannot all be delivered exactly with your pipettes — nearest volumes used; check the accuracy concentrations.');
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
    // Flask and number of flasks: least total volume, each extra flask costing 5 mL.
    var flask = testFlask;
    var makeTimes = 1.0;
    var bestCost = double.infinity;
    for (final F in _sorted(gw.flasks.where((x) => x > 0))) {
      final n = jsMax([1, (need / F - 1e-9).ceilToDouble()]);
      final cost = (F + 5) * n;
      if (cost < bestCost - 1e-9) {
        bestCost = cost;
        flask = F;
        makeTimes = n;
      }
    }
    final w = <String, double>{};
    for (final a in req.actives) {
      w[a.id] = _r1(((stockConcIdeal * (testConc(valStr, a) / (truthy(refTc) ? refTc : 1))) * flask) / (1000 * _potF(a.potencyPct, a.convFactor, apply)));
    }
    final maxW = jsMax(w.values);
    final under = [for (final a in req.actives) if (w[a.id]! < gw.apiMinMg) a];
    final mgPerMl = stockConcIdeal / 1000;
    var note = '';
    if (maxW > gw.apiMaxMg) {
      note =
          'Above your maximum weight (${trimNum(gw.apiMaxMg)} mg): ${req.actives.where((a) => w[a.id]! > gw.apiMaxMg).map((a) => '${jsToFixed(w[a.id]!, 1)} mg ${a.name}').join(', ')} in ${jsNum(flask)} mL${mgPerMl >= 2.5 ? ' (${jsToFixed(mgPerMl, 1)} mg/mL ${refAct.name})' : ''}. ${mgPerMl >= 2.5 ? 'Direct weighing is the better route for this ${jsNum(testFlask)} mL test flask.' : 'Check that it dissolves completely in the diluent.'}';
    } else if (under.isNotEmpty) {
      note = 'Below your minimum weight: ${under.map((a) => '${jsToFixed(w[a.id]!, 1)} mg ${a.name}').join(', ')} — use a larger flask or direct weighing.';
    }
    final weightNote = note;
    final flaskNote = makeTimes > 1 ? 'Prepare ${jsNum(makeTimes)} flasks (${jsNum(jsRound(need))} mL needed).' : '';
    if (flaskNote.isNotEmpty) note += '${note.isNotEmpty ? ' ' : ''}$flaskNote';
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
    for (final t in [weightNote, flaskNote]) {
      if (t.isNotEmpty) warnings.add('Accuracy Spiking Stock (ACC-STK): $t');
    }
  }

  if (accActive && p.accMode == 'weigh') {
    if (p.accOn || p.rangeOn) {
      for (var k = 0; k < accAsc.length; k++) {
        final lv = accAsc[k];
        final s = mk('acc_lvl_${k + 1}', 'ACC-${k + 1}', 'Accuracy ${trimNum(lv)}% (${jsNum(p.accReps)} preps)', 'acc', 'acc', testFlask, [...plc(valStr), ...weighAcc(lv)], p.accReps, thenDilute, '');
        setTargets(s);
        for (final c in s.components) {
          final x = c.weighMg;
          if (c.weighAnalyte != null && x != null && x > 0 && x < gw.apiMinMg) {
            warnings.add('Accuracy ${trimNum(lv)}%: ${jsToFixed(x, 2)} mg ${_nameOfAnalyte(req, c.weighAnalyte!)} is below your minimum weight (${jsToFixed(gw.apiMinMg, 1)} mg) — consider accuracy by spiking from a stock.');
          }
        }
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
    final added = <String>[];
    for (final s in strengths) {
      if (s.id == req.valStrengthId) continue;
      c += 1;
      final lv = valStr != null && claimRef(s) > claimRef(valStr) ? accAsc.last : accAsc.first;
      added.add('${s.name} at ${trimNum(lv)}%');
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
        final wanted = lv == accAsc.last ? ['acc_lvl_${accAsc.length}', 'range_${trimNum(lv)}'] : ['acc_lvl_1', 'range_${trimNum(lv)}'];
        for (final id in wanted.reversed) {
          accRef = byId(id) ?? accRef;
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
    if (added.isNotEmpty) {
      final at = notes.indexWhere((n) => n.startsWith('Accuracy by spiking'));
      notes.insert(at < 0 ? notes.length : at, "Recovery corners added: ${added.join(', ')}, using each strength's own placebo weight.");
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
  for (var k = 0; k < cu.length; k++) {
    final c = cu[k];
    final s = c.s;
    final dil = c.al > 0;
    final code = cu.length > 1 ? 'CU-${k + 1}' : 'CU';
    final note = 'Injected at ${jsNum(jsRound(c.ratio * 100))}% of the assay test concentration.${c.sized ? ' ${dil ? 'Dilution' : 'Flask'} sized by the designer to land inside the validated range.' : ''}';
    final stk = mk('cu_s${k + 1}', dil ? '$code-STK' : code, 'Content Uniformity ${dil ? 'Stock ' : ''}— ${s.name} (${jsNum(p.cuUnits)} units individual)', 'cu', 'cu', c.flask,
        [DAComponent(matrix: 'unit', strengthId: s.id, units: 1)], p.cuUnits, false, dil ? '' : note);
    final t = <String, double>{};
    for (final a in req.actives) {
      t[a.id] = ((s.labelClaims[a.id] ?? 0) * 1000) / c.flask;
    }
    stk.targets = t;
    withConc.add(stk.id);
    if (!dil) continue;
    final d = mk('cu_s${k + 1}_d', code, 'Content Uniformity — ${s.name} (${jsNum(p.cuUnits)} units individual)', 'cu', 'cu', c.df, [DAComponent(src: stk.id, vol: c.al)], p.cuUnits, false, note);
    d.targets = {for (final e in t.entries) e.key: (e.value * c.al) / c.df};
    withConc.add(d.id);
  }

  // ============================================================ notes + render layer
  notes.insert(0, 'System suitability standards designed for similarity factor verification.');
  if (linActive.isNotEmpty) notes.insert(1, 'Linearity designed across ${linActive.length} levels (${linActive.map((x) => '${trimNum(x)}%').join(', ')}).');
  notes.addAll(cuNotes);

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
    final have = src.finalVolumeMl * (truthy(src.makeTimes) ? src.makeTimes : 1);
    materials.add(DAMaterial(src.name, vol, have, vol > have + 1e-9, needUsers[id]!));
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
  for (final m in matSorted.where((m) => m.isShortfall)) {
    warnings.add('Volume Shortfall: ${m.name} needs ${jsToFixed(m.totalVolumeNeeded, 1)} mL but flask provides ${jsNum(m.flaskVolume)} mL.');
  }

  final concentrations = <String, Map<String, double>>{};
  for (final s in sols) {
    if (withConc.contains(s.id)) concentrations[s.id] = s.role == 'cu' ? s.targets : concOf(s);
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
    steps.add('Weigh ${jsToFixed(matrix.matrixMg ?? 0, 1)} mg of placebo powder into ${flaskTxt(first)}.');
    first = false;
  } else if (matrix != null && matrix.matrix == 'sample') {
    steps.add('Weigh sample powder ${jsToFixed(matrix.matrixMg ?? 0, 1)} mg (≡ ${jsToFixed(matrix.eqMg ?? 0, 1)} mg API) into ${flaskTxt(first)}.');
    first = false;
  } else if (matrix != null && matrix.matrix == 'unit') {
    steps.add('Place ${jsNum(matrix.units ?? 1)} intact unit (tablet/capsule) into ${flaskTxt(first)}.');
    first = false;
  }
  for (final w in weighs) {
    final label = req.impurities.any((i) => i.id == w.weighAnalyte) && weighs.length == 1 && s.role == 'impStock' ? 'Standard' : _nameOfAnalyte(req, w.weighAnalyte ?? '');
    steps.add('Accurately weigh ${jsToFixed(w.weighMg ?? 0, 1)} mg of $label standard into ${flaskTxt(first)}.');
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
  String activeName(String id) => req.actives.where((a) => a.id == id).map((a) => a.name).firstOrNull ?? id;
  final summary = s.targets.entries.map((e) => '${activeName(e.key)}: ${jsToFixed(e.value, 3)} µg/mL').join(' | ');
  return DABenchInstruction(s.code, s.name, s.group == 'stock' ? 'stock' : s.group, V, s.reps, steps, summary);
}
