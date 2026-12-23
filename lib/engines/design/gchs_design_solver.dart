// Purpose : Residual-solvents (GC-HS) validation design solver: from the design request (solvents, sample / standard
//           preparation, validation parameters, available glassware) to the full list of stocks and solutions to
//           prepare (codes, weights, aliquots, flask volumes, concentrations, material needs, stock volume check).
//           Started as a port of gchsDesignSolver.ts (ChemBrain web-client); where the captured LabQuants server
//           answers differ, the server's behaviour is followed.
// Corpus  : test_fixtures/gchs_design_cases.json.gz (420 requests) and gchs_design_live.json.gz (systematic and random
//           requests), each with the LabQuants API result (`live`).
// Limits  : NOT a full replica. The server's chain optimiser is not published; _rankedPlan / _lodPlan are sort keys
//           fitted to the captured answers, so many designs still pick other (arithmetically consistent) dilutions.
//           See test/engines/design/gchs_design_solver_test.dart for the measured match counts.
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
const List<double> _mults = [20, 25, 50, 100, 200, 250, 400, 500, 1000, 10];

/// A validation stock stronger than this is weighed as such and first diluted to 20x ("Spiking stock").
const double _maxDirectMult = 100;
const double _spikingMult = 20;
const double _minMixFlaskMl = 25;
const double _minIndFlaskMl = 10;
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

/// LOD from the LOQ solution. The server works from the LOQ concentrations actually obtained: [need] holds, per
/// solvent, LOQ concentration / LOD target. The worst deviation (to 1 %) decides, then a flask of 20 mL or more,
/// then the one nearest 50 mL. Null when nothing is within a factor of 2.5.
_Plan? _lodPlan(_Ctx c, List<double> need) {
  double worst(double r) => jsMax([for (final n in need) (n / r - 1).abs()]);
  _Plan? best;
  List<double>? bestKey;
  for (final a in c.P) {
    for (final f in c.F) {
      if (a > f || f > c.maxFlask) continue;
      final err = worst(f / a);
      final key = <double>[jsRound(err * 100), f < 20 ? 1 : 0, (f - 50).abs(), jsRound(err * 1e4)];
      if (bestKey == null || _cmp(key, bestKey) < 0) {
        bestKey = key;
        best = _Plan([(a, f)], err);
      }
    }
  }
  return best;
}

/// The server's stand-in when nothing fits: 1 mL of the source (the caller adds the warning).
_Plan _fallbackPlan(double flaskMl) => _Plan([(1.0, flaskMl)], double.infinity);
const double _fallbackFlaskMl = 50;

/// Which solution a chain is planned for; each kind ranks candidate chains differently.
enum _Use { spike, lin, indiv, loq }

/// One- or two-step chain ranked the way the captured server results rank them. The server's optimiser is not
/// published: these sort keys are the ones that reproduce most of its captured choices, and they prefer the
/// smallest dilution error (not merely an error inside the tolerance). [V] is set for spikes into the sample
/// flask, where at most V / 2 is added.
_Plan? _rankedPlan(_Ctx c, double Ft, _Use use, double V) {
  final spike = use == _Use.spike;
  final first = <_Stage>[
    for (final a in c.P)
      for (final f in c.F)
        if (a <= f) (a, f)
  ];
  final last = spike
      ? <_Stage>[
          for (final a in c.P)
            if (a <= V / 2 + 1e-9) (a, V)
        ]
      : first.where((s) => s.$2 <= c.maxFlask).toList();
  List<double>? bestKey;
  _Plan? best;
  void consider(_Stage one, _Stage? two) {
    final r1 = one.$2 / one.$1;
    final r2 = two == null ? 1.0 : two.$2 / two.$1;
    final ratio = r1 * r2 / Ft;
    if (!(ratio > 0.4 && ratio < 2.5)) return;
    final err = (ratio - 1).abs();
    final e = jsRound(err * 1e4);
    if ((use == _Use.spike || use == _Use.lin) && bestKey != null && e > bestKey![0]) return;
    final fin = two?.$2 ?? one.$2;
    final finA = two?.$1 ?? one.$1;
    final f1 = one.$2;
    final stages = two == null ? 0.0 : 1.0;
    final ng = (c.Pv.contains(one.$1) ? 0.0 : 1.0) + (two == null || c.Pv.contains(two.$1) ? 0.0 : 1.0);
    final key = use == _Use.loq
        ? <double>[(1 / ratio - 1).abs() > 0.1 + 1e-9 ? 1 : 0, ng, e, fin < 25 ? 1 : 0, finA, f1 < 20 ? 1 : 0, f1 < 50 ? 1 : 0, stages]
        : use == _Use.indiv
        ? <double>[err > 0.03 + 1e-9 ? 1 : 0, ng, fin < 25 ? 1 : 0, finA, f1 < 25 ? 1 : 0, -fin, e, stages]
        : spike
            ? <double>[
            e,
            two == null ? 0 : jsRound((r1 / r2 > 1 ? r1 / r2 : r2 / r1) * 1e6),
            f1 < 25 ? 1 : 0,
            finA,
            one.$1 < 5 ? 1 : 0,
            (f1 - 50).abs(),
            stages,
          ]
        : <double>[e, fin < 20 ? 1 : 0, ng, stages, (fin - 50).abs(), one.$1 < 5 ? 1 : 0, finA != 2 ? 1 : 0, f1 < 20 ? 1 : 0];
    if (bestKey == null || _cmp(key, bestKey!) < 0) {
      bestKey = key;
      best = _Plan(two == null ? [one] : [one, two], err);
    }
  }

  for (final s in last) {
    consider(s, null);
  }
  for (final x in first) {
    for (final y in last) {
      consider(x, y);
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
  final Set<String> unplanned = {}; // ids of solutions prepared with the 1 mL stand-in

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
  final bool failed;
  _SpikeSrc(this.src, this.vol, this.tol, this.failed);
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
  var lowIds = <String>[];
  double weightOf(String id, double mult, double flask) => _r1((mult * T[id]! * flask) / 1000 / pur[id]!);
  Map<String, double> weightsFor(double mult, double flask) => {for (final id in c.ids) id: weightOf(id, mult, flask)};

  bool okW(Map<String, double> w) => w.values.every((x) => x >= g.solvMin - 1e-9 && x <= g.solvMax + 1e-9);
  final mixFlasks = F.any((f) => f >= _minMixFlaskMl) ? F.where((f) => f >= _minMixFlaskMl).toList() : F;
  var found = false;
  for (final m in _mults) {
    for (final f in mixFlasks) {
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
    // Solvents too small to weigh directly go in through their own stock solutions.
    M = _mults[0];
    mixF = mixFlasks.firstWhere((f) => c.ids.any((id) => weightOf(id, M, f) >= g.solvMin - 1e-9), orElse: () => mixFlasks.last);
    mixW = weightsFor(M, mixF);
    lowIds = c.ids.where((id) => mixW[id]! < g.solvMin - 1e-9).toList();
  }
  final lowComps = <GchsComponent>[];
  for (final id in lowIds) {
    final k = c.ids.indexOf(id) + 1;
    final needUg = M * T[id]! * mixF;
    final std5 = c.P.reduce((x, y) => (y - 5).abs() < (x - 5).abs() ? y : x);
    var a = std5;
    var conc = needUg / a / pur[id]!; // ug/mL to be weighed
    var fl = F.firstWhere((f) => conc * f / 1000 >= g.solvMin - 1e-9, orElse: () => -1.0);
    var w = fl > 0 ? _r1(conc * fl / 1000) : 0.0;
    if (fl <= 0) {
      fl = F.last;
      w = g.solvMin;
      conc = w * 1000 / fl;
      final want = needUg / pur[id]! / conc;
      a = c.P.reduce((x, y) => (y - want).abs() < (x - want).abs() - 1e-9 ? y : x);
    }
    final rid = 'raw_IND-$k';
    B.raws.add(GchsRawStock(rid, 'IND-$k', 'ind', '${names[id]} stock solution', {id: w}, fl, true, false, 1, 1));
    lowComps.add(_comp(rid, a));
  }
  final weighed = M > _maxDirectMult;
  final mix = B.add(
    id: 'sol_mix_1',
    group: 'stock',
    role: 'mix',
    name: weighed ? 'Mixed solvent stock (weighed)' : 'Mixed solvent stock (validation)',
    fv: mixF,
    components: [
      for (final id in c.ids)
        if (!lowIds.contains(id)) GchsComponent(weigh: id, mg: mixW[id]),
      ...lowComps,
    ],
    targets: {for (final id in c.ids) id: M * T[id]!},
  );
  var source = mix;
  if (weighed) {
    const toMl = 100.0;
    source = B.add(
      group: 'stock',
      role: 'mix2',
      name: 'Spiking stock (validation)',
      fv: toMl,
      components: [_comp(mix.id, jsFixedNum(toMl * _spikingMult / M, 3))],
      targets: {for (final id in c.ids) id: _spikingMult * T[id]!},
    );
    M = _spikingMult;
  }
  final mixName = source.name;
  // Concentrations really obtained in the spiking source (ug/mL), from the rounded weights and aliquots.
  final sourceConc = <String, double>{};
  for (final id in c.ids) {
    var v = lowIds.contains(id) ? 0.0 : (mixW[id]! * pur[id]! * 1000) / mixF;
    for (final r in B.raws) {
      final held = r.weights[id];
      if (held == null || !lowIds.contains(id)) continue;
      final comp = lowComps.firstWhere((x) => x.src == r.id);
      v = (held * pur[id]! * 1000 / r.volumeMl) * comp.vol! / mixF;
    }
    sourceConc[id] = weighed ? v * source.components[0].vol! / source.finalVolume : v;
  }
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
          ).order = 0; // the server lists an undiluted standard with order 0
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
    var src = source.id;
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

  // Any intermediate already made can serve, whichever study made it.
  _PoolHit? fromPool(double Ft, double tolPct, List<double> finals, bool fixedFinal) {
    _PoolHit? best;
    List<double>? bestKey;
    for (final e in B.pool) {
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
    final found = _rankedPlan(c, Ft, _Use.spike, V);
    final plan = found ?? _fallbackPlan(V);
    final tolUsed = tol;
    final pooled = plan.stages.length > 1 ? fromPool(Ft, tol, [V], true) : null;
    String src;
    var last = plan.stages[plan.stages.length - 1];
    if (pooled != null) {
      src = pooled.id;
      last = (pooled.a, V);
    } else {
      src = buildChain(group, plan.stages);
    }
    final out = _SpikeSrc(src, last.$1, tolUsed, found == null);
    spikeCache[level] = out;
    return out;
  }

  List<GchsComponent> sampleComps(String matrix) => [GchsComponent(mg: matrix == 'placebo' ? (sm.placeboMg ?? sm.sampleMg) : sm.sampleMg, matrix: matrix)];
  GchsSolution spikedSolution(String group, String role, String name, double level, double reps,
      [bool loq = false, double? lvl, String? prepNote]) {
    final sp = spikeSource(level, group, loq);
    final targets = {for (final id in c.ids) id: (T[id]! * level) / 100};
    final out = B.add(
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
    if (sp.failed) B.unplanned.add(out.id);
    return out;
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
        final indFlasks = F.any((f) => f >= _minIndFlaskMl) ? F.where((f) => f >= _minIndFlaskMl).toList() : F;
        double indWeight(double m, double f) => _r1((m * T[id]! * f) / 1000 / pur[id]!);
        var fl = indFlasks.last;
        var w = indWeight(_indMults[0], fl);
        var ok = false;
        for (final m in _indMults) {
          for (final f in indFlasks) {
            final ww = indWeight(m, f);
            if (ww >= g.solvMin - 1e-9 && ww <= g.solvMax + 1e-9) {
              fl = f;
              w = ww;
              ok = true;
              break;
            }
          }
          if (ok) break;
        }
        if (!ok) {
          // Too little to weigh: the smallest weighable mass in the largest flask; too much: the reverse.
          if (w < g.solvMin) {
            w = g.solvMin;
          } else {
            fl = indFlasks.first;
            w = g.solvMax;
          }
        }
        final rid = 'raw_IND-${k + 1}';
        if (!B.raws.any((r) => r.id == rid)) {
          B.raws.add(GchsRawStock(rid, 'IND-${k + 1}', 'ind', '${names[id]} stock solution', {id: w}, fl, true, false, 1, 1));
        }
        final rawConc = (w * pur[id]! * 1000) / fl;
        final Ft = rawConc / T[id]!;
        final found = _rankedPlan(c, Ft, _Use.indiv, V);
        final plan = found ?? _fallbackPlan(_fallbackFlaskMl);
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
        if (found == null) B.unplanned.add(B.sols.last.id);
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
      final found = _rankedPlan(c, Ft, _Use.loq, V);
      final plan = found ?? _fallbackPlan(_fallbackFlaskMl);
      var (la, lf) = plan.stages[plan.stages.length - 1];
      final pooled = plan.stages.length > 1 ? fromPool(Ft, g.tolLoq, c.F.where((f) => f <= c.maxFlask).toList(), false) : null;
      final String src;
      if (pooled != null) {
        src = pooled.id;
        la = pooled.a;
        lf = pooled.f;
      } else {
        src = buildChain('loq', plan.stages);
      }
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
      if (found == null) B.unplanned.add(loq.id);
      final need = [for (final i in ids) (sourceConc[i]! / plan.stages.fold(1.0, (r, s) => r * s.$2 / s.$1)) / ((T[i]! * ld) / 100)];
      final lodFound = _lodPlan(c, need);
      final lp = lodFound ?? _fallbackPlan(_fallbackFlaskMl);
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
      if (lodFound == null) B.unplanned.add(B.sols.last.id);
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
    var plan = _rankedPlan(c, Ft, _Use.lin, V);
    final failed = plan == null;
    plan ??= _fallbackPlan(_fallbackFlaskMl);
    String src;
    var (la, lf) = plan.stages[plan.stages.length - 1];
    final pooled = plan.stages.length > 1 ? fromPool(Ft, tol, c.F.where((f) => f <= c.maxFlask).toList(), false) : null;
    if (pooled != null) {
      src = pooled.id;
      la = pooled.a;
      lf = pooled.f;
    } else {
      src = buildChain(group, plan.stages);
    }
    final out = B.add(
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
    if (failed) B.unplanned.add(out.id);
    return out;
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

  // Volume check, as the server does it: each flask keeps a dead volume of 10 % (at least 1 mL). A short stock /
  // solution is first moved to the smallest larger flask that holds the demand, provided the scaled aliquot can
  // still be pipetted; otherwise it is prepared several times. Repeated until nothing changes.
  double dead(double v) => jsMax([1, 0.1 * v]);
  final flasks = g.flasks.where((f) => f > 0).toList()..sort((a, b) => a.compareTo(b));
  double? fitFlask(double vol, double taken) {
    for (final f in flasks) {
      if (f > vol && taken + dead(f) <= f + 1e-9) return f;
    }
    return null;
  }

  bool pipettable(double v) => c.P.any((a) => (a - v).abs() < 1e-9);
  var changed = true;
  for (var pass = 0; changed && pass < 100; pass++) {
    changed = false;
    for (final r in B.raws) {
      calcTaken();
      final taken = takenOf[r.id] ?? 0;
      if (taken <= 0) continue;
      final need = taken + dead(r.volumeMl) * r.makeTimes;
      if (need <= r.volumeMl * r.makeTimes + 1e-9) continue;
      final fit = r.makeTimes == 1 ? fitFlask(r.volumeMl, taken) : null;
      if (fit != null) {
        r.weights = {for (final e in r.weights.entries) e.key: _r1((e.value * fit) / r.volumeMl)};
        r.volumeMl = fit;
        B.notes.add('${r.name} flask enlarged to ${_numStr(fit)} mL to supply ${_fx(taken, 1)} mL with zero shortfall.');
        changed = true;
        continue;
      }
      final n = (need / r.volumeMl - 1e-9).ceilToDouble();
      if (n > r.makeTimes) {
        r.makeTimes = n;
        B.notes.add('${r.name}: ${_fx(taken, 1)} mL needed from ${_numStr(r.volumeMl)} mL flask — prepare ${jsNum(n)} times.');
        changed = true;
      }
    }
    for (final s in sols) {
      calcTaken();
      final taken = takenOf[s.id] ?? 0;
      if (taken <= 0) continue;
      final need = taken + dead(s.finalVolume) * s.makeTimes;
      if (need <= s.finalVolume * s.makeTimes + 1e-9) continue;
      final fit = s.makeTimes == 1 ? fitFlask(s.finalVolume, taken) : null;
      if (fit != null) {
        final k = fit / s.finalVolume;
        if (s.components.every((cm) => cm.vol == null || pipettable(cm.vol! * k))) {
          for (final cm in s.components) {
            if (cm.vol != null) cm.vol = jsFixedNum(cm.vol! * k, 4);
            if (cm.weigh != null && cm.mg != null) cm.mg = _r1(cm.mg! * k);
          }
          s.finalVolume = fit;
          B.notes.add('${s.name} flask enlarged to ${_numStr(fit)} mL to satisfy demand.');
          changed = true;
          continue;
        }
      }
      final n = (need / s.finalVolume - 1e-9).ceilToDouble();
      if (n > s.makeTimes) {
        s.makeTimes = n;
        B.notes.add('${s.name}: ${_fx(taken, 1)} mL needed — prepare ${jsNum(n)} times.');
        changed = true;
      }
    }
  }
  calcTaken();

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
    final need = taken + dead(src.per) * src.mk;
    final made = src.per * src.mk;
    volumeCheck.add(GchsVolumeCheck(id, src.code, src.name, src.per, src.mk, made, taken, need, need > made + 1e-9,
        jsMax([src.mk, (need / src.per - 1e-9).ceilToDouble()]), users[id] ?? <String>[]));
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

  for (final s in sols) {
    if (B.unplanned.contains(s.id)) {
      warnings.add('${s.name}: no pipette / flask combination found — 1.0 mL of each source used; check this solution.');
    }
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
