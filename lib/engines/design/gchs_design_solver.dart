// Purpose : Residual-solvents (GC-HS) validation design solver: from the design request (solvents, sample / standard
//           preparation, validation parameters, available glassware) to the full list of stocks and solutions to
//           prepare (codes, weights, aliquots, flask volumes, concentrations, material needs, stock volume check).
//           Exact Dart port of gchsDesignSolver.ts (ChemBrain web-client), same numerics, rounding and text.
// Corpus  : test_fixtures/gchs_design_cases.json.gz - 420 captured requests (set 'v2' 300 + 'main' 120) with the real
//           LabQuants API result (`live`) and the output of the TypeScript solver (`ts`).
// Result  : see test/engines/design/gchs_design_solver_test.dart - parity with the TS output is asserted for all 420
//           cases; corpus metrics against `live` (whole-solution / raw-stock identical counts) equal the TS ones.
//
// Pure Dart, no Flutter imports, no packages.

import 'js_compat.dart';

const Map<String, String> _prefix = {
  'stock': 'INT',
  'sst': 'WS',
  'spec': 'SP',
  'loq': 'LQ',
  'lin': 'LN',
  'mp': 'MP',
  'ip': 'IP',
  'acc': 'AC',
  'range': 'RG',
  'rob': 'RB',
  'stab': 'SS',
};
const List<double> _mults = [20, 25, 50, 100, 200, 250, 1000, 10];
const List<double> _indMults = [100, 200, 250, 500, 1000, 50];

double _r1(double x) => jsFixedNum(x, 1);
String _fx(double x, int dp) => jsToFixed(x, dp);
String _numStr(double x) => (x - jsRound(x)).abs() < 1e-9 ? jsNum(jsRound(x)) : jsNum(jsFixedNum(x, 3));
List<double> _parseLevels(String s) => parsePositiveList(s);

// ------------------------------------------------------------------------------------------------ request types

class GchsDilution {
  final double aliquotMl;
  final double toVolumeMl;
  GchsDilution(this.aliquotMl, this.toVolumeMl);
}

class GchsSolventReq {
  final String id;
  final String name;
  final String ichClass;
  final double limitPpm;
  final double purityPct;
  final double? loqPpm;
  final double? lodPpm;
  GchsSolventReq(this.id, this.name, this.ichClass, this.limitPpm, this.purityPct, this.loqPpm, this.lodPpm);
}

class GchsParamsReq {
  late bool sstOn, specOn, specIndiv, specPlacebo, loqOn, linOn, mpOn, mpSpiked, ipOn, ipSpiked, accOn, accLoq, rangeOn, robOn, stabOn;
  late double sstN, sstVials, specBlanks, loqPct, lodRatio, loqVials, lodVials, linReps, mpN, ipN, accReps, rangeN, robConds, robReps;
  late String linLevelsStr, linSrc, accLevelsStr;

  GchsParamsReq.fromJson(Map m) {
    sstOn = jb(m['sstOn']);
    sstN = jd(m['sstN']);
    sstVials = jd(m['sstVials']);
    specOn = jb(m['specOn']);
    specBlanks = jd(m['specBlanks']);
    specIndiv = jb(m['specIndiv']);
    specPlacebo = jb(m['specPlacebo']);
    loqOn = jb(m['loqOn']);
    loqPct = jd(m['loqPct']);
    lodRatio = jd(m['lodRatio']);
    loqVials = jd(m['loqVials']);
    lodVials = jd(m['lodVials']);
    linOn = jb(m['linOn']);
    linLevelsStr = js(m['linLevelsStr']);
    linReps = jd(m['linReps']);
    linSrc = (m['linSrc'] ?? '') as String;
    mpOn = jb(m['mpOn']);
    mpN = jd(m['mpN']);
    mpSpiked = jb(m['mpSpiked']);
    ipOn = jb(m['ipOn']);
    ipN = jd(m['ipN']);
    ipSpiked = jb(m['ipSpiked']);
    accOn = jb(m['accOn']);
    accLevelsStr = js(m['accLevelsStr']);
    accReps = jd(m['accReps']);
    accLoq = jb(m['accLoq']);
    rangeOn = jb(m['rangeOn']);
    rangeN = jd(m['rangeN']);
    robOn = jb(m['robOn']);
    robConds = jd(m['robConds']);
    robReps = jd(m['robReps']);
    stabOn = jb(m['stabOn']);
  }
}

class GchsGlasswareReq {
  final List<double> pipettes;
  final List<double> flasks;
  final double maxFlaskMl;
  final bool allowGrad;
  final double gradMaxMl;
  final double tol;
  final double tolLoq;
  final double solvMin;
  final double solvMax;
  final double? balMin;
  final bool hasBalMin;
  GchsGlasswareReq(this.pipettes, this.flasks, this.maxFlaskMl, this.allowGrad, this.gradMaxMl, this.tol, this.tolLoq, this.solvMin,
      this.solvMax, this.balMin, this.hasBalMin);

  factory GchsGlasswareReq.fromJson(Map m) => GchsGlasswareReq(jdl(m['pipettes']), jdl(m['flasks']), jd(m['maxFlaskMl']), jb(m['allowGrad']),
      jd(m['gradMaxMl']), jd(m['tol']), jd(m['tolLoq']), jd(m['solvMin']), jd(m['solvMax']), jdn(m['balMin']), m.containsKey('balMin'));

  Map<String, dynamic> toJson() => {
        'pipettes': pipettes,
        'flasks': flasks,
        'maxFlaskMl': maxFlaskMl,
        'allowGrad': allowGrad,
        'gradMaxMl': gradMaxMl,
        'tol': tol,
        'tolLoq': tolLoq,
        'solvMin': solvMin,
        'solvMax': solvMax,
        if (hasBalMin) 'balMin': balMin,
      };
}

class GchsSampleReq {
  final double sampleMg;
  final double volumeMl;
  final String mode;
  final double vialMl;
  final double? placeboMg;
  GchsSampleReq(this.sampleMg, this.volumeMl, this.mode, this.vialMl, this.placeboMg);
}

class GchsStdReq {
  final Map<String, double> weights;
  final double flaskMl;
  final List<GchsDilution> dilutions;
  final double vialMl;
  final bool individual;
  final Map<String, double> stockFlaskMl;
  final Map<String, double> aliquotMl;
  final double mixFlaskMl;
  GchsStdReq(this.weights, this.flaskMl, this.dilutions, this.vialMl, this.individual, this.stockFlaskMl, this.aliquotMl, this.mixFlaskMl);
}

class GchsDesignRequest {
  final String productName;
  final String protocolNo;
  final List<GchsSolventReq> solvents;
  final GchsSampleReq sample;
  final GchsStdReq std;
  final GchsParamsReq params;
  final GchsGlasswareReq glassware;
  GchsDesignRequest(this.productName, this.protocolNo, this.solvents, this.sample, this.std, this.params, this.glassware);

  factory GchsDesignRequest.fromJson(Map m) {
    final sm = m['sample'] as Map;
    final sd = m['std'] as Map;
    return GchsDesignRequest(
      (m['productName'] ?? '') as String,
      (m['protocolNo'] ?? '') as String,
      (m['solvents'] as List)
          .map((e) => e as Map)
          .map((s) => GchsSolventReq(js(s['id']), js(s['name']), (s['ichClass'] ?? '') as String, jd(s['limitPpm']), jd(s['purityPct']),
              jdn(s['loqPpm']), jdn(s['lodPpm'])))
          .toList(),
      GchsSampleReq(jd(sm['sampleMg']), jd(sm['volumeMl']), js(sm['mode']), jd(sm['vialMl']), jdn(sm['placeboMg'])),
      GchsStdReq(
        jdm(sd['weights']),
        jd(sd['flaskMl']),
        (sd['dilutions'] as List).map((e) => e as Map).map((d) => GchsDilution(jd(d['aliquotMl']), jd(d['toVolumeMl']))).toList(),
        jd(sd['vialMl']),
        jb(sd['individual']),
        jdm(sd['stockFlaskMl']),
        jdm(sd['aliquotMl']),
        jd(sd['mixFlaskMl']),
      ),
      GchsParamsReq.fromJson(m['params'] as Map),
      GchsGlasswareReq.fromJson(m['glassware'] as Map),
    );
  }
}

// ------------------------------------------------------------------------------------------------ result types

class GchsComponent {
  String? src;
  double? vol;
  String? weigh;
  double? mg;
  String? matrix;
  GchsComponent({this.src, this.vol, this.weigh, this.mg, this.matrix});

  Map<String, dynamic> toJson() => {'src': src, 'vol': vol, 'weigh': weigh, 'mg': mg, 'matrix': matrix};
}

class GchsRawStock {
  String id, code, kind, name;
  Map<String, double> weights;
  double volumeMl;
  bool auto, fixed;
  double makeTimes, reps;
  GchsRawStock(this.id, this.code, this.kind, this.name, this.weights, this.volumeMl, this.auto, this.fixed, this.makeTimes, this.reps);

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'kind': kind,
        'name': name,
        'weights': weights,
        'volumeMl': volumeMl,
        'auto': auto,
        'fixed': fixed,
        'makeTimes': makeTimes,
        'reps': reps,
      };
}

class GchsSolution {
  String id, code, name, group, role;
  double order;
  double finalVolume;
  bool inVial;
  String note;
  List<GchsComponent> components;
  Map<String, double> targets;
  Map<String, double> concentrations;
  double reps, makeTimes, vials, tol;
  bool overTol, locked;
  double? level;
  String? prepNote;
  GchsSolution({
    required this.id,
    required this.code,
    required this.name,
    required this.group,
    required this.role,
    required this.order,
    required this.finalVolume,
    required this.inVial,
    required this.note,
    required this.components,
    required this.targets,
    required this.concentrations,
    required this.reps,
    required this.makeTimes,
    required this.vials,
    required this.tol,
    required this.overTol,
    required this.locked,
    required this.level,
    required this.prepNote,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'group': group,
        'role': role,
        'order': order,
        'finalVolume': finalVolume,
        'inVial': inVial,
        'note': note,
        'components': components.map((c) => c.toJson()).toList(),
        'targets': targets,
        'concentrations': concentrations,
        'reps': reps,
        'makeTimes': makeTimes,
        'vials': vials,
        'tol': tol,
        'overTol': overTol,
        'locked': locked,
        'level': level,
        'prepNote': prepNote,
      };
}

class GchsVolumeCheck {
  String id, code, name;
  double perFlask, flasks, madeMl, takenMl, needMl;
  bool isShort;
  double fixFlasks;
  List<String> users;
  GchsVolumeCheck(this.id, this.code, this.name, this.perFlask, this.flasks, this.madeMl, this.takenMl, this.needMl, this.isShort,
      this.fixFlasks, this.users);

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'perFlask': perFlask,
        'flasks': flasks,
        'madeMl': madeMl,
        'takenMl': takenMl,
        'needMl': needMl,
        'isShort': isShort,
        'fixFlasks': fixFlasks,
        'users': users,
      };
}

class GchsSolventMaterial {
  String solventId, solventName, usage;
  double weighMg, nPreps, totalMg;
  GchsSolventMaterial(this.solventId, this.solventName, this.usage, this.weighMg, this.nPreps, this.totalMg);

  Map<String, dynamic> toJson() => {
        'solventId': solventId,
        'solventName': solventName,
        'usage': usage,
        'weighMg': weighMg,
        'nPreps': nPreps,
        'totalMg': totalMg,
      };
}

class GchsSummary {
  double nSamplePreps, sampleWeightMg, totalSampleG, nPlaceboPreps, totalPlaceboG, totalVials, approxDiluentMl;
  Map<String, double> prepsPerGroup, vialsPerGroup;
  GchsSummary(this.nSamplePreps, this.sampleWeightMg, this.totalSampleG, this.nPlaceboPreps, this.totalPlaceboG, this.totalVials,
      this.approxDiluentMl, this.prepsPerGroup, this.vialsPerGroup);

  Map<String, dynamic> toJson() => {
        'nSamplePreps': nSamplePreps,
        'sampleWeightMg': sampleWeightMg,
        'totalSampleG': totalSampleG,
        'nPlaceboPreps': nPlaceboPreps,
        'totalPlaceboG': totalPlaceboG,
        'totalVials': totalVials,
        'approxDiluentMl': approxDiluentMl,
        'prepsPerGroup': prepsPerGroup,
        'vialsPerGroup': vialsPerGroup,
      };
}

class GchsDesignResult {
  GchsGlasswareReq glassware;
  Map<String, GchsRawStock> rawStocks;
  Map<String, GchsSolution> solutions;
  List<String> notes, warnings;
  List<GchsVolumeCheck> volumeCheck;
  List<GchsSolventMaterial> solventMaterials;
  GchsSummary summary;
  GchsDesignResult(this.glassware, this.rawStocks, this.solutions, this.notes, this.warnings, this.volumeCheck, this.solventMaterials,
      this.summary);

  /// Solutions in the order the sheet lists them (stable by `order`).
  List<GchsSolution> orderedSolutions() => solutions.values.toList();

  /// Same JSON shape as the TS result; NaN / Infinity serialise as null (JSON.stringify semantics).
  Map<String, dynamic> toJson() => _san({
        'glassware': glassware.toJson(),
        'rawStocks': rawStocks.map((k, v) => MapEntry(k, v.toJson())),
        'solutions': solutions.map((k, v) => MapEntry(k, v.toJson())),
        'notes': notes,
        'warnings': warnings,
        'volumeCheck': volumeCheck.map((v) => v.toJson()).toList(),
        'solventMaterials': solventMaterials.map((v) => v.toJson()).toList(),
        'summary': summary.toJson(),
      }) as Map<String, dynamic>;
}

Object? _san(Object? v) {
  if (v is double) return v.isFinite ? v : null;
  if (v is List) return v.map(_san).toList();
  if (v is Map) return v.map((k, x) => MapEntry(k as String, _san(x)));
  return v;
}

// ------------------------------------------------------------------------------------------------ planning

typedef _Stage = (double, double);

class _Plan {
  final List<_Stage> stages;
  final double err;
  _Plan(this.stages, this.err);
}

class _Keyed {
  final _Plan p;
  final List<double> key;
  _Keyed(this.p, this.key);
}

double _cmp(List<double> a, List<double> b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return a[i] - b[i];
  }
  return 0;
}

class _Ctx {
  final GchsDesignRequest req;
  final List<double> P;
  final Set<double> Pv;
  final List<double> F;
  final double V;
  final double maxFlask;
  final Map<String, double> T;
  final Map<String, double> pur;
  final Map<String, String> names;
  final List<String> ids;
  _Ctx(this.req, this.P, this.Pv, this.F, this.V, this.maxFlask, this.T, this.pur, this.names, this.ids);
}

(List<double>, Set<double>) _glassVolumes(GchsGlasswareReq g) {
  final pv = <double>{...g.pipettes.where((x) => x > 0)};
  final all = <double>{...pv};
  if (g.allowGrad) {
    for (var k = 1; k * 0.1 <= g.gradMaxMl + 1e-9; k++) {
      all.add(jsFixedNum(k * 0.1, 1));
    }
  }
  final list = all.toList()..sort((a, b) => a.compareTo(b));
  return (list, pv);
}

/// Single (aliquot, flask) steps giving a dilution factor within tolerance, best first (stable).
List<_Plan> _singleSteps(_Ctx c, double Ft, double tolPct, double V) {
  final out = <_Keyed>[];
  for (final a in c.P) {
    for (final f in c.F) {
      if (a > f) continue;
      final err = (f / a / Ft - 1).abs();
      if (err > tolPct / 100 + 1e-9) continue;
      out.add(_Keyed(_Plan([(a, f)], err), [f > c.maxFlask ? 1 : 0, c.Pv.contains(a) ? 0 : 1, jsRound(err * 1e4), (f - V).abs(), a]));
    }
  }
  final idx = List<int>.generate(out.length, (i) => i);
  idx.sort((x, y) {
    final d = _cmp(out[x].key, out[y].key);
    if (d < 0) return -1;
    if (d > 0) return 1;
    return x - y;
  });
  return idx.map((i) => out[i].p).toList();
}

_Plan? _spikePlan(_Ctx c, double Ft, double tolPct, double V) {
  final tol = tolPct / 100 + 1e-9;
  _Keyed? best;
  void consider(List<_Stage> stages) {
    double r = 1;
    for (final (a, f) in stages) {
      r *= f / a;
    }
    final err = (r / Ft - 1).abs();
    if (err > tol) return;
    final ng = stages.where((s) => !c.Pv.contains(s.$1)).length;
    final over = stages.sublist(0, stages.length - 1).where((s) => s.$2 > c.maxFlask).length;
    final low = stages.length > 1 ? stages.where((s) => s.$1 < 1).length : 0;
    double tf = 0;
    for (final s in stages) {
      tf += s.$2;
    }
    final key = <double>[stages.length.toDouble(), over.toDouble(), low.toDouble(), ng.toDouble(), jsRound(err * 1e4), -stages[0].$1, tf];
    if (best == null || _cmp(key, best!.key) < 0) best = _Keyed(_Plan(stages, err), key);
  }

  for (final a in c.P) {
    if (a <= V) consider([(a, V)]);
  }
  for (final a1 in c.P) {
    for (final f1 in c.F) {
      if (a1 > f1) continue;
      for (final a2 in c.P) {
        if (a2 <= V) consider([(a1, f1), (a2, V)]);
      }
    }
  }
  if (best != null) return best!.p;
  for (final a1 in c.P) {
    for (final f1 in c.F) {
      if (a1 > f1) continue;
      for (final a2 in c.P) {
        for (final f2 in c.F) {
          if (a2 > f2) continue;
          for (final a3 in c.P) {
            if (a3 <= V) consider([(a1, f1), (a2, f2), (a3, V)]);
          }
        }
      }
    }
  }
  return best?.p;
}

_Plan? _freePlan(_Ctx c, double Ft, double tolPct, double V, [int maxStages = 2]) {
  final tol = tolPct / 100 + 1e-9;
  _Keyed? best;
  void consider(List<_Stage> stages) {
    double r = 1;
    for (final (a, f) in stages) {
      r *= f / a;
    }
    final err = (r / Ft - 1).abs();
    if (err > tol) return;
    final fin = stages[stages.length - 1].$2;
    final ng = stages.where((s) => !c.Pv.contains(s.$1)).length;
    final key = <double>[fin > c.maxFlask ? 1 : 0, stages.length.toDouble(), ng.toDouble(), -fin, jsRound(err * 1e4), (fin - V).abs()];
    if (best == null || _cmp(key, best!.key) < 0) best = _Keyed(_Plan(stages, err), key);
  }

  for (final a in c.P) {
    for (final f in c.F) {
      if (a <= f) consider([(a, f)]);
    }
  }
  if (best != null) return best!.p;
  if (maxStages >= 2) {
    for (final a1 in c.P) {
      for (final f1 in c.F) {
        if (a1 > f1) continue;
        for (final a2 in c.P) {
          for (final f2 in c.F) {
            if (a2 <= f2) consider([(a1, f1), (a2, f2)]);
          }
        }
      }
    }
  }
  return best?.p;
}

_Plan? _cappedPlan(_Ctx c, double Ft, double tolPct, double V) {
  final tol = tolPct / 100 + 1e-9;
  final fcap = c.F.where((f) => f <= c.maxFlask).toList();
  if (fcap.isEmpty) return null;
  final top = fcap[fcap.length - 1];
  _Keyed? one;
  for (final a in c.P) {
    for (final f in fcap) {
      if (a > f) continue;
      final err = (f / a / Ft - 1).abs();
      if (err > tol) continue;
      final key = <double>[f, c.Pv.contains(a) ? 0 : 1, jsRound(err * 1e4)];
      if (one == null || _cmp(key, one.key) < 0) one = _Keyed(_Plan([(a, f)], err), key);
    }
  }
  if (one != null) return one.p;
  _Keyed? best;
  for (final a1 in c.P) {
    for (final f1 in c.F) {
      if (a1 > f1) continue;
      for (final a2 in c.P) {
        for (final f2 in fcap) {
          if (a2 > f2) continue;
          final err = ((f1 / a1) * (f2 / a2) / Ft - 1).abs();
          if (err > tol) continue;
          final low = (a1 < 1 ? 1 : 0) + (a2 < 1 ? 1 : 0);
          final ng = (c.Pv.contains(a1) ? 0 : 1) + (c.Pv.contains(a2) ? 0 : 1);
          final key = <double>[f2 == top ? 0 : 1, low.toDouble(), ng.toDouble(), f1 + f2, jsRound(err * 1e4), (f2 - V).abs()];
          if (best == null || _cmp(key, best.key) < 0) best = _Keyed(_Plan([(a1, f1), (a2, f2)], err), key);
        }
      }
    }
  }
  return best?.p;
}

_Plan _closestPlan(_Ctx c, double Ft, double V) {
  var best = _Plan([(c.P.isNotEmpty ? c.P[0] : 1.0, c.F.isNotEmpty ? c.F[0] : V)], double.infinity);
  for (final a in c.P) {
    for (final f in c.F) {
      if (a > f) continue;
      final err = (f / a / Ft - 1).abs();
      if (err < best.err) best = _Plan([(a, f)], err);
    }
  }
  return best;
}

class _PoolEntry {
  final String id;
  final String group;
  final double R;
  final double flask;
  _PoolEntry(this.id, this.group, this.R, this.flask);
}

class _Builder {
  final List<GchsSolution> sols = [];
  final List<GchsRawStock> raws = [];
  double counter = 1;
  final Map<String, double> _groupN = {};
  final List<String> notes = [];
  final List<String> warnings = [];
  final List<_PoolEntry> pool = [];

  String nextCode(String group) {
    _groupN[group] = (_groupN[group] ?? 0) + 1;
    return '${_prefix[group] ?? 'SOL'}-${jsNum(_groupN[group]!)}';
  }

  GchsSolution add({
    String? id,
    required String group,
    required String role,
    required String name,
    required double fv,
    bool inVial = false,
    String? note,
    required List<GchsComponent> components,
    Map<String, double>? targets,
    double? reps,
    double? vials,
    double? tol,
    double? level,
    String? prepNote,
  }) {
    final String sid;
    if (id != null) {
      sid = id;
    } else if (role == 'inter') {
      counter += 1;
      sid = 'sol_inter_${jsNum(counter)}';
    } else {
      counter += 1;
      sid = 'sol_${jsNum(counter)}';
    }
    final s = GchsSolution(
      id: sid,
      code: nextCode(group),
      name: name,
      group: group,
      role: role,
      order: sols.length.toDouble(),
      finalVolume: fv,
      inVial: inVial,
      note: note ?? '',
      components: components,
      targets: targets ?? <String, double>{},
      concentrations: <String, double>{},
      reps: reps ?? 1,
      makeTimes: 1,
      vials: vials ?? 1,
      tol: tol ?? 2,
      overTol: false,
      locked: false,
      level: level,
      prepNote: prepNote,
    );
    sols.add(s);
    return s;
  }
}

GchsComponent _comp(String src, double vol) => GchsComponent(src: src, vol: vol);

class _SpikeSrc {
  final String src;
  final double vol;
  final double tol;
  _SpikeSrc(this.src, this.vol, this.tol);
}

class _PoolHit {
  final String id;
  final double a;
  final double f;
  _PoolHit(this.id, this.a, this.f);
}

// ------------------------------------------------------------------------------------------------ solver

GchsDesignResult solveGchs(GchsDesignRequest req) {
  final g = req.glassware;
  final (P, Pv) = _glassVolumes(g);
  final F = g.flasks.where((x) => x > 0).toList()..sort((a, b) => a.compareTo(b));
  final solvents = req.solvents;
  if (solvents.isEmpty) throw Exception('Add at least one solvent with a name and an ICH limit.');
  if (P.isEmpty || F.isEmpty) throw Exception('Enter at least one pipette and one flask volume.');
  final sm = req.sample;
  final V = sm.volumeMl;
  if (!(V > 0) || !(sm.sampleMg > 0)) throw Exception('Enter the sample weight and the volume it is made up to.');
  final T = <String, double>{};
  final pur = <String, double>{};
  final names = <String, String>{};
  for (final s in solvents) {
    T[s.id] = (s.limitPpm * sm.sampleMg) / 1000 / V;
    pur[s.id] = (s.purityPct > 0 ? s.purityPct : 100) / 100;
    names[s.id] = s.name;
  }
  final c = _Ctx(req, P, Pv, F, V, g.maxFlaskMl, T, pur, names, solvents.map((s) => s.id).toList());
  final p = req.params;
  final B = _Builder();
  final vialStd = req.std.vialMl;
  final transfer = 'transfer ${_fx(vialStd, 1)} mL into a headspace vial and seal';
  final inVialMode = sm.mode == 'vial';
  final sampleNote = inVialMode ? 'prepared in the headspace vial; seal at once' : transfer;

  // ---- validation stock (mix)
  var M = _mults[0];
  var mixF = F[F.length - 1];
  var mixW = <String, double>{};
  Map<String, double> weightsFor(double mult, double flask) {
    final w = <String, double>{};
    for (final id in c.ids) {
      w[id] = _r1((mult * T[id]! * flask) / 1000 / pur[id]!);
    }
    return w;
  }

  bool okW(Map<String, double> w) => w.values.every((x) => x >= g.solvMin - 1e-9 && x <= g.solvMax + 1e-9);
  var found = false;
  for (final m in _mults) {
    for (final f in F) {
      final w = weightsFor(m, f);
      if (okW(w)) {
        M = m;
        mixF = f;
        mixW = w;
        found = true;
        break;
      }
    }
    if (found) break;
  }
  if (!found) {
    M = _mults[0];
    mixF = F[F.length - 1];
    mixW = weightsFor(M, mixF);
  }
  const mixName = 'Mixed solvent stock (validation)';
  final mix = B.add(
    id: 'sol_mix_1',
    group: 'stock',
    role: 'mix',
    name: mixName,
    fv: mixF,
    components: c.ids.map((id) => GchsComponent(weigh: id, mg: mixW[id])).toList(),
    targets: {for (final id in c.ids) id: M * T[id]!},
  );
  B.notes.add('Validation stock: solvents at ${jsNum(M)}× the 100% level weighed into one flask. LOQ/LOD, Linearity and Spikes are prepared from it.');

  double toleranceOf(double? level, bool loq) => loq ? g.tolLoq : g.tol;

  // ---- standards (SST)
  final std = req.std;
  final stdIds = c.ids.where((id) => (std.weights[id] ?? 0) > 0).toList();
  final nd = std.dilutions.length;
  if (p.sstOn) {
    final nStd = jsMax([1, p.sstN]);
    for (var i = 1; i <= nStd; i++) {
      String prevSrc;
      if (std.individual) {
        final comps = <GchsComponent>[];
        for (var k = 0; k < stdIds.length; k++) {
          final id = stdIds[k];
          final rid = 'raw_STDS_${id}_$i';
          B.raws.add(GchsRawStock(rid, 'STD-$i.${k + 1}', 'std', '${names[id]} standard stock${nStd > 1 ? ' $i' : ''}', {id: std.weights[id]!},
              std.stockFlaskMl[id] ?? 100, true, true, 1, 1));
          comps.add(_comp(rid, std.aliquotMl[id] ?? 5));
        }
        final last = nd == 0;
        final mixStd = B.add(
          id: 'sol_stdmix_$i',
          group: 'sst',
          role: 'std',
          name: last ? 'Standard solution $i' : 'Mixed standard stock $i',
          fv: std.mixFlaskMl,
          components: comps,
          vials: last ? p.sstVials : 1,
          note: last ? transfer : '',
        );
        prevSrc = mixStd.id;
      } else {
        final rid = 'raw_STD-$i';
        B.raws.add(GchsRawStock(rid, 'STD-$i', 'std', 'Standard stock solution $i', {for (final id in stdIds) id: std.weights[id]!}, std.flaskMl,
            true, true, 1, 1));
        prevSrc = rid;
        if (nd == 0) {
          B.add(
            id: 'sol_std_$i',
            group: 'sst',
            role: 'std',
            name: 'Standard solution $i',
            fv: std.flaskMl,
            components: [_comp(rid, std.flaskMl)],
            vials: p.sstVials,
            note: transfer,
          );
        }
      }
      for (var j = 0; j < std.dilutions.length; j++) {
        final d = std.dilutions[j];
        final last = j == nd - 1;
        final s = B.add(
          id: 'sol_std_${i}_${j + 1}',
          group: 'sst',
          role: 'std',
          name: last ? 'Standard solution $i' : 'Standard dilution $i.${j + 1}',
          fv: d.toVolumeMl,
          components: [_comp(prevSrc, d.aliquotMl)],
          vials: last ? p.sstVials : 1,
          note: last ? transfer : '',
        );
        prevSrc = s.id;
      }
    }
  }

  // ---- shared intermediates
  String buildChain(String group, List<_Stage> stages) {
    var src = mix.id;
    double R = 1;
    for (final (a, f) in stages.sublist(0, stages.length - 1)) {
      final sol = B.add(
          group: group,
          role: 'inter',
          name: '$mixName — dilution ${_fx(a, 1)} → ${_numStr(f)} mL',
          fv: f,
          components: [_comp(src, a)]);
      R *= f / a;
      B.pool.add(_PoolEntry(sol.id, group, R, f));
      src = sol.id;
    }
    return src;
  }

  _PoolHit? fromPool(String group, double Ft, double tolPct, List<double> finals, bool fixedFinal) {
    _PoolHit? best;
    List<double>? bestKey;
    for (final e in B.pool) {
      if (e.group != group) continue;
      for (final a in c.P) {
        for (final f in finals) {
          if (a > f || a > e.flask) continue;
          final err = ((e.R * f) / a / Ft - 1).abs();
          if (err > tolPct / 100 + 1e-9) continue;
          final key = <double>[fixedFinal ? 0 : f, c.Pv.contains(a) ? 0 : 1, a < 1 ? 1 : 0, jsRound(err * 1e4), -a];
          if (best == null || _cmp(key, bestKey!) < 0) {
            best = _PoolHit(e.id, a, f);
            bestKey = key;
          }
        }
      }
    }
    return best;
  }

  // ---- spike sources (cached by level)
  final spikeCache = <double, _SpikeSrc>{};
  _SpikeSrc spikeSource(double level, String group, bool loq) {
    final hit = spikeCache[level];
    if (hit != null) return hit;
    final tol = toleranceOf(level, loq);
    final Ft = (M * 100) / level;
    var plan = _spikePlan(c, Ft, tol, V);
    final tolUsed = tol;
    if (plan == null) {
      plan = _closestPlan(c, Ft, V);
      B.notes.add('Spike at ${_numStr(level)}%: no pipette / flask combination found — check this solution');
    }
    final pooled = plan.stages.length > 1 ? fromPool(group, Ft, tol, [V], true) : null;
    String src;
    var last = plan.stages[plan.stages.length - 1];
    if (pooled != null) {
      src = pooled.id;
      last = (pooled.a, V);
    } else {
      src = buildChain(group, plan.stages);
    }
    final out = _SpikeSrc(src, last.$1, tolUsed);
    spikeCache[level] = out;
    return out;
  }

  List<GchsComponent> sampleComps(String matrix) => [GchsComponent(mg: matrix == 'placebo' ? (sm.placeboMg ?? sm.sampleMg) : sm.sampleMg, matrix: matrix)];
  GchsSolution spikedSolution(String group, String role, String name, double level, double reps,
      [bool loq = false, double? lvl, String? prepNote]) {
    final sp = spikeSource(level, group, loq);
    final targets = {for (final id in c.ids) id: (T[id]! * level) / 100};
    return B.add(
      group: group,
      role: role,
      name: name,
      fv: V,
      inVial: inVialMode,
      note: sampleNote,
      components: [...sampleComps('sample'), _comp(sp.src, sp.vol)],
      targets: targets,
      reps: reps,
      tol: sp.tol,
      level: lvl,
      prepNote: prepNote,
    );
  }

  // ---- LOQ / LOD levels per solvent
  double loqPctOf(String id) {
    final s = solvents.firstWhere((x) => x.id == id);
    return truthy(s.loqPpm) && s.loqPpm! > 0 ? (s.loqPpm! / s.limitPpm) * 100 : p.loqPct;
  }

  double lodPctOf(String id) {
    final s = solvents.firstWhere((x) => x.id == id);
    return truthy(s.lodPpm) && s.lodPpm! > 0 ? (s.lodPpm! / s.limitPpm) * 100 : loqPctOf(id) * p.lodRatio;
  }

  final loqLevel = jsMax(c.ids.map(loqPctOf));

  // ---- specificity
  if (p.specOn) {
    B.add(
        id: 'sol_blank',
        group: 'spec',
        role: 'blank',
        name: 'Blank (diluent)',
        fv: vialStd,
        inVial: true,
        note: 'diluent only, in a headspace vial',
        components: [],
        vials: p.specBlanks);
    if (p.specPlacebo) {
      B.add(
          id: 'sol_placebo',
          group: 'spec',
          role: 'placebo',
          name: 'Placebo',
          fv: V,
          inVial: inVialMode,
          note: inVialMode ? 'prepared in the headspace vial' : transfer,
          components: sampleComps('placebo'));
    }
    B.add(group: 'spec', role: 'sample', name: 'Sample (unspiked)', fv: V, inVial: inVialMode, note: sampleNote, components: sampleComps('sample'));
    spikedSolution('spec', 'spiked', 'Sample spiked at 100% of each limit', 100, 1);
    if (p.specIndiv) {
      for (var k = 0; k < c.ids.length; k++) {
        final id = c.ids[k];
        var fl = F[F.length - 1];
        var w = _r1((_indMults[0] * T[id]! * fl) / 1000 / pur[id]!);
        var ok = false;
        for (final m in _indMults) {
          for (final f in F) {
            final ww = _r1((m * T[id]! * f) / 1000 / pur[id]!);
            if (ww >= g.solvMin - 1e-9 && ww <= g.solvMax + 1e-9) {
              fl = f;
              w = ww;
              ok = true;
              break;
            }
          }
          if (ok) break;
        }
        final rid = 'raw_IND-${k + 1}';
        B.raws.add(GchsRawStock(rid, 'IND-${k + 1}', 'ind', '${names[id]} stock solution', {id: w}, fl, true, false, 1, 1));
        final rawConc = (w * pur[id]! * 1000) / fl;
        final Ft = rawConc / T[id]!;
        final plan = _cappedPlan(c, Ft, g.tol, V) ?? _freePlan(c, Ft, g.tol, V) ?? _closestPlan(c, Ft, V);
        var src = rid;
        for (final (a, f) in plan.stages.sublist(0, plan.stages.length - 1)) {
          final s = B.add(
              group: 'spec',
              role: 'inter',
              name: '${names[id]} stock solution — dilution ${_fx(a, 1)} → ${_numStr(f)} mL',
              fv: f,
              components: [_comp(src, a)]);
          src = s.id;
        }
        final (la, lf) = plan.stages[plan.stages.length - 1];
        B.add(
          group: 'spec',
          role: 'indiv',
          name: '${names[id]} — individual solution (100%)',
          fv: lf,
          note: transfer,
          components: [_comp(src, la)],
          targets: {id: T[id]!},
          tol: g.tol,
        );
      }
    }
  }

  // ---- LOQ / LOD
  if (p.loqOn) {
    final groups = <String, List<String>>{};
    for (final id in c.ids) {
      final k = '${jsToFixed(loqPctOf(id), 6)}|${jsToFixed(lodPctOf(id), 6)}';
      groups[k] = [...(groups[k] ?? const <String>[]), id];
    }
    final multi = groups.length > 1;
    var gi = 0;
    for (final ids in groups.values) {
      gi++;
      final lq = loqPctOf(ids[0]);
      final ld = lodPctOf(ids[0]);
      final label = multi
          ? 'LOQ solution $gi — for ${ids.map((i) => names[i]).join(', ')} (${_fx(lq, 1)}% of limit)'
          : 'LOQ solution (${_fx(lq, 1)}% of each limit)';
      final lodLabel = multi
          ? 'LOD solution $gi — for ${ids.map((i) => names[i]).join(', ')} (${_fx(ld, 1)}% of limit)'
          : 'LOD solution (${_fx(ld, 1)}% of each limit)';
      final Ft = (M * 100) / lq;
      final plan = _cappedPlan(c, Ft, g.tolLoq, V) ?? _freePlan(c, Ft, g.tolLoq, V) ?? _closestPlan(c, Ft, V);
      var src = mix.id;
      for (final (a, f) in plan.stages.sublist(0, plan.stages.length - 1)) {
        final s = B.add(
            group: 'loq',
            role: 'inter',
            name: '$mixName — dilution ${_fx(a, 1)} → ${_numStr(f)} mL',
            fv: f,
            components: [_comp(src, a)]);
        src = s.id;
      }
      final (la, lf) = plan.stages[plan.stages.length - 1];
      final loq = B.add(
        group: 'loq',
        role: 'loq',
        name: label,
        fv: lf,
        note: transfer,
        components: [_comp(src, la)],
        targets: {for (final i in ids) i: (T[i]! * lq) / 100},
        vials: p.loqVials,
        tol: g.tolLoq,
      );
      final Fl = lq / ld;
      final ss = _singleSteps(c, Fl, g.tolLoq, V);
      final lp = ss.isNotEmpty ? ss[0] : _closestPlan(c, Fl, V);
      B.add(
        group: 'loq',
        role: 'lod',
        name: lodLabel,
        fv: lp.stages[0].$2,
        note: transfer,
        components: [_comp(loq.id, lp.stages[0].$1)],
        targets: {for (final i in ids) i: (T[i]! * ld) / 100},
        vials: p.lodVials,
        tol: g.tolLoq,
      );
    }
  }
  if (c.ids.any((id) => loqPctOf(id) != loqPctOf(c.ids[0])) && p.loqOn) {
    final n = c.ids.map((id) => jsToFixed(loqPctOf(id), 6)).toSet().length;
    B.notes.add('LOQ / LOD: $n LOQ and $n LOD solution(s), because the solvents have different LOQ / LOD (% of limit).');
  }

  // ---- linearity (from the validation stock, free flask)
  GchsSolution levelFree(double level, String group, bool loq, String name, double reps, double vials) {
    final tol = toleranceOf(level, loq);
    final Ft = (M * 100) / level;
    _Plan? plan = _cappedPlan(c, Ft, tol, V);
    if (plan == null) {
      final ss = _singleSteps(c, Ft, tol, V);
      plan = ss.isNotEmpty ? ss[0] : null;
    }
    plan ??= _freePlan(c, Ft, tol, V) ?? _closestPlan(c, Ft, V);
    String src;
    var (la, lf) = plan.stages[plan.stages.length - 1];
    final pooled = plan.stages.length > 1 ? fromPool(group, Ft, tol, c.F.where((f) => f <= c.maxFlask).toList(), false) : null;
    if (pooled != null) {
      src = pooled.id;
      la = pooled.a;
      lf = pooled.f;
    } else {
      src = buildChain(group, plan.stages);
    }
    return B.add(
      group: group,
      role: 'lin',
      name: name,
      fv: lf,
      note: transfer,
      components: [_comp(src, la)],
      targets: {for (final id in c.ids) id: (T[id]! * level) / 100},
      reps: reps,
      vials: vials,
      tol: tol,
      level: level,
    );
  }

  final linLevels = _parseLevels(p.linLevelsStr);
  if (p.linOn) {
    var n = 0;
    if (p.loqOn) levelFree(loqLevel, 'lin', true, 'Linearity level-${++n} (LOQ)', p.linReps, 1);
    for (final lv in linLevels) {
      levelFree(lv, 'lin', false, 'Linearity level-${++n} (${_numStr(lv)}%)', p.linReps, 1);
    }
  }

  // ---- precision, accuracy, range, robustness, stability
  GchsSolution sampleOnly(String group, String name, double reps) =>
      B.add(group: group, role: 'sample', name: name, fv: V, inVial: inVialMode, note: sampleNote, components: sampleComps('sample'), reps: reps);
  if (p.mpOn) {
    if (p.mpSpiked) {
      spikedSolution('mp', 'spiked', 'Method precision — sample spiked at 100%', 100, p.mpN);
    } else {
      sampleOnly('mp', 'Method precision — sample', p.mpN);
    }
  }
  if (p.ipOn) {
    if (p.ipSpiked) {
      spikedSolution('ip', 'spiked', 'Intermediate precision — sample spiked at 100%', 100, p.ipN);
    } else {
      sampleOnly('ip', 'Intermediate precision — sample', p.ipN);
    }
  }
  final accLevels = _parseLevels(p.accLevelsStr);
  if (p.accOn) {
    var n = 0;
    if (p.accLoq && p.loqOn) spikedSolution('acc', 'spiked', 'Accuracy level-${++n} (LOQ)', loqLevel, p.accReps, true, loqLevel);
    for (final lv in accLevels) {
      spikedSolution('acc', 'spiked', 'Accuracy level-${++n} (${_numStr(lv)}%)', lv, p.accReps, false, lv);
    }
  }
  if (p.rangeOn) {
    final lv = accLevels.isNotEmpty ? jsMax(accLevels) : (linLevels.isNotEmpty ? jsMax(linLevels) : 100.0);
    spikedSolution('range', 'spiked', 'Range — ${_numStr(lv)}% level', lv, p.rangeN);
  }
  if (p.robOn) {
    final n = jsMax([1, p.robConds]) * jsMax([1, p.robReps]);
    spikedSolution('rob', 'spiked', 'Robustness — sample spiked at 100%', 100, n, false, null,
        '${jsNum(p.robConds)} conditions × ${jsNum(p.robReps)} rep = ${jsNum(n)} preps');
  }
  if (p.stabOn) spikedSolution('stab', 'spiked', 'Solution stability — sample spiked at 100%', 100, 1);

  return _finalize(c, B, mix, M, mixF);
}

// ------------------------------------------------------------------------------------------------ finalize

GchsDesignResult _finalize(_Ctx c, _Builder B, GchsSolution mix, double M, double mixF) {
  final req = c.req;
  final g = req.glassware;
  final sols = B.sols;
  double nOf(GchsSolution s) => s.reps * s.makeTimes;

  final takenOf = <String, double>{};
  final users = <String, List<String>>{};
  void calcTaken() {
    takenOf.clear();
    users.clear();
    for (final s in sols) {
      for (final cm in s.components) {
        if (cm.src == null || cm.src!.isEmpty || cm.vol == null) continue;
        takenOf[cm.src!] = (takenOf[cm.src!] ?? 0) + cm.vol! * nOf(s);
        users[cm.src!] = [...(users[cm.src!] ?? const <String>[]), '${s.code}: ${_numStr(cm.vol!)} mL × ${jsNum(nOf(s))}'];
      }
    }
  }

  calcTaken();
  for (var i = sols.length - 1; i >= 0; i--) {
    final s = sols[i];
    if (s.id == mix.id) continue;
    final taken = takenOf[s.id] ?? 0;
    if (taken <= 0) continue;
    final need = taken + 0.1 * s.finalVolume;
    if (need > s.finalVolume + 1e-9) {
      s.makeTimes = (need / (0.9 * s.finalVolume)).ceilToDouble();
      calcTaken();
    }
  }
  var mixFlask = mixF;
  final mixTaken = takenOf[mix.id] ?? 0;
  final bigger = g.flasks.where((f) => f >= mixF).toList()..sort((a, b) => a.compareTo(b));
  if (mixTaken + 0.1 * mixFlask > mixFlask + 1e-9) {
    double? fit;
    for (final f in bigger) {
      if (mixTaken + 0.1 * f <= f + 1e-9) {
        fit = f;
        break;
      }
    }
    if (fit != null) {
      mixFlask = fit;
      B.notes.add('${mix.name} flask enlarged to ${_numStr(fit)} mL to satisfy demand.');
    } else {
      mix.makeTimes = ((mixTaken + 0.1 * mixFlask) / (0.9 * mixFlask)).ceilToDouble();
      B.notes.add('${mix.name}: ${_numStr(mixTaken + 0.1 * mixFlask)} mL needed — prepare ${jsNum(mix.makeTimes)} times.');
    }
  }
  if (mixFlask != mixF) {
    mix.finalVolume = mixFlask;
    for (final cm in mix.components) {
      if (cm.weigh != null && cm.weigh!.isNotEmpty && cm.mg != null) cm.mg = _r1((cm.mg! * mixFlask) / mixF);
    }
  }

  // ---- concentrations
  final conc = <String, Map<String, double>>{};
  for (final r in B.raws) {
    final o = <String, double>{};
    for (final e in r.weights.entries) {
      o[e.key] = (e.value * c.pur[e.key]! * 1000) / r.volumeMl;
    }
    conc[r.id] = o;
  }
  for (final s in sols) {
    final o = <String, double>{};
    for (final cm in s.components) {
      if (cm.weigh != null && cm.weigh!.isNotEmpty && cm.mg != null) {
        o[cm.weigh!] = ((cm.mg! * c.pur[cm.weigh!]!) * 1000) / s.finalVolume;
      } else if (cm.src != null && cm.src!.isNotEmpty && cm.vol != null) {
        final sc = conc[cm.src!] ?? const <String, double>{};
        for (final e in sc.entries) {
          o[e.key] = (o[e.key] ?? 0) + (cm.vol! * e.value) / s.finalVolume;
        }
      }
    }
    s.concentrations = o;
    conc[s.id] = o;
    s.overTol = s.targets.entries.any((e) => e.value > 0 && ((o[e.key] ?? 0) / e.value - 1).abs() > s.tol / 100 + 1e-9);
  }
  mix.targets = {for (final id in c.ids) id: M * c.T[id]!};

  // ---- volume check
  final volumeCheck = <GchsVolumeCheck>[];
  ({String code, String name, double per, double mk})? source(String id) {
    for (final r in B.raws) {
      if (r.id == id) return (code: r.code, name: r.name, per: r.volumeMl, mk: r.makeTimes);
    }
    for (final s in sols) {
      if (s.id == id) return (code: s.code, name: s.name, per: s.finalVolume, mk: s.makeTimes);
    }
    return null;
  }

  for (final id in [...B.raws.map((r) => r.id), ...sols.map((s) => s.id)]) {
    final taken = takenOf[id] ?? 0;
    if (taken <= 0) continue;
    final src = source(id)!;
    final need = taken + 0.1 * src.per;
    final made = src.per * src.mk;
    volumeCheck.add(GchsVolumeCheck(id, src.code, src.name, src.per, src.mk, made, taken, need, need > made + 1e-9,
        jsMax([src.mk, (need / (0.9 * src.per)).ceilToDouble()]), users[id] ?? <String>[]));
  }

  // ---- solvent materials
  final materials = <GchsSolventMaterial>[];
  for (final r in B.raws) {
    for (final e in r.weights.entries) {
      materials.add(GchsSolventMaterial(e.key, c.names[e.key]!, '${r.code} ${r.name}', e.value, r.makeTimes, e.value * r.makeTimes));
    }
  }
  for (final s in sols) {
    for (final cm in s.components) {
      if (cm.weigh != null && cm.weigh!.isNotEmpty && cm.mg != null) {
        materials.add(GchsSolventMaterial(cm.weigh!, c.names[cm.weigh!]!, '${s.code} ${s.name}', cm.mg!, s.makeTimes, cm.mg! * s.makeTimes));
      }
    }
  }

  // ---- summary
  final prepsPerGroup = <String, double>{};
  final vialsPerGroup = <String, double>{};
  double nSample = 0;
  double nPlacebo = 0;
  for (final s in sols) {
    prepsPerGroup[s.group] = (prepsPerGroup[s.group] ?? 0) + nOf(s);
    vialsPerGroup[s.group] = (vialsPerGroup[s.group] ?? 0) + s.vials * nOf(s);
    for (final cm in s.components) {
      if (cm.matrix == 'sample') nSample += nOf(s);
      if (cm.matrix == 'placebo') nPlacebo += nOf(s);
    }
  }
  double totalVials = 0;
  for (final v in vialsPerGroup.values) {
    totalVials = totalVials + v;
  }
  double dil1 = 0;
  for (final s in sols) {
    dil1 = dil1 + s.finalVolume * nOf(s);
  }
  double dil2 = 0;
  for (final r in B.raws) {
    dil2 = dil2 + r.volumeMl * r.makeTimes;
  }
  final diluent = dil1 + dil2;
  final placeMg = req.sample.placeboMg ?? req.sample.sampleMg;

  // ---- warnings
  final warnings = [...B.warnings];
  final sampleVial = req.sample.mode == 'vial' ? req.sample.volumeMl : req.sample.vialMl;
  if ((req.std.vialMl - sampleVial).abs() > 1e-9) {
    warnings.add(
        'Headspace vials: standard ${jsToFixed(req.std.vialMl, 1)} mL vs sample ${jsToFixed(sampleVial, 1)} mL per vial — use the same volume in every vial so standard and sample responses are comparable.');
  }

  final rawStocks = <String, GchsRawStock>{};
  for (final r in B.raws) {
    rawStocks[r.id] = r;
  }
  final solutions = <String, GchsSolution>{};
  for (final s in sols) {
    solutions[s.id] = s;
  }

  return GchsDesignResult(
    g,
    rawStocks,
    solutions,
    B.notes,
    warnings,
    volumeCheck,
    materials,
    GchsSummary(nSample, req.sample.sampleMg, (nSample * req.sample.sampleMg) / 1000, nPlacebo, (nPlacebo * placeMg) / 1000, totalVials,
        diluent, prepsPerGroup, vialsPerGroup),
  );
}
