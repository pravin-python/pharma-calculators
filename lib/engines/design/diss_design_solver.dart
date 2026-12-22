// Purpose : Dissolution validation design solver - full preparation design (standard stocks / dilutions, placebo,
//           linearity stock + levels, method / intermediate precision vessels, accuracy & range (weigh or spike from
//           stock), robustness / filter / stability vessels, stock volume check, material requirements, placebo /
//           unit counts and vessel / run / medium totals). Exact port of the TypeScript reference
//           (ChemBrain ... MethodValidationProtocol/dissolution/design/dissDesignSolver.ts), which reproduces the
//           LabQuants `/v1/diss/design` response shape 1:1.
// Corpus  : test_fixtures/diss_design_cases.json.gz - 201 cases {set, request, live (LabQuants API), ts (TS port output)};
//           'main' = 120 captured cases + the live example (121), 'v2' = 80 extra cases.
// Result  : parity Dart vs TS output = 201/201 cases (tolerance 1e-9); on the 121 'main' cases the "cases fully
//           identical vs live" metric (cmp.js) equals the TS port's count (see test/engines/design/diss_design_solver_test.dart).
//
// Pure Dart, no Flutter imports, no packages. JS semantics (Math.round, toFixed, String(number), `||`, stable sort,
// Map insertion order) are reproduced through js_compat.dart.

import 'js_compat.dart';

// ------------------------------------------------------------------------------------------------ JSON helpers

Object? _j(double? x) => (x == null || !x.isFinite) ? null : x;
Map<String, Object?> _mj(Map<String, double> m) => <String, Object?>{for (final e in m.entries) e.key: _j(e.value)};

/// Number as the original prints it inside sentences (no trailing zeros): String(+x.toFixed(3)).
String _num(num x) => jsFixedStr(x, 3);

/// `${x}` for a JS number.
String _s(num x) => jsNum(x);

/// r1 = Math.round(x*10 + 1e-9) / 10
double _r1(double x) => jsRound(x * 10 + 1e-9) / 10;

// ------------------------------------------------------------------------------------------------ request

class DissGlassware {
  final List<double> pipettes;
  final List<double> flasks;
  final double maxFlaskMl;
  final bool allowGrad;
  final double gradMaxMl;
  final double tol;
  final double apiMin;
  final double apiMax;
  final double? balMin;
  final double? minPipetteMl;
  DissGlassware({
    required this.pipettes,
    required this.flasks,
    required this.maxFlaskMl,
    required this.allowGrad,
    required this.gradMaxMl,
    required this.tol,
    required this.apiMin,
    required this.apiMax,
    this.balMin,
    this.minPipetteMl,
  });
  factory DissGlassware.fromJson(Map j) => DissGlassware(
        pipettes: jdl(j['pipettes']),
        flasks: jdl(j['flasks']),
        maxFlaskMl: jd(j['maxFlaskMl']),
        allowGrad: jb(j['allowGrad']),
        gradMaxMl: jd(j['gradMaxMl']),
        tol: jd(j['tol']),
        apiMin: jd(j['apiMin']),
        apiMax: jd(j['apiMax']),
        balMin: jdn(j['balMin']),
        minPipetteMl: jdn(j['minPipetteMl']),
      );
  Map<String, Object?> toJson() => <String, Object?>{
        'pipettes': pipettes.map(_j).toList(),
        'flasks': flasks.map(_j).toList(),
        'maxFlaskMl': _j(maxFlaskMl),
        'allowGrad': allowGrad,
        'gradMaxMl': _j(gradMaxMl),
        'tol': _j(tol),
        'apiMin': _j(apiMin),
        'apiMax': _j(apiMax),
        'balMin': _j(balMin),
        'minPipetteMl': _j(minPipetteMl),
      };
}

class DissActive {
  final String id;
  final String name;
  final double potencyPct;
  final double convFactor;
  DissActive({required this.id, required this.name, required this.potencyPct, required this.convFactor});
  factory DissActive.fromJson(Map j) => DissActive(id: js(j['id']), name: js(j['name']), potencyPct: jd(j['potencyPct']), convFactor: jd(j['convFactor']));
}

class DissStrengthIn {
  final String id;
  final String name;
  final double avgWtMg;
  final double? placeboMg;
  final Map<String, double> labelClaim;
  final double? dilA;
  final double? dilV;
  DissStrengthIn({required this.id, required this.name, required this.avgWtMg, this.placeboMg, required this.labelClaim, this.dilA, this.dilV});
  factory DissStrengthIn.fromJson(Map j) => DissStrengthIn(
        id: js(j['id']),
        name: js(j['name']),
        avgWtMg: jd(j['avgWtMg']),
        placeboMg: jdn(j['placeboMg']),
        labelClaim: jdm(j['labelClaim']),
        dilA: jdn(j['dilA']),
        dilV: jdn(j['dilV']),
      );
}

class DissParamsIn {
  final bool sstOn;
  final double sstN;
  final bool specOn;
  final bool linOn;
  final String linLevelsStr;
  final String linSrc;
  final bool mpOn;
  final double mpN;
  final bool mpPerStr;
  final bool ipOn;
  final double ipN;
  final bool ipPerStr;
  final bool accOn;
  final String accLevelsStr;
  final double accReps;
  final String accMode;
  final bool rangeOn;
  final double rangeN;
  final bool robOn;
  final double robDConds;
  final double robDUnits;
  final double robHConds;
  final double robHUnits;
  final bool filtOn;
  final double filtFilters;
  final double filtUnits;
  final bool stabOn;
  final bool applyPotency;
  DissParamsIn.fromJson(Map j)
      : sstOn = jb(j['sstOn']),
        sstN = jd(j['sstN']),
        specOn = jb(j['specOn']),
        linOn = jb(j['linOn']),
        linLevelsStr = (j['linLevelsStr'] ?? '') as String,
        linSrc = (j['linSrc'] ?? '') as String,
        mpOn = jb(j['mpOn']),
        mpN = jd(j['mpN']),
        mpPerStr = jb(j['mpPerStr']),
        ipOn = jb(j['ipOn']),
        ipN = jd(j['ipN']),
        ipPerStr = jb(j['ipPerStr']),
        accOn = jb(j['accOn']),
        accLevelsStr = (j['accLevelsStr'] ?? '') as String,
        accReps = jd(j['accReps']),
        accMode = (j['accMode'] ?? '') as String,
        rangeOn = jb(j['rangeOn']),
        rangeN = jd(j['rangeN']),
        robOn = jb(j['robOn']),
        robDConds = jd(j['robDConds']),
        robDUnits = jd(j['robDUnits']),
        robHConds = jd(j['robHConds']),
        robHUnits = jd(j['robHUnits']),
        filtOn = jb(j['filtOn']),
        filtFilters = jd(j['filtFilters']),
        filtUnits = jd(j['filtUnits']),
        stabOn = jb(j['stabOn']),
        applyPotency = jb(j['applyPotency']);
}

class DissInfo {
  final String medium;
  final double mediumVolumeMl;
  final String apparatus;
  final double rpm;
  final double timeMin;
  final double qPct;
  final double withdrawMl;
  final double vesselsPerBath;
  DissInfo.fromJson(Map j)
      : medium = (j['medium'] ?? '') as String,
        mediumVolumeMl = jd(j['mediumVolumeMl']),
        apparatus = (j['apparatus'] ?? '') as String,
        rpm = jd(j['rpm']),
        timeMin = jd(j['timeMin']),
        qPct = jd(j['qPct']),
        withdrawMl = jd(j['withdrawMl']),
        vesselsPerBath = jd(j['vesselsPerBath']);
}

class DissStdDilution {
  final double aliquotMl;
  final double toVolumeMl;
  DissStdDilution(this.aliquotMl, this.toVolumeMl);
}

class DissStdIn {
  final Map<String, double> weights;
  final double flaskMl;
  final List<DissStdDilution> dilutions;
  DissStdIn.fromJson(Map j)
      : weights = jdm(j['weights']),
        flaskMl = jd(j['flaskMl']),
        dilutions = ((j['dilutions'] ?? const []) as List).map((d) => DissStdDilution(jd((d as Map)['aliquotMl']), jd(d['toVolumeMl']))).toList();
}

class DissDesignRequest {
  final String productName;
  final String protocolNo;
  final List<DissActive> actives;
  final List<DissStrengthIn> strengths;
  final String valStrengthId;
  final DissInfo diss;
  final DissStdIn std;
  final DissParamsIn params;
  final DissGlassware glassware;
  DissDesignRequest({
    required this.productName,
    required this.protocolNo,
    required this.actives,
    required this.strengths,
    required this.valStrengthId,
    required this.diss,
    required this.std,
    required this.params,
    required this.glassware,
  });
  factory DissDesignRequest.fromJson(Map j) => DissDesignRequest(
        productName: (j['productName'] ?? '') as String,
        protocolNo: (j['protocolNo'] ?? '') as String,
        actives: (j['actives'] as List).map((e) => DissActive.fromJson(e as Map)).toList(),
        strengths: (j['strengths'] as List).map((e) => DissStrengthIn.fromJson(e as Map)).toList(),
        valStrengthId: js(j['valStrengthId']),
        diss: DissInfo.fromJson(j['diss'] as Map),
        std: DissStdIn.fromJson(j['std'] as Map),
        params: DissParamsIn.fromJson(j['params'] as Map),
        glassware: DissGlassware.fromJson(j['glassware'] as Map),
      );
}

class DissOverrides {
  /// Linearity stock flask (mL).
  final double? linStockVolumeMl;

  /// Linearity stock concentration as a multiple of the 100 % level.
  final double? linStockFactor;

  /// Accuracy stock flask (mL).
  final double? accStockVolumeMl;

  /// Accuracy stock: pipette volume (mL) that equals 100 % of the validation strength.
  final double? accPipette100Ml;
  const DissOverrides({this.linStockVolumeMl, this.linStockFactor, this.accStockVolumeMl, this.accPipette100Ml});
}

// ------------------------------------------------------------------------------------------------ result

class DissComponent {
  final String? src;
  final double? vol;
  final String? pipette;
  final String? weigh;
  final double? mg;
  final String? matrix;
  final String? strengthId;
  final double? units;
  DissComponent({this.src, this.vol, this.pipette, this.weigh, this.mg, this.matrix, this.strengthId, this.units});
  Map<String, Object?> toJson() => <String, Object?>{
        'src': src,
        'vol': _j(vol),
        'pipette': pipette,
        'weigh': weigh,
        'mg': _j(mg),
        'matrix': matrix,
        'strengthId': strengthId,
        'units': _j(units),
      };
}

class DissSolution {
  final String id;
  final String code;
  final String name;
  final String group;
  final String role;
  final int order;
  final double finalVolume;
  final bool vessel;
  final double dilutionFactor;
  final String note;
  final List<DissComponent> components;
  final Map<String, double> targets;
  final Map<String, double> concentrations;
  final double reps;
  final double makeTimes;
  final double tol;
  final bool overTol;
  final bool locked;
  final double? level;
  final String? prepNote;
  DissSolution({
    required this.id,
    required this.code,
    required this.name,
    required this.group,
    required this.role,
    required this.order,
    required this.finalVolume,
    required this.vessel,
    required this.dilutionFactor,
    required this.note,
    required this.components,
    required this.targets,
    required this.concentrations,
    required this.reps,
    required this.makeTimes,
    required this.tol,
    required this.overTol,
    required this.locked,
    required this.level,
    required this.prepNote,
  });
  Map<String, Object?> toJson() => <String, Object?>{
        'makeTimes': _j(makeTimes),
        'overTol': overTol,
        'id': id,
        'code': code,
        'name': name,
        'group': group,
        'role': role,
        'finalVolume': _j(finalVolume),
        'vessel': vessel,
        'dilutionFactor': _j(dilutionFactor),
        'note': note,
        'components': components.map((c) => c.toJson()).toList(),
        'targets': _mj(targets),
        'concentrations': _mj(concentrations),
        'reps': _j(reps),
        'locked': locked,
        'level': _j(level),
        'prepNote': prepNote,
        'order': order,
        'tol': _j(tol),
      };
}

class DissRawStock {
  final String id;
  final String code;
  final String kind;
  final String name;
  final Map<String, double> weights;
  final double volumeMl;
  final bool auto;
  final bool fixed;
  final double makeTimes;
  final double reps;
  DissRawStock({
    required this.id,
    required this.code,
    required this.kind,
    required this.name,
    required this.weights,
    required this.volumeMl,
    required this.auto,
    required this.fixed,
    required this.makeTimes,
    required this.reps,
  });
  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'code': code,
        'kind': kind,
        'name': name,
        'weights': _mj(weights),
        'volumeMl': _j(volumeMl),
        'auto': auto,
        'fixed': fixed,
        'makeTimes': _j(makeTimes),
        'reps': _j(reps),
      };
}

class DissVolumeCheck {
  final String id;
  final String code;
  final String name;
  final double perFlask;
  final double flasks;
  final double madeMl;
  final double takenMl;
  final double needMl;
  final bool isShort;
  final double fixFlasks;
  final List<String> users;
  DissVolumeCheck({
    required this.id,
    required this.code,
    required this.name,
    required this.perFlask,
    required this.flasks,
    required this.madeMl,
    required this.takenMl,
    required this.needMl,
    required this.isShort,
    required this.fixFlasks,
    required this.users,
  });
  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'code': code,
        'name': name,
        'perFlask': _j(perFlask),
        'flasks': _j(flasks),
        'madeMl': _j(madeMl),
        'takenMl': _j(takenMl),
        'needMl': _j(needMl),
        'isShort': isShort,
        'fixFlasks': _j(fixFlasks),
        'users': users,
      };
}

class DissStdMaterial {
  final String activeId;
  final String activeName;
  final String usage;
  final double? weighMg;
  final double nPreps;
  final double totalMg;
  DissStdMaterial({required this.activeId, required this.activeName, required this.usage, required this.weighMg, required this.nPreps, required this.totalMg});
  Map<String, Object?> toJson() => <String, Object?>{
        'activeId': activeId,
        'activeName': activeName,
        'usage': usage,
        'weighMg': _j(weighMg),
        'nPreps': _j(nPreps),
        'totalMg': _j(totalMg),
      };
}

class DissUnitsPlacebo {
  final String strengthId;
  final String strengthName;
  final double unitsCount;
  final double placeboVessels;
  final double totalPlaceboMg;
  DissUnitsPlacebo({required this.strengthId, required this.strengthName, required this.unitsCount, required this.placeboVessels, required this.totalPlaceboMg});
  Map<String, Object?> toJson() => <String, Object?>{
        'strengthId': strengthId,
        'strengthName': strengthName,
        'unitsCount': _j(unitsCount),
        'placeboVessels': _j(placeboVessels),
        'totalPlaceboMg': _j(totalPlaceboMg),
      };
}

class DissSummary {
  final double totalVessels;
  final double totalRuns;
  final double vesselsPerBath;
  final double mediumLitres;
  final double mediumPrepLitres;
  final Map<String, double> vesselsPerGroup;
  final Map<String, double> flasksPerGroup;
  DissSummary({
    required this.totalVessels,
    required this.totalRuns,
    required this.vesselsPerBath,
    required this.mediumLitres,
    required this.mediumPrepLitres,
    required this.vesselsPerGroup,
    required this.flasksPerGroup,
  });
  Map<String, Object?> toJson() => <String, Object?>{
        'totalVessels': _j(totalVessels),
        'totalRuns': _j(totalRuns),
        'vesselsPerBath': _j(vesselsPerBath),
        'mediumLitres': _j(mediumLitres),
        'mediumPrepLitres': _j(mediumPrepLitres),
        'vesselsPerGroup': _mj(vesselsPerGroup),
        'flasksPerGroup': _mj(flasksPerGroup),
      };
}

class DissDesignResult {
  final DissGlassware glassware;
  final Map<String, DissRawStock> rawStocks;
  final Map<String, DissSolution> solutions;
  final List<String> notes;
  final List<String> warnings;
  final List<DissVolumeCheck> volumeCheck;
  final List<DissStdMaterial> standardMaterials;
  final List<DissUnitsPlacebo> unitsPlacebo;
  final DissSummary summary;
  DissDesignResult({
    required this.glassware,
    required this.rawStocks,
    required this.solutions,
    required this.notes,
    required this.warnings,
    required this.volumeCheck,
    required this.standardMaterials,
    required this.unitsPlacebo,
    required this.summary,
  });
  Map<String, Object?> toJson() => <String, Object?>{
        'glassware': glassware.toJson(),
        'rawStocks': <String, Object?>{for (final e in rawStocks.entries) e.key: e.value.toJson()},
        'solutions': <String, Object?>{for (final e in solutions.entries) e.key: e.value.toJson()},
        'notes': notes,
        'warnings': warnings,
        'volumeCheck': volumeCheck.map((v) => v.toJson()).toList(),
        'standardMaterials': standardMaterials.map((v) => v.toJson()).toList(),
        'unitsPlacebo': unitsPlacebo.map((v) => v.toJson()).toList(),
        'summary': summary.toJson(),
      };
}

// ------------------------------------------------------------------------------------------------ helpers

/// JS `parseLevels` (split on , ; whitespace, Number(), keep finite > 0).
List<double> parseLevels(String s) => parsePositiveList(s);

/// Sum of pipette combinations / graduated pipette: classify how a volume can be measured
/// (0 = volumetric, 1 = graduated, 2 = two pipettes). Insertion order preserved.
Map<double, int> _volumeOptions(DissGlassware g) {
  final out = <double, int>{};
  final vol = g.pipettes.where((v) => v > 0).toList();
  for (final v in vol) {
    out[jsFixedNum(v, 3)] = 0;
  }
  if (g.allowGrad) {
    final n = jsRound(g.gradMaxMl * 10);
    for (double k = 1; k <= n; k++) {
      final v = jsFixedNum(k / 10, 3);
      if (!out.containsKey(v)) out[v] = 1;
    }
  }
  for (final a in vol) {
    for (final b in vol) {
      final v = jsFixedNum(a + b, 3);
      if (!out.containsKey(v)) out[v] = 2;
    }
  }
  return out;
}

/// "3 mL + 2 mL" when the aliquot needs two volumetric pipettes; null when one pipette (or the graduated one) does it.
String? _pipetteLabel(double v, DissGlassware g) {
  final t = _volumeOptions(g)[jsFixedNum(v, 3)];
  if (t != 2) return null;
  final vol = List<double>.of(g.pipettes)..sort((a, b) => b.compareTo(a));
  for (final a in vol) {
    final b = jsFixedNum(v - a, 3);
    if (b > 0 && a >= b && vol.any((x) => (x - b).abs() < 1e-9)) return '${_num(a)} mL + ${_num(b)} mL';
  }
  return null;
}

class _LOpt {
  final double f;
  final double v;
  final int t;
  final double err;
  _LOpt(this.f, this.v, this.t, this.err);
}

class _Try {
  final Map<String, double> w;
  final List<_LOpt?> picks;
  final bool ok;
  _Try(this.w, this.picks, this.ok);
}

class _User {
  final String label;
  final double vol;
  final double times;
  _User(this.label, this.vol, this.times);
}

class _AccItem {
  final String code;
  final String name;
  final String group;
  final DissStrengthIn s;
  final double level;
  final double reps;
  _AccItem(this.code, this.name, this.group, this.s, this.level, this.reps);
}

/// First element minimal under (t, err[, -F]) - equals JS stable `sort(...)[0]`.
_LOpt? _best(Iterable<_LOpt> os, bool useF) {
  _LOpt? best;
  for (final x in os) {
    if (best == null) {
      best = x;
      continue;
    }
    final c = x.t - best.t;
    bool better;
    if (c != 0) {
      better = c < 0;
    } else {
      final e = x.err - best.err;
      if (e != 0 && !e.isNaN) {
        better = e < 0;
      } else if (useF) {
        final fcmp = best.f - x.f;
        better = fcmp != 0 && !fcmp.isNaN && fcmp < 0;
      } else {
        better = false;
      }
    }
    if (better) best = x;
  }
  return best;
}

// ------------------------------------------------------------------------------------------------ solver

DissDesignResult solveDissDesign(DissDesignRequest req, {DissOverrides overrides = const DissOverrides()}) {
  final p = req.params;
  final g = req.glassware;
  final dis = req.diss;
  final act = req.actives;
  final eff = <String, double>{};
  for (final a in act) {
    eff[a.id] = (p.applyPotency ? a.potencyPct / 100 : 1.0) * or(a.convFactor, 1);
  }
  final med = dis.mediumVolumeMl;
  final strengths = req.strengths;
  DissStrengthIn val = strengths.first;
  for (final s in strengths) {
    if (s.id == req.valStrengthId) {
      val = s;
      break;
    }
  }
  double dilF(DissStrengthIn s) => (truthy(s.dilA) && truthy(s.dilV)) ? s.dilA! / s.dilV! : 1.0;
  double placeboOf(DissStrengthIn s) {
    if (s.placeboMg != null) return s.placeboMg!;
    double t = 0;
    for (final a in act) {
      t = t + or(s.labelClaim[a.id], 0);
    }
    return s.avgWtMg - t;
  }

  String noteFor(DissStrengthIn s) {
    var n = 'withdraw ${_num(dis.withdrawMl)} mL at ${_num(dis.timeMin)} min, filter';
    if (truthy(s.dilA) && truthy(s.dilV)) n += ', dilute ${_num(s.dilA!)} mL → ${_num(s.dilV!)} mL with medium';
    return n;
  }

  Map<String, double> targetOf(DissStrengthIn s, double level) {
    final o = <String, double>{};
    for (final a in act) {
      o[a.id] = (((or(s.labelClaim[a.id], 0) / med) * 1000 * dilF(s) * level) / 100);
    }
    return o;
  }

  final rawStocks = <String, DissRawStock>{};
  final solutions = <String, DissSolution>{};
  final notes = <String>[];
  final warnings = <String>[];
  final volUsers = <String, List<_User>>{};
  var order = 0;
  var seq = 0;
  void addUser(String src, String code, double vol, double times) {
    (volUsers[src] ??= <_User>[]).add(_User('$code: ${_num(vol)} mL × ${_s(times)}', vol, times));
  }

  DissSolution add({
    required String id,
    required String code,
    required String name,
    required String group,
    required String role,
    required double finalVolume,
    required bool vessel,
    required double dilutionFactor,
    required String note,
    required List<DissComponent> components,
    required Map<String, double> targets,
    required Map<String, double> concentrations,
    required double reps,
    required bool locked,
    required double? level,
    required String? prepNote,
  }) {
    final full = DissSolution(
      id: id,
      code: code,
      name: name,
      group: group,
      role: role,
      order: order++,
      finalVolume: finalVolume,
      vessel: vessel,
      dilutionFactor: dilutionFactor,
      note: note,
      components: components,
      targets: targets,
      concentrations: concentrations,
      reps: reps,
      makeTimes: 1,
      tol: g.tol,
      overTol: false,
      locked: locked,
      level: level,
      prepNote: prepNote,
    );
    solutions[full.id] = full;
    return full;
  }

  // ---- system suitability: standard stocks / intermediates / standard solutions ---------------------------------
  final dil = req.std.dilutions;
  final nStd = p.sstOn ? jsMax([1.0, p.sstN]) : 0.0;
  Map<String, double> stdStockConc() {
    final o = <String, double>{};
    for (final a in act) {
      o[a.id] = (or(req.std.weights[a.id], 0) * eff[a.id]! * 1000) / req.std.flaskMl;
    }
    return o;
  }

  for (double k = 1; k <= nStd; k++) {
    final ks = _s(k);
    final rawId = 'raw_STD-$ks';
    rawStocks[rawId] = DissRawStock(
        id: rawId,
        code: 'STD-STK-$ks',
        kind: 'std',
        name: 'Standard Stock Solution $ks',
        weights: Map<String, double>.of(req.std.weights),
        volumeMl: req.std.flaskMl,
        auto: false,
        fixed: true,
        makeTimes: 1,
        reps: 1);
    var conc = stdStockConc();
    if (dil.isEmpty) {
      add(
        id: 'sol_std_$ks',
        code: 'STD-$ks',
        name: 'Standard solution $ks',
        group: 'sst',
        role: 'std',
        finalVolume: req.std.flaskMl,
        vessel: false,
        dilutionFactor: 1,
        note: '',
        components: act.map((a) => DissComponent(weigh: a.id, mg: or(req.std.weights[a.id], 0))).toList(),
        targets: {},
        concentrations: conc,
        reps: 1,
        locked: true,
        level: null,
        prepNote: k == 1 && p.stabOn ? 'Kept and re-injected for Solution Stability evaluation.' : '',
      );
      continue;
    }
    var src = rawId;
    for (var j = 0; j < dil.length; j++) {
      final d = dil[j];
      final last = j == dil.length - 1;
      final prev = conc;
      conc = <String, double>{for (final a in act) a.id: (prev[a.id]! * d.aliquotMl) / d.toVolumeMl};
      final id = 'sol_std_${ks}_${j + 1}';
      add(
        id: id,
        code: last ? 'STD-$ks' : (dil.length == 2 ? 'INT-$ks' : 'INT-$ks.${j + 1}'),
        name: last ? 'Standard solution $ks' : 'Standard dilution $ks.${j + 1}',
        group: last ? 'sst' : 'stock',
        role: last ? 'std' : 'inter',
        finalVolume: d.toVolumeMl,
        vessel: false,
        dilutionFactor: 1,
        note: '',
        components: [DissComponent(src: src, vol: d.aliquotMl, pipette: _pipetteLabel(d.aliquotMl, g))],
        targets: {},
        concentrations: Map<String, double>.of(conc),
        reps: 1,
        locked: true,
        level: null,
        prepNote: last && k == 1 && p.stabOn ? 'Kept and re-injected for Solution Stability evaluation.' : '',
      );
      addUser(src, last ? 'STD-$ks' : 'INT-$ks', d.aliquotMl, 1);
      src = id;
    }
  }

  // ---- specificity ----------------------------------------------------------------------------------------------
  if (p.specOn) {
    for (var k = 0; k < strengths.length; k++) {
      final s = strengths[k];
      add(
        id: 'sol_${++seq}',
        code: 'PLACEBO-${k + 1}',
        name: 'Placebo — ${s.name}',
        group: 'spec',
        role: 'placebo',
        finalVolume: med,
        vessel: true,
        dilutionFactor: dilF(s),
        note: noteFor(s),
        components: [DissComponent(mg: placeboOf(s), matrix: 'placebo', strengthId: s.id)],
        targets: {},
        concentrations: {},
        reps: 1,
        locked: false,
        level: null,
        prepNote: null,
      );
    }
  }

  // ---- linearity ------------------------------------------------------------------------------------------------
  final linLevels = parseLevels(p.linLevelsStr);
  final t100 = targetOf(val, 100);
  DissRawStock? linStock;
  if (p.linOn && linLevels.isNotEmpty) {
    final opts = _volumeOptions(g);
    final flasksAll = g.flasks.where((f) => f <= g.maxFlaskMl).toList()..sort((a, b) => a.compareTo(b));
    final a0 = act[0];
    _Try tryStock(double S, double d) {
      final w = <String, double>{};
      for (final a in act) {
        w[a.id] = _r1((t100[a.id]! * d * S) / 1000 / eff[a.id]!);
      }
      final sc = (w[a0.id]! * eff[a0.id]! * 1000) / S;
      final levelOpts = linLevels.map((lv) {
        final tgt = (t100[a0.id]! * lv) / 100;
        final o = <_LOpt>[];
        for (final F in flasksAll) {
          for (final e in opts.entries) {
            final v = e.key;
            final t = e.value;
            final err = ((v * sc) / F - tgt).abs() / tgt * 100;
            if (err <= g.tol + 1e-9) o.add(_LOpt(F, v, t, err));
          }
        }
        return o;
      }).toList();
      final cnt = <double, double>{};
      for (final F in flasksAll) {
        cnt[F] = levelOpts.where((os) => os.any((o) => o.f == F && o.t <= 1)).length.toDouble();
      }
      final mx = jsMax([0.0, ...cnt.values]);
      final prim = jsMax([0.0, ...flasksAll.where((F) => cnt[F] == mx)]);
      final picks = levelOpts.map((os) {
        final ps = os.where((o) => o.f == prim && o.t <= 1).toList();
        if (ps.isNotEmpty) return _best(ps, false);
        return _best(os, true);
      }).toList();
      return _Try(w, picks, picks.every((x) => x != null));
    }

    final pref = <List<double>>[];
    final sOpts = truthy(overrides.linStockVolumeMl) ? [overrides.linStockVolumeMl!] : <double>[5, 10, 20, 25, 50, 100, 200, 250, 500, 1000];
    final dOpts = truthy(overrides.linStockFactor) ? [overrides.linStockFactor!] : <double>[2, 4, 5, 10, 20, 25, 40, 50, 100];
    const first = <List<double>>[
      [50, 20], [100, 10], [50, 25], [50, 10], [100, 20], [20, 20], [25, 20], [100, 25], [200, 10], [200, 20], [50, 5], [100, 5], [500, 5], [20, 100]
    ];
    for (final sd in first) {
      if (sOpts.contains(sd[0]) && dOpts.contains(sd[1])) pref.add([sd[0], sd[1]]);
    }
    for (final S in sOpts) {
      for (final d in dOpts) {
        if (!pref.any((x) => x[0] == S && x[1] == d)) pref.add([S, d]);
      }
    }
    bool inRangeOf(_Try r) => act.every((a) => r.w[a.id]! >= g.apiMin - 1e-9 && r.w[a.id]! <= g.apiMax + 1e-9);
    double? chosenS;
    _Try? chosenR;
    for (final sd in pref) {
      final S = sd[0];
      final d = sd[1];
      if (!(S <= jsMax([g.maxFlaskMl, 1000.0]))) continue;
      final r = tryStock(S, d);
      if (r.ok && inRangeOf(r)) {
        chosenS = S;
        chosenR = r;
        break;
      }
    }
    if (chosenR == null) {
      for (final sd in pref) {
        final r = tryStock(sd[0], sd[1]);
        if (inRangeOf(r)) {
          chosenS = sd[0];
          chosenR = r;
          break;
        }
      }
    }
    if (chosenR != null && chosenR.ok) {
      final S = chosenS!;
      final r = chosenR;
      final ls = DissRawStock(id: 'raw_LS-1', code: 'LIN-STK-1', kind: 'lin', name: 'Linearity Stock Solution 1', weights: r.w, volumeMl: S, auto: false, fixed: true, makeTimes: 1, reps: 1);
      linStock = ls;
      rawStocks[ls.id] = ls;
      final sconc = <String, double>{};
      for (final a in act) {
        sconc[a.id] = (r.w[a.id]! * eff[a.id]! * 1000) / S;
      }
      for (var k = 0; k < linLevels.length; k++) {
        final lv = linLevels[k];
        final pk = r.picks[k]!;
        add(
          id: 'lin_lvl_${k + 1}',
          code: 'LIN-${k + 1}',
          name: 'Linearity level-${k + 1} (${_s(lv)}%)',
          group: 'lin',
          role: 'lin',
          finalVolume: pk.f,
          vessel: false,
          dilutionFactor: 1,
          note: '',
          components: [DissComponent(src: ls.id, vol: pk.v, pipette: _pipetteLabel(pk.v, g))],
          targets: {for (final a in act) a.id: (t100[a.id]! * lv) / 100},
          concentrations: {for (final a in act) a.id: (pk.v * sconc[a.id]!) / pk.f},
          reps: 1,
          locked: false,
          level: lv,
          prepNote: null,
        );
        addUser(ls.id, 'LIN-${k + 1}', pk.v, 1);
      }
      notes.add('Linearity: ${linLevels.length} levels, all within ${_num(g.tol)}% — Stock Solution 1: ${_num(r.w[a0.id]!)} mg in ${_num(S)} mL.');
      if (act.any((a) => r.w[a.id]! > g.apiMax)) {
        warnings.add('Linearity Stock Solution 1 (LIN-STK-1): ${_num(r.w[a0.id]!)} mg ${a0.name} in ${_num(S)} mL exceeds maximum API weight (${_num(g.apiMax)} mg) — check solubility.');
      }
    } else {
      final mn = jsMin(linLevels);
      final mxl = jsMax(linLevels);
      warnings.add('Linearity: no combination of your pipettes and flasks reaches every level from ${_num(mn)}% to ${_num(mxl)}% within ${_num(g.tol)}% — add a smaller pipette or a larger flask, or narrow the levels.');
    }
    if (jsMin(linLevels) > dis.qPct - 30) {
      warnings.add('Linearity starts at ${_num(jsMin(linLevels))}% — above Q − 30% (${_num(dis.qPct - 30)}%).');
    }
  }
  // ignore: unused_local_variable
  final _ = linStock;

  // ---- method / intermediate precision -------------------------------------------------------------------------
  void vessel(String code, String name, String group, DissStrengthIn s, double reps, String? prepNote) {
    final t = targetOf(s, 100);
    final tt = <String, double>{for (final a in act) a.id: t[a.id]! * dilF(s) / dilF(s)};
    add(
      id: 'sol_${++seq}',
      code: code,
      name: name,
      group: group,
      role: 'vessel',
      finalVolume: med,
      vessel: true,
      dilutionFactor: dilF(s),
      note: noteFor(s),
      components: [DissComponent(matrix: 'unit', strengthId: s.id, units: 1)],
      targets: tt,
      concentrations: Map<String, double>.of(tt),
      reps: reps,
      locked: false,
      level: null,
      prepNote: prepNote,
    );
  }

  void perStr(bool on, String base, String label, double n, String group) {
    if (on) {
      for (var k = 0; k < strengths.length; k++) {
        vessel('$base-${k + 1}', '$label — ${strengths[k].name}', group, strengths[k], n, null);
      }
    } else {
      vessel(base, '$label — ${val.name}', group, val, n, null);
    }
  }

  if (p.mpOn) perStr(p.mpPerStr, 'MP', 'Method precision', p.mpN, 'mp');
  if (p.ipOn) perStr(p.ipPerStr, 'IP', 'Intermediate precision', p.ipN, 'ip');

  // ---- accuracy & range ----------------------------------------------------------------------------------------
  final accLevels = parseLevels(p.accLevelsStr)..sort((a, b) => a.compareTo(b));
  final accItems = <_AccItem>[];
  if (p.accOn) {
    for (var k = 0; k < accLevels.length; k++) {
      final lv = accLevels[k];
      accItems.add(_AccItem('ACC-${k + 1}', 'Accuracy level-${k + 1} (${_s(lv)}%)', 'acc', val, lv, p.accReps));
    }
    var n = accLevels.length;
    if (accLevels.isNotEmpty) {
      for (final s in strengths) {
        if (s.id == val.id) continue;
        n += 1;
        accItems.add(_AccItem('ACC-$n', 'Accuracy corner — ${s.name} (${_s(accLevels[0])}%)', 'acc', s, accLevels[0], p.accReps));
      }
    }
  }
  if (p.rangeOn && accLevels.isNotEmpty) {
    for (final lv in accLevels.length > 1 ? [accLevels.first, accLevels.last] : accLevels) {
      accItems.add(_AccItem('RNG-${_s(lv)}', 'Range — ${_s(lv)}% level', 'range', val, lv, p.rangeN));
    }
  }

  final accSpike = p.accMode != 'weigh';
  if (accItems.isNotEmpty) {
    if (!accSpike) {
      for (final it in accItems) {
        final w = <String, double>{};
        final conc = <String, double>{};
        final tg = targetOf(it.s, it.level);
        for (final a in act) {
          final inVessel = (or(it.s.labelClaim[a.id], 0) * it.level) / 100;
          w[a.id] = jsRound((inVessel / eff[a.id]!) * 100 + 1e-9) / 100;
          conc[a.id] = ((w[a.id]! * eff[a.id]!) / med) * 1000 * dilF(it.s);
        }
        add(
          id: 'sol_${++seq}',
          code: it.code,
          name: it.name,
          group: it.group,
          role: 'acc',
          finalVolume: med,
          vessel: true,
          dilutionFactor: dilF(it.s),
          note: noteFor(it.s),
          components: [DissComponent(mg: placeboOf(it.s), matrix: 'placebo', strengthId: it.s.id), ...act.map((a) => DissComponent(weigh: a.id, mg: w[a.id]))],
          targets: tg,
          concentrations: conc,
          reps: it.reps,
          locked: false,
          level: it.level,
          prepNote: null,
        );
        if (it.group == 'acc') {
          for (final a in act) {
            final lim = g.balMin != null ? jsMax([g.apiMin, g.balMin!]) : g.apiMin;
            if (w[a.id]! < lim - 1e-9) {
              warnings.add('Accuracy ${_num(it.level)}% (${it.s.name}): ${_num(w[a.id]!)} mg ${a.name} weighed into the vessel is below the minimum weight (${jsToFixed(lim, 1)} mg) — consider "Spike from stock" mode.');
            } else if (w[a.id]! > g.apiMax + 1e-9) {
              warnings.add('Accuracy ${_num(it.level)}% (${it.s.name}): ${_num(w[a.id]!)} mg ${a.name} weighed into the vessel exceeds the maximum weight (${_num(g.apiMax)} mg).');
            }
          }
        }
      }
      notes.add("Accuracy/Range: API weighed directly into the vessel together with one unit's placebo.");
    } else {
      // spiked from one accuracy stock; each level = one pipette
      final opts = _volumeOptions(g);
      final a0 = act[0];
      double claimRatio(DissStrengthIn s) => or(s.labelClaim[a0.id], 0) / or(val.labelClaim[a0.id], 1);
      final vols = opts.entries.where((e) => e.value == 0).map((e) => e.key).where((v) => v >= 1 && v <= 10).toList();
      double v100 = or(overrides.accPipette100Ml, 0);
      if (!truthy(v100)) {
        double best = -1;
        for (final cand in vols.isNotEmpty ? vols : <double>[4]) {
          final exact = accItems.where((it) => opts[jsFixedNum((it.level / 100) * cand * claimRatio(it.s), 3)] == 0).length;
          final score = exact * 100 - (cand - 4).abs();
          if (score > best) {
            best = score;
            v100 = cand;
          }
        }
      }
      final aliq = accItems.map((it) {
        final want = (it.level / 100) * v100 * claimRatio(it.s);
        var vv = jsFixedNum(want, 3);
        if (!opts.containsKey(vv)) {
          var b = double.infinity;
          for (final e in opts.entries) {
            if (e.value == 0 && (e.key - want).abs() < b) {
              b = (e.key - want).abs();
              vv = e.key;
            }
          }
        }
        return vv;
      }).toList();
      double totalTaken = 0;
      for (var k = 0; k < accItems.length; k++) {
        totalTaken = totalTaken + aliq[k] * accItems[k].reps;
      }
      Map<String, double> wPer(double V) => <String, double>{for (final a in act) a.id: _r1((or(val.labelClaim[a.id], 0) / eff[a.id]! / v100) * V)};
      final fl = g.flasks.where((f) => f <= g.maxFlaskMl).toList()..sort((a, b) => a.compareTo(b));
      double flasksNeeded(double V) => jsMax([1.0, (totalTaken / (0.9 * V) - 1e-9).ceilToDouble()]);
      double V = or(overrides.accStockVolumeMl, 0);
      if (!truthy(V)) {
        final ok = fl.where((f) {
          final wp = wPer(f);
          return act.every((a) => wp[a.id]! <= g.apiMax + 1e-9);
        }).toList();
        if (ok.isNotEmpty) {
          V = jsMax(ok);
        } else {
          double? found;
          for (final f in fl) {
            if (flasksNeeded(f) == 1) {
              found = f;
              break;
            }
          }
          V = found ?? jsMax([...fl, 10.0]);
        }
      }
      final accW = wPer(V);
      final mk = flasksNeeded(V);
      rawStocks['raw_AS-1'] = DissRawStock(id: 'raw_AS-1', code: 'ACC-STK-1', kind: 'acc', name: 'Accuracy Stock Solution 1', weights: accW, volumeMl: V, auto: false, fixed: true, makeTimes: mk, reps: 1);
      final sc = <String, double>{for (final a in act) a.id: (accW[a.id]! * eff[a.id]!) / V};
      final off = <String>[];
      for (var k = 0; k < accItems.length; k++) {
        final it = accItems[k];
        final conc = <String, double>{for (final a in act) a.id: (aliq[k] * sc[a.id]!) / med * 1000 * dilF(it.s)};
        final tg0 = targetOf(it.s, it.level);
        final actual = or(conc[a0.id]! / (tg0[a0.id]! / it.level), 0);
        final isOff = (actual - it.level).abs() / it.level * 100 > g.tol + 1e-9;
        var code = it.code;
        var name = it.name;
        var level = it.level;
        if (isOff && it.group == 'range') {
          level = jsRound(actual * 10) / 10;
          code = 'RNG-${_num(level)}';
          name = 'Range — ${_num(level)}% level';
        }
        final tg = targetOf(it.s, level);
        add(
          id: 'sol_${++seq}',
          code: code,
          name: name,
          group: it.group,
          role: 'acc',
          finalVolume: med,
          vessel: true,
          dilutionFactor: dilF(it.s),
          note: noteFor(it.s),
          components: [DissComponent(mg: placeboOf(it.s), matrix: 'placebo', strengthId: it.s.id), DissComponent(src: 'raw_AS-1', vol: aliq[k])],
          targets: tg,
          concentrations: conc,
          reps: it.reps,
          locked: false,
          level: level,
          prepNote: null,
        );
        addUser('raw_AS-1', code, aliq[k], it.reps);
        if (isOff) off.add('${it.name} → ${_num(jsRound(actual * 10) / 10)}%');
      }
      notes.add("Accuracy/Range: spiked from Accuracy Stock Solution 1, ${_num(v100)} mL = 100% of ${val.name}, one pipette per level, into the vessel with one unit's placebo.");
      if (off.isNotEmpty) {
        notes.add('Accuracy levels made off nominal so each is a single volumetric pipette (recovery is calculated against the amount added): ${off.join('; ')}.');
        warnings.add('Accuracy: some levels could not be made within ${_num(g.tol)}% with one volumetric pipette — check the levels marked "made at".');
      }
      if (act.any((a) => accW[a.id]! > g.apiMax)) {
        warnings.add(
            'Accuracy Stock Solution 1 (ACC-STK-1): ${act.map((a) => '${_num(accW[a.id]!)} mg ${a.name}').join(', ')} in ${_num(V)} mL (${act.map((a) => '${_num(accW[a.id]! / V)} mg/mL ${a.name}').join(', ')}) exceeds your maximum weight (${_num(g.apiMax)} mg) — check that it dissolves completely in the medium.');
      }
      final spike = jsMax(aliq);
      if (spike > 0.02 * med) {
        warnings.add('Accuracy spike volume ${_num(spike)} mL is more than 2% of the ${_num(med)} mL medium. Each vessel is filled with that much less medium so the volume stays correct, but the stock solvent becomes part of the medium — check it does not change the dissolution conditions.');
      }
    }
  }

  // ---- robustness / filter / stability -------------------------------------------------------------------------
  if (p.robOn) {
    vessel('ROB-1', 'Robustness — dissolution parameters', 'rob', val, p.robDConds * p.robDUnits,
        '${_s(p.robDConds)} conditions × ${_s(p.robDUnits)} unit${p.robDUnits == 1 ? '' : 's'} (${_s(p.robDConds * p.robDUnits)} vessels total).');
    vessel('ROB-2', 'Robustness — chromatographic parameters', 'rob', val, p.robHConds * p.robHUnits,
        '${_s(p.robHConds)} conditions × ${_s(p.robHUnits)} unit${p.robHUnits == 1 ? '' : 's'} (${_s(p.robHConds * p.robHUnits)} vessels total).');
  }
  if (p.filtOn) {
    vessel('FILT', 'Filter study — dissolution sample', 'filt', val, p.filtUnits,
        'Evaluate ${_s(p.filtFilters)} filters plus centrifuged control (${_s(p.filtUnits)} vessel${p.filtUnits == 1 ? '' : 's'}).');
  }
  if (p.stabOn) vessel('STAB', 'Solution stability — dissolution sample', 'stab', val, 1, null);

  // ---- derived tables ------------------------------------------------------------------------------------------
  final vessels = solutions.values.where((s) => s.vessel);
  final vesselsPerGroup = <String, double>{};
  for (final s in vessels) {
    vesselsPerGroup[s.group] = (vesselsPerGroup[s.group] ?? 0) + s.reps * s.makeTimes;
  }
  double totalVessels = 0;
  for (final x in vesselsPerGroup.values) {
    totalVessels = totalVessels + x;
  }
  final flasksPerGroup = <String, double>{};
  for (final s in solutions.values) {
    if (!s.vessel && (s.group == 'sst' || s.group == 'lin')) flasksPerGroup[s.group] = (flasksPerGroup[s.group] ?? 0) + 1;
  }
  final summary = DissSummary(
    totalVessels: totalVessels,
    totalRuns: (totalVessels / jsMax([1.0, dis.vesselsPerBath])).ceilToDouble(),
    vesselsPerBath: dis.vesselsPerBath,
    mediumLitres: (totalVessels * med) / 1000,
    mediumPrepLitres: (totalVessels * med * 1.1) / 1000,
    vesselsPerGroup: vesselsPerGroup,
    flasksPerGroup: flasksPerGroup,
  );

  // stock volume check (std stocks, intermediates, linearity / accuracy stocks)
  final volumeCheck = <DissVolumeCheck>[];
  void checkOne(String id, String code, String name, double perFlask, double makeTimes) {
    final users = volUsers[id] ?? const <_User>[];
    double taken = 0;
    for (final u in users) {
      taken = taken + u.vol * u.times;
    }
    final flasks = makeTimes;
    final need = taken + 0.1 * perFlask * flasks;
    final made = perFlask * flasks;
    volumeCheck.add(DissVolumeCheck(
        id: id,
        code: code,
        name: name,
        perFlask: perFlask,
        flasks: flasks,
        madeMl: made,
        takenMl: taken,
        needMl: need,
        isShort: need > made + 1e-9,
        fixFlasks: flasks,
        users: users.map((u) => u.label).toList()));
  }

  for (final rs in rawStocks.values) {
    if (rs.kind == 'std') {
      checkOne(rs.id, rs.code, rs.name, rs.volumeMl, 1);
    } else if (rs.kind == 'acc') {
      checkOne(rs.id, rs.code, rs.name, rs.volumeMl, rs.makeTimes);
    } else {
      checkOne(rs.id, rs.code, rs.name, rs.volumeMl, 1);
    }
  }
  for (final s in solutions.values) {
    if (s.role == 'inter') checkOne(s.id, s.code, s.name, s.finalVolume, 1);
  }

  final standardMaterials = <DissStdMaterial>[];
  for (final rs in rawStocks.values) {
    for (final a in act) {
      final w = rs.weights[a.id] ?? 0;
      standardMaterials.add(DissStdMaterial(activeId: a.id, activeName: a.name, usage: '${rs.code} ${rs.name}', weighMg: w, nPreps: rs.makeTimes, totalMg: w * rs.makeTimes));
    }
  }
  for (final grp in ['acc', 'range']) {
    final items = solutions.values.where((s) => s.group == grp && s.components.any((c) => c.weigh != null && c.weigh!.isNotEmpty)).toList();
    if (items.isEmpty) continue;
    for (final a in act) {
      double n = 0;
      for (final s in items) {
        n = n + s.reps * s.makeTimes;
      }
      double tot = 0;
      for (final s in items) {
        double mg = 0;
        for (final c in s.components) {
          if (c.weigh == a.id) {
            mg = c.mg ?? 0;
            break;
          }
        }
        tot = tot + s.reps * s.makeTimes * mg;
      }
      standardMaterials.add(DissStdMaterial(activeId: a.id, activeName: a.name, usage: '${grp == 'acc' ? 'Accuracy' : 'Range'} — weighed into vessel', weighMg: null, nPreps: n, totalMg: tot));
    }
  }
  final unitsPlacebo = strengths.map((s) {
    double units = 0;
    double pv = 0;
    for (final sol in solutions.values) {
      for (final c in sol.components) {
        if (c.strengthId != s.id) continue;
        if (c.matrix == 'unit') units = units + or(c.units, 1) * sol.reps * sol.makeTimes;
        if (c.matrix == 'placebo') pv = pv + sol.reps * sol.makeTimes;
      }
    }
    return DissUnitsPlacebo(strengthId: s.id, strengthName: s.name, unitsCount: units, placeboVessels: pv, totalPlaceboMg: pv * placeboOf(s));
  }).toList();

  return DissDesignResult(
    glassware: g,
    rawStocks: rawStocks,
    solutions: solutions,
    notes: notes,
    warnings: warnings,
    volumeCheck: volumeCheck,
    standardMaterials: standardMaterials,
    unitsPlacebo: unitsPlacebo,
    summary: summary,
  );
}
