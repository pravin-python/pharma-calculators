// Purpose : Dissolution validation design solver - full preparation design (standard stocks / dilutions, placebo,
//           linearity stock + dilution stocks + levels, method / intermediate precision vessels, accuracy & range
//           (weigh or spike from stock), robustness / filter / stability vessels, stock volume check, material
//           requirements, placebo / unit counts and vessel / run / medium totals).
// Source  : reverse-engineered from responses of the LabQuants server (`/v1/diss/design`); the server's code is not
//           available. It started as a port of an older TypeScript copy; where the two disagree the server wins.
//           Linearity stock selection, dilution stocks and the accuracy 100 % pipette choice are fitted heuristics
//           and do not match the server in every glassware combination.
// Corpus  : test_fixtures/diss_design_cases.json.gz - {set, request, live (server result)}.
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
  double makeTimes;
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
  double makeTimes;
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

/// Smallest volume that may be pipetted.
double _minPipette(DissGlassware g) {
  if (g.minPipetteMl != null) return g.minPipetteMl!;
  final v = g.pipettes.where((v) => v > 0).toList();
  return v.isEmpty ? 0 : jsMin(v);
}

/// How each volume can be measured: 0 = volumetric, 1 = graduated, 2 = two pipettes. Insertion order preserved.
Map<double, int> _volumeOptions(DissGlassware g) {
  final out = <double, int>{};
  final mp = _minPipette(g) - 1e-9;
  final vol = g.pipettes.where((v) => v > 0 && v >= mp).toList()..sort((a, b) => a.compareTo(b));
  for (final v in vol) {
    out[jsFixedNum(v, 3)] = 0;
  }
  if (g.allowGrad) {
    final n = jsRound(g.gradMaxMl * 10);
    for (double k = 1; k <= n; k++) {
      final v = jsFixedNum(k / 10, 3);
      if (v >= mp && !out.containsKey(v)) out[v] = 1;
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

/// Level flasks in the order the server prefers them.
const List<double> _flaskPreference = [100, 200, 50, 250, 25, 20, 500, 10, 1000, 5];

int _flaskRank(double f) {
  final i = _flaskPreference.indexOf(f);
  return i < 0 ? _flaskPreference.length : i;
}

class _Pick {
  final double f;
  final double v;
  final bool two;
  final double err;
  bool low = false;
  _Pick(this.f, this.v, this.two, this.err);
  bool betterThan(_Pick o) {
    if (two != o.two) return !two;
    if (err != o.err) return err < o.err;
    return _flaskRank(f) < _flaskRank(o.f);
  }
}

/// A dilution step: [aliquot] mL made up to [toVolume] mL.
class _Dil {
  final double aliquot;
  final double toVolume;
  const _Dil(this.aliquot, this.toVolume);
  double get ratio => toVolume / aliquot;
}

class _LinPlan {
  final double stockMl;
  final Map<String, double> w;
  final _Dil? pre; // dilution of the weighed stock that everything else is taken from
  final _Dil? low; // further dilution for the low levels
  final List<_Pick> picks;
  _LinPlan(this.stockMl, this.w, this.pre, this.low, this.picks);
}

_LinPlan? _planLinearity({
  required List<DissActive> act,
  required Map<String, double> eff,
  required Map<String, double> t100,
  required List<double> levels,
  required DissGlassware g,
  required DissOverrides overrides,
}) {
  final opts = _volumeOptions(g);
  final a0 = act[0].id;
  final userFlasks = g.flasks.where((f) => f > 0 && f <= g.maxFlaskMl).toList()..sort((a, b) => a.compareTo(b));
  final flasks = userFlasks.isNotEmpty ? userFlasks : <double>[50];
  final stockFlasks = truthy(overrides.linStockVolumeMl) ? [overrides.linStockVolumeMl!] : (userFlasks.isNotEmpty ? userFlasks : <double>[100]);
  final dList = truthy(overrides.linStockFactor) ? [overrides.linStockFactor!] : <double>[20, 25, 10, 5];
  final lim = jsMax([g.apiMin, g.balMin ?? 0]);
  final t0 = t100[a0]!;

  /// Best (flask, volume) for one level from a stock of concentration [sc] (nominally [d] x the 100 % level).
  _Pick? pick(double sc, double d, double lv) {
    final tgt = (t0 * lv) / 100;
    _Pick? best;
    for (final f in flasks) {
      for (final e in opts.entries) {
        final v = e.key;
        if (((v * sc) / f - tgt).abs() / tgt * 100 > g.tol + 1e-9) continue;
        final c = _Pick(f, v, e.value == 2, jsFixedNum(((v * d * t0) / f - tgt).abs() / tgt * 100, 4));
        if (best == null || c.betterThan(best)) best = c;
      }
    }
    return best;
  }

  Map<String, double> weigh(double d, double s) => <String, double>{for (final a in act) a.id: _r1((t100[a.id]! * d * s) / 1000 / eff[a.id]!)};
  double concOf(Map<String, double> w, double s) => (w[a0]! * eff[a0]! * 1000) / s;
  bool above(Map<String, double> w) => act.every((a) => w[a.id]! >= lim - 1e-9);
  bool below(Map<String, double> w) => act.every((a) => w[a.id]! <= g.apiMax + 1e-9);

  _LinPlan? direct(double d, double s, bool allowTwo, bool strict) {
    final w = weigh(d, s);
    final sc = concOf(w, s);
    if (!(sc > 0)) return null;
    final picks = <_Pick>[];
    double taken = 0;
    for (final lv in levels) {
      final p = pick(sc, d, lv);
      if (p == null || (p.two && !allowTwo)) return null;
      picks.add(p);
      taken += p.v;
    }
    if (strict && !(below(w) && taken <= 0.9 * s + 1e-9)) return null;
    return _LinPlan(s, w, null, null, picks);
  }

  // 1. every level straight from one weighed stock
  for (final allowTwo in [false, true]) {
    for (final d in dList) {
      for (final s in stockFlasks) {
        if (!above(weigh(d, s))) continue;
        final r = direct(d, s, allowTwo, true);
        if (r != null) return r;
      }
      final s = stockFlasks.last;
      if (above(weigh(d, s))) {
        final r = direct(d, s, allowTwo, false);
        if (r != null) return r;
      }
    }
  }

  // single-pipette dilutions, smallest flask first
  final dils = <_Dil>[];
  for (final f in flasks) {
    for (final e in opts.entries) {
      if (e.value == 0 && f > e.key) dils.add(_Dil(e.key, f));
    }
  }

  // 2. a second, diluted stock for the low levels
  for (final d in dList) {
    for (final s in stockFlasks) {
      final w = weigh(d, s);
      if (!(above(w) && below(w))) continue;
      final sc = concOf(w, s);
      if (!(sc > 0)) continue;
      final main = [for (final lv in levels) pick(sc, d, lv)];
      if (main.every((p) => p != null)) continue;
      for (final dil in dils) {
        final picks = <_Pick>[];
        var fromMain = dil.aliquot;
        double fromLow = 0;
        for (var k = 0; k < levels.length; k++) {
          var p = main[k];
          if (p == null) {
            p = pick(sc / dil.ratio, d / dil.ratio, levels[k]);
            if (p == null) break;
            p.low = true;
            fromLow += p.v;
          } else {
            fromMain += p.v;
          }
          picks.add(p);
        }
        if (picks.length == levels.length && fromMain <= 0.9 * s + 1e-9 && fromLow <= 0.9 * dil.toVolume + 1e-9) {
          return _LinPlan(s, w, null, dil, picks);
        }
      }
    }
  }

  // 3. weight too small for the level concentrations: weigh a stronger stock and dilute it
  const aliquot = 5.0;
  if (opts[aliquot] == 0) {
    for (final d in dList) {
      for (final s in stockFlasks.where((f) => f >= 50)) {
        for (final v2 in flasks.where((f) => f > aliquot)) {
          final r = v2 / aliquot;
          final w = weigh(d * r, s);
          if (!(above(w) && below(w))) continue;
          final sc = concOf(w, s) / r;
          final picks = <_Pick>[];
          double taken = 0;
          for (final lv in levels) {
            final p = pick(sc, d, lv);
            if (p == null) break;
            picks.add(p);
            taken += p.v;
          }
          if (picks.length == levels.length && taken <= 0.9 * v2 + 1e-9) return _LinPlan(s, w, _Dil(aliquot, v2), null, picks);
        }
      }
    }
  }

  // 4. below the minimum weight whatever is done
  for (final d in dList) {
    final r = direct(d, stockFlasks.last, true, false);
    if (r != null) return r;
  }
  return null;
}

/// 100 % volumes and second-stock flasks in the order they are preferred (fitted).
const List<double> _v100Preference = [5, 4, 6, 3, 7, 2, 8, 9, 10, 1];
const List<double> _dilPreference = [20, 50, 10, 100, 25, 200, 250, 500, 1000, 5];

class _AccTake {
  final double v;
  final bool second; // taken from Accuracy Stock Solution 2
  _AccTake(this.v, this.second);
}

class _AccPlan {
  final double v100;
  final _Dil? dil;
  final List<_AccTake> takes;
  final List<double> key;
  _AccPlan(this.v100, this.dil, this.takes, this.key);
}

/// Chooses the volume that equals 100 % of the validation strength, the optional second accuracy stock and the
/// pipette for every level. [rel] = level/100 x claim ratio of each item.
_AccPlan _planAccuracy(List<double> rel, DissGlassware g, double fixedV100) {
  final opts = _volumeOptions(g);
  final pips = [for (final e in opts.entries) if (e.value == 0) e.key]..sort((a, b) => a.compareTo(b));
  final single = <double>{
    for (final e in opts.entries)
      if (e.value == 0 || (e.value == 1 && ((e.key * 2) - (e.key * 2).roundToDouble()).abs() < 1e-9)) e.key
  };
  final cap = jsMax([g.maxFlaskMl, 100.0]);
  final vols = g.flasks.where((f) => f > 0 && f <= cap).toList()..sort((a, b) => a.compareTo(b));
  final dils = <_Dil?>[null];
  for (final a in pips) {
    for (final f in vols) {
      if (f > a) dils.add(_Dil(a, f));
    }
  }
  final cands = truthy(fixedV100) ? [fixedV100] : (pips.isNotEmpty ? pips : <double>[4]);

  double? exact(double w) {
    final k = jsFixedNum(w, 3);
    return ((k - w).abs() < 6e-4 && single.contains(k)) ? k : null;
  }

  _AccPlan? best;
  for (final v100 in cands) {
    for (final dil in dils) {
      final takes = <_AccTake>[];
      var over5 = 0;
      var graduated = 0;
      var usesSecond = false;
      double dev = 0;
      for (final x in rel) {
        final want = x * v100;
        var v = exact(want);
        var second = false;
        if (v == null && dil != null) {
          v = exact(want * dil.ratio);
          second = v != null;
        }
        if (v != null) {
          if (opts[v] == 1) graduated++;
        } else {
          var bd = double.infinity;
          v = pips.isNotEmpty ? pips.first : want;
          for (final p in pips) {
            final d1 = (p - want).abs() / want;
            if (d1 < bd - 1e-12) {
              bd = d1;
              v = p;
              second = false;
            }
            if (dil != null) {
              final d2 = (p / dil.ratio - want).abs() / want;
              if (d2 < bd - 1e-12) {
                bd = d2;
                v = p;
                second = true;
              }
            }
          }
          if (bd * 100 > 5) over5++;
          dev += bd;
        }
        usesSecond = usesSecond || second;
        takes.add(_AccTake(v!, second));
      }
      if (dil != null && !usesSecond) continue;
      final rank = _v100Preference.indexOf(v100);
      final dilRank = dil == null ? 0 : _dilPreference.indexOf(dil.toVolume);
      final key = <double>[
        over5.toDouble(),
        v100 < 3 ? 1 : 0,
        dil == null ? 0 : 1,
        graduated.toDouble(),
        rank < 0 ? 10 + v100 : rank.toDouble(),
        dilRank < 0 ? 99 : dilRank.toDouble(),
        jsFixedNum(dev, 6),
        dil?.ratio ?? 0,
      ];
      var better = best == null;
      if (!better) {
        for (var i = 0; i < key.length; i++) {
          if (key[i] != best.key[i]) {
            better = key[i] < best.key[i];
            break;
          }
        }
      }
      if (better) best = _AccPlan(v100, dil, takes, key);
    }
  }
  return best!;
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

// ------------------------------------------------------------------------------------------------ solver

/// Flasks to prepare so that [taken] mL can be drawn leaving 10 % of each flask.
double _flasksFor(double taken, double perFlask) => perFlask > 0 ? jsMax([1.0, (taken / (0.9 * perFlask) - 1e-9).ceilToDouble()]) : 1.0;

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
  // placebo weight of one unit; null when neither a placebo weight nor a usable average weight was entered
  double? placeboOf(DissStrengthIn s) {
    if (s.placeboMg != null && s.placeboMg! > 0) return _r1(s.placeboMg!);
    double t = 0;
    for (final a in act) {
      t = t + or(s.labelClaim[a.id], 0);
    }
    final v = _r1(s.avgWtMg - t);
    return v > 0 ? v : null;
  }

  String noteFor(DissStrengthIn s) {
    var n = 'withdraw ${dis.withdrawMl > 0 ? '${_num(dis.withdrawMl)} mL' : 'sample'} at ${_num(dis.timeMin)} min, filter';
    if (truthy(s.dilA) && truthy(s.dilV) && s.dilV! > s.dilA!) n += ', dilute ${_num(s.dilA!)} mL → ${_num(s.dilV!)} mL with medium';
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
      overTol: targets.entries.any((t) => t.value != 0 && (concentrations[t.key]! - t.value).abs() / t.value * 100 > g.tol + 1e-9),
      locked: locked,
      level: level,
      prepNote: prepNote,
    );
    solutions[full.id] = full;
    return full;
  }

  // ---- system suitability: standard stocks / intermediates / standard solutions ---------------------------------
  final dil = req.std.dilutions.where((d) => d.aliquotMl > 0 && d.toVolumeMl > 0).toList();
  final hasStd = req.std.flaskMl > 0 && act.any((a) => or(req.std.weights[a.id], 0) > 0);
  final nStd = p.sstOn && hasStd ? jsMax([1.0, p.sstN]) : 0.0;
  if (p.sstOn && !hasStd) warnings.add('Standard preparation was not entered — please fill step 4 for standard solutions.');
  Map<String, double> stdStockConc() {
    final o = <String, double>{};
    for (final a in act) {
      o[a.id] = (or(req.std.weights[a.id], 0) * eff[a.id]! * 1000) / req.std.flaskMl;
    }
    return o;
  }

  var intNo = 0;
  for (double k = 1; k <= nStd; k++) {
    final ks = _s(k);
    final rawId = 'raw_STD-$ks';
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
    var src = rawId;
    for (var j = 0; j < dil.length; j++) {
      final d = dil[j];
      final last = j == dil.length - 1;
      final prev = conc;
      conc = <String, double>{for (final a in act) a.id: (prev[a.id]! * d.aliquotMl) / d.toVolumeMl};
      final id = 'sol_std_${ks}_${j + 1}';
      final code = last ? 'STD-$ks' : 'INT-${++intNo}';
      add(
        id: id,
        code: code,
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
      addUser(src, code, d.aliquotMl, 1);
      src = id;
    }
  }

  // ---- specificity ----------------------------------------------------------------------------------------------
  final many = strengths.length > 1;
  if (p.specOn) {
    final numbered = strengths.where((s) => placeboOf(s) != null).length > 1;
    var placeboNo = 0;
    for (final s in strengths) {
      final pl = placeboOf(s);
      if (pl == null) {
        warnings.add('Placebo for ${s.name}: enter average unit weight in step 2.');
        continue;
      }
      add(
        id: 'sol_${++seq}',
        code: numbered ? 'PLACEBO-${++placeboNo}' : 'PLACEBO',
        name: 'Placebo — ${s.name}',
        group: 'spec',
        role: 'placebo',
        finalVolume: med,
        vessel: true,
        dilutionFactor: dilF(s),
        note: noteFor(s),
        components: [DissComponent(mg: pl, matrix: 'placebo', strengthId: s.id)],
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
  var linLevels = parseLevels(p.linLevelsStr).toSet().toList()..sort((a, b) => a.compareTo(b));
  final t100 = targetOf(val, 100);
  if (p.linOn && linLevels.isNotEmpty) {
    final a0 = act[0];
    // widen the range so every strength's own levels are on the curve
    final lo = linLevels.first, hi = linLevels.last;
    final added = <double>[];
    final why = <String>[];
    for (final s in strengths) {
      if (s.id == val.id) continue;
      final ratio = targetOf(s, 100)[a0.id]! / or(t100[a0.id], 1);
      for (final end in [(lo, 'lowest'), (hi, 'highest')]) {
        final x = jsRound(end.$1 * ratio);
        if (x > 0 && (end.$2 == 'lowest' ? x < lo : x > hi) && !added.contains(x)) {
          added.add(x);
          why.add('${_num(x)}% (${end.$2} level for ${s.name})');
        }
      }
    }
    if (added.isNotEmpty) {
      linLevels = {...linLevels, ...added}.toList()..sort((a, b) => a.compareTo(b));
      notes.add("Linearity widened to ${_num(linLevels.first)}–${_num(linLevels.last)}% of ${val.name} so every strength's own levels are on the curve: added ${why.join(', ')}.");
    }
    final plan = _planLinearity(act: act, eff: eff, t100: t100, levels: linLevels, g: g, overrides: overrides);
    if (plan != null) {
      final s = plan.stockMl;
      final w = plan.w;
      rawStocks['raw_LS-1'] =
          DissRawStock(id: 'raw_LS-1', code: 'LIN-STK-1', kind: 'lin', name: 'Linearity Stock Solution 1', weights: w, volumeMl: s, auto: false, fixed: true, makeTimes: 1, reps: 1);
      final chain = <String>['Stock Solution 1: ${_num(w[a0.id]!)} mg in ${_num(s)} mL'];
      var mainSrc = 'raw_LS-1';
      var mainConc = <String, double>{for (final a in act) a.id: (w[a.id]! * eff[a.id]! * 1000) / s};
      var lowSrc = mainSrc;
      var lowConc = mainConc;
      var stockNo = 1;
      final lowTaken = <double>[for (final x in plan.picks) if (x.low) x.v];
      void diluted(String id, _Dil d, String src, int srcNo, Map<String, double> conc, double taken, bool forLow) {
        final no = ++stockNo;
        add(
          id: id,
          code: 'LIN-STK-$no',
          name: 'Linearity Stock Solution $no',
          group: 'stock',
          role: 'inter',
          finalVolume: d.toVolume,
          vessel: false,
          dilutionFactor: 1,
          note: '',
          components: [DissComponent(src: src, vol: d.aliquot, pipette: _pipetteLabel(d.aliquot, g))],
          targets: {},
          concentrations: conc,
          reps: 1,
          locked: false,
          level: null,
          prepNote: '${_num(d.aliquot)} mL of Linearity Stock Solution $srcNo diluted to ${_num(d.toVolume)} mL${forLow ? ', for the low levels' : ''}.',
        ).makeTimes = _flasksFor(taken, d.toVolume);
        addUser(src, 'LIN-STK-$no', d.aliquot, solutions[id]!.makeTimes);
        chain.add('Stock Solution $no: ${_num(d.aliquot)} → ${_num(d.toVolume)} mL${forLow ? ', for the low levels' : ''}');
      }

      if (plan.pre != null) {
        final d = plan.pre!;
        mainConc = <String, double>{for (final a in act) a.id: (mainConc[a.id]! * d.aliquot) / d.toVolume};
        final taken = plan.picks.where((x) => !x.low).fold(plan.low?.aliquot ?? 0.0, (t, x) => t + x.v);
        diluted('sol_lin_dil', d, mainSrc, 1, mainConc, taken, false);
        mainSrc = 'sol_lin_dil';
      }
      if (plan.low != null) {
        final d = plan.low!;
        lowConc = <String, double>{for (final a in act) a.id: (mainConc[a.id]! * d.aliquot) / d.toVolume};
        diluted('sol_lin_dil2', d, mainSrc, stockNo, lowConc, lowTaken.fold(0.0, (t, v) => t + v), true);
        lowSrc = 'sol_lin_dil2';
      }
      for (var k = 0; k < linLevels.length; k++) {
        final lv = linLevels[k];
        final pk = plan.picks[k];
        final src = pk.low ? lowSrc : mainSrc;
        final conc = pk.low ? lowConc : mainConc;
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
          components: [DissComponent(src: src, vol: pk.v, pipette: _pipetteLabel(pk.v, g))],
          targets: {for (final a in act) a.id: (t100[a.id]! * lv) / 100},
          concentrations: {for (final a in act) a.id: (pk.v * conc[a.id]!) / pk.f},
          reps: 1,
          locked: false,
          level: lv,
          prepNote: null,
        );
        addUser(src, 'LIN-${k + 1}', pk.v, 1);
      }
      notes.add('Linearity: ${linLevels.length} levels, all within ${jsToFixed(g.tol, 0)}% — ${chain.join('; ')}.');
      final over = act.where((a) => w[a.id]! > g.apiMax).toList();
      if (over.isNotEmpty) {
        warnings.add(
            'Linearity Stock Solution 1 (LIN-STK-1): ${over.map((a) => '${_num(w[a.id]!)} mg ${a.name}').join(', ')} in ${_num(s)} mL exceeds maximum API weight (${_num(g.apiMax)} mg) — check solubility.');
      }
      final lim = jsMax([g.apiMin, g.balMin ?? 0]);
      final under = act.where((a) => w[a.id]! < lim - 1e-9).toList();
      if (under.isNotEmpty) {
        warnings.add(
            'Linearity Stock Solution 1 (LIN-STK-1): ${under.map((a) => '${_num(w[a.id]!)} mg ${a.name}').join(', ')} is below minimum weight (${_num(lim)} mg) even with a dilution step.');
      }
    } else {
      warnings.add(
          'Linearity: no combination of your pipettes and flasks reaches every level from ${_num(linLevels.first)}% to ${_num(linLevels.last)}% within ${jsToFixed(g.tol, 0)}% — add a smaller pipette or a larger flask, or narrow the levels.');
    }
    if (linLevels.first > dis.qPct - 30) {
      warnings.add('Linearity starts at ${_num(linLevels.first)}% — above Q − 30% (${_num(dis.qPct - 30)}%).');
    }
  }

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
      reps: jsMax([1.0, reps]),
      locked: false,
      level: null,
      prepNote: prepNote,
    );
  }

  void perStr(bool on, String base, String label, double n, String group) {
    if (on && many) {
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
        if (placeboOf(s) == null) {
          warnings.add('Accuracy corner for ${s.name}: enter its average unit weight or placebo weight in step 2.');
          continue;
        }
        // the stronger strength is checked at the top of the range, the weaker one at the bottom
        final a0 = act[0].id;
        final lv = or(s.labelClaim[a0], 0) > or(val.labelClaim[a0], 0) ? accLevels.last : accLevels.first;
        n += 1;
        accItems.add(_AccItem('ACC-$n', 'Accuracy corner — ${s.name} (${_s(lv)}%)', 'acc', s, lv, p.accReps));
      }
    }
  }
  if (p.rangeOn && accLevels.isNotEmpty) {
    for (final lv in accLevels.length > 1 ? [accLevels.first, accLevels.last] : accLevels) {
      accItems.add(_AccItem('RNG-${_s(lv)}', 'Range — ${_s(lv)}% level', 'range', val, lv, p.rangeN));
    }
  }

  final accSpike = p.accMode != 'weigh';
  final lim = jsMax([g.apiMin, g.balMin ?? 0]);
  if (accItems.isNotEmpty) {
    // placebo of the unit that goes into the vessel (left out when it cannot be worked out)
    List<DissComponent> placeboPart(DissStrengthIn s) {
      final pl = placeboOf(s);
      return pl == null ? [] : [DissComponent(mg: pl, matrix: 'placebo', strengthId: s.id)];
    }

    if (!accSpike) {
      for (final it in accItems) {
        final w = <String, double>{};
        final conc = <String, double>{};
        final tg = targetOf(it.s, it.level);
        for (final a in act) {
          final inVessel = (or(it.s.labelClaim[a.id], 0) * it.level) / 100;
          final mg = inVessel / eff[a.id]!;
          w[a.id] = mg < 10 ? jsRound(mg * 100 + 1e-9) / 100 : _r1(mg);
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
          components: [...placeboPart(it.s), ...act.map((a) => DissComponent(weigh: a.id, mg: w[a.id]))],
          targets: tg,
          concentrations: conc,
          reps: it.reps,
          locked: false,
          level: it.level,
          prepNote: null,
        );
        if (it.group == 'acc' || !p.accOn) {
          for (final a in act) {
            if (w[a.id]! < lim - 1e-9) {
              warnings.add('Accuracy ${_num(it.level)}% (${it.s.name}): ${jsToFixed(w[a.id]!, 1)} mg ${a.name} weighed into the vessel is below the minimum weight (${jsToFixed(lim, 1)} mg) — consider "Spike from stock" mode.');
            }
          }
        }
      }
      notes.add("Accuracy/Range: API weighed directly into the vessel together with one unit's placebo.");
    } else {
      // spiked from an accuracy stock; each level = one pipette, a diluted second stock where stock 1 cannot do it
      final a0 = act[0];
      double claimRatio(DissStrengthIn s) => or(s.labelClaim[a0.id], 0) / or(val.labelClaim[a0.id], 1);
      final rel = [for (final it in accItems) (it.level / 100) * claimRatio(it.s)];
      final plan = _planAccuracy(rel, g, or(overrides.accPipette100Ml, 0));
      final v100 = plan.v100;
      final d2 = plan.dil;
      final used2 = plan.takes.any((t) => t.second);
      double taken2 = 0;
      double taken1 = 0;
      for (var k = 0; k < accItems.length; k++) {
        final v = plan.takes[k].v * accItems[k].reps;
        if (plan.takes[k].second) {
          taken2 += v;
        } else {
          taken1 += v;
        }
      }
      final mk2 = used2 ? _flasksFor(taken2, d2!.toVolume) : 1.0;
      if (used2) taken1 += d2!.aliquot * mk2;
      Map<String, double> wPer(double v) => <String, double>{for (final a in act) a.id: _r1((or(val.labelClaim[a.id], 0) / eff[a.id]! / v100) * v)};
      final cap = jsMax([g.maxFlaskMl, 20.0]);
      final all = g.flasks.where((f) => f > 0).toList()..sort((a, b) => a.compareTo(b));
      final fl = all.where((f) => f <= cap).toList();
      if (fl.isEmpty && all.isNotEmpty) fl.add(all.first);
      bool under(double f) => act.any((a) => wPer(f)[a.id]! < lim - 1e-9);
      var bigV = or(overrides.accStockVolumeMl, 0);
      var tooSmall = false;
      if (!truthy(bigV)) {
        final ok = fl.where((f) => act.every((a) => wPer(f)[a.id]! <= g.apiMax + 1e-9)).toList();
        if (ok.isNotEmpty) {
          bigV = jsMax(ok);
        } else {
          final one = fl.where((f) => _flasksFor(taken1, f) == 1);
          bigV = one.isNotEmpty ? one.first : jsMax([...fl, 10.0]);
        }
        if (under(bigV)) {
          final up = all.where((f) => f > bigV && f <= jsMax([g.maxFlaskMl, 200.0])).toList();
          final enough = up.where((f) => !under(f)).toList();
          if (enough.isNotEmpty) {
            bigV = enough.first;
          } else {
            if (up.isNotEmpty) bigV = up.last;
            tooSmall = true;
          }
        }
      }
      final accW = wPer(bigV);
      final mk = _flasksFor(taken1, bigV);
      rawStocks['raw_AS-1'] = DissRawStock(id: 'raw_AS-1', code: 'ACC-STK-1', kind: 'acc', name: 'Accuracy Stock Solution 1', weights: accW, volumeMl: bigV, auto: false, fixed: true, makeTimes: mk, reps: 1);
      final sc = <String, double>{for (final a in act) a.id: (accW[a.id]! * eff[a.id]!) / bigV};
      if (used2) {
        add(
          id: 'sol_acc_dil',
          code: 'ACC-STK-2',
          name: 'Accuracy Stock Solution 2',
          group: 'stock',
          role: 'inter',
          finalVolume: d2!.toVolume,
          vessel: false,
          dilutionFactor: 1,
          note: '',
          components: [DissComponent(src: 'raw_AS-1', vol: d2.aliquot, pipette: _pipetteLabel(d2.aliquot, g))],
          targets: {},
          concentrations: {for (final a in act) a.id: (sc[a.id]! * 1000 * d2.aliquot) / d2.toVolume},
          reps: 1,
          locked: false,
          level: null,
          prepNote:
              '${_num(d2.aliquot)} mL of Accuracy Stock Solution 1 diluted to ${_num(d2.toVolume)} mL, for the levels that cannot be one pipette of Stock Solution 1 (below ${_num(_minPipette(g))} mL, or no pipette within 5%).',
        ).makeTimes = mk2;
        addUser('raw_AS-1', 'ACC-STK-2', d2.aliquot, mk2);
      }
      final off = <String>[];
      var over5 = false;
      for (var k = 0; k < accItems.length; k++) {
        final it = accItems[k];
        final take = plan.takes[k];
        final ratio = take.second ? d2!.ratio : 1.0;
        final conc = <String, double>{for (final a in act) a.id: (take.v * sc[a.id]!) / ratio / med * 1000 * dilF(it.s)};
        final actual = take.v / ratio / (v100 * claimRatio(it.s)) * 100;
        final dev = (actual - it.level).abs() / it.level * 100;
        final isOff = dev > 0.05;
        var code = it.code;
        var name = it.name;
        var level = it.level;
        if (isOff) {
          level = actual;
          final shown = _num(jsRound(actual * 10) / 10);
          if (it.group == 'range') code = 'RNG-$shown';
          name = '${it.name} — made at $shown%';
          off.add('${it.name} → $shown%');
          if (dev > 5) over5 = true;
        }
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
          components: [...placeboPart(it.s), DissComponent(src: take.second ? 'sol_acc_dil' : 'raw_AS-1', vol: take.v, pipette: _pipetteLabel(take.v, g))],
          targets: targetOf(it.s, level),
          concentrations: conc,
          reps: it.reps,
          locked: false,
          level: level,
          prepNote: null,
        );
        addUser(take.second ? 'sol_acc_dil' : 'raw_AS-1', code, take.v, it.reps);
      }
      notes.add(
          "Accuracy/Range: spiked from Accuracy Stock Solution 1, ${_num(v100)} mL = 100% of ${val.name}, one pipette per level, into the vessel with one unit's placebo.${used2 ? ' Levels that cannot be one pipette of it are taken from Accuracy Stock Solution 2 (${_num(d2!.aliquot)} → ${_num(d2.toVolume)} mL).' : ''}");
      if (off.isNotEmpty) {
        notes.add('Accuracy levels made off nominal so each is a single volumetric pipette (recovery is calculated against the amount added): ${off.join('; ')}.');
      }
      final over = act.where((a) => accW[a.id]! > g.apiMax).toList();
      if (over.isNotEmpty) {
        final vessel = [for (final it in accItems) for (final a in act) _r1(or(it.s.labelClaim[a.id], 0) * it.level / 100 / eff[a.id]!)];
        final inRange = vessel.every((x) => x >= lim - 1e-9 && x <= g.apiMax + 1e-9);
        final tail = inRange
            ? ' Each vessel would need ${_num(jsMin(vessel))}–${_num(jsMax(vessel))} mg, which is inside your weighing range, so "Weigh API into vessel" avoids the stock altogether.'
            : ' A larger 100 % pipette would make the stock weaker, but not lighter: the total weighed is set by the levels and replicates.';
        warnings.add(
            'Accuracy Stock Solution 1 (ACC-STK-1): ${over.map((a) => '${_num(accW[a.id]!)} mg ${a.name}').join(', ')} in ${_num(bigV)} mL (${act.map((a) => '${jsFixedStr(accW[a.id]! / bigV, 2)} mg/mL ${a.name}').join(', ')}) exceeds your maximum weight (${_num(g.apiMax)} mg) — check that it dissolves completely in the medium.$tail');
      }
      if (tooSmall) {
        final small = act.where((a) => accW[a.id]! < lim - 1e-9);
        warnings.add('Accuracy Stock Solution 1 (ACC-STK-1): ${small.map((a) => '${_num(accW[a.id]!)} mg ${a.name}').join(', ')} is below minimum weight (${_num(lim)} mg) even in the largest flask.');
      }
      final big = (plan.takes.map((t) => t.v).where((v) => v > 0.02 * med).toSet().toList())..sort((a, b) => a.compareTo(b));
      if (big.isNotEmpty) {
        warnings.add('Accuracy spike volume ${big.map((v) => '${_num(v)} mL').join(', ')} is more than 2% of the ${_num(med)} mL medium. Each vessel is filled with that much less medium so the volume stays correct, but the stock solvent becomes part of the medium — check it does not change the dissolution conditions.');
      }
      if (over5) warnings.add('Accuracy: some levels could not be made within 5% with one volumetric pipette — check the levels marked "made at".');
    }
  }

  // ---- robustness / filter / stability -------------------------------------------------------------------------
  if (p.robOn) {
    final d = p.robDConds * p.robDUnits;
    final h = p.robHConds * p.robHUnits;
    final both = d > 0 && h > 0;
    if (d > 0) {
      vessel(both ? 'ROB-1' : 'ROB', 'Robustness — dissolution parameters', 'rob', val, d,
          '${_s(p.robDConds)} condition${p.robDConds == 1 ? '' : 's'} × ${_s(p.robDUnits)} unit${p.robDUnits == 1 ? '' : 's'} (${_s(d)} vessels total).');
    }
    if (h > 0) {
      vessel(both ? 'ROB-2' : 'ROB', 'Robustness — chromatographic parameters', 'rob', val, h,
          '${_s(p.robHConds)} condition${p.robHConds == 1 ? '' : 's'} × ${_s(p.robHUnits)} unit${p.robHUnits == 1 ? '' : 's'} (${_s(h)} vessels total).');
    }
  }
  if (p.filtOn) {
    vessel('FILT', 'Filter study — dissolution sample', 'filt', val, p.filtUnits,
        'Evaluate ${_s(p.filtFilters)} filter${p.filtFilters == 1 ? '' : 's'} plus centrifuged control (${_s(p.filtUnits)} vessel${p.filtUnits == 1 ? '' : 's'}).');
  }
  if (p.stabOn) vessel('STAB', 'Solution stability — dissolution sample', 'stab', val, 1, null);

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
    if (rs.kind != 'acc') {
      double taken = 0;
      for (final u in volUsers[rs.id] ?? const <_User>[]) {
        taken = taken + u.vol * u.times;
      }
      rs.makeTimes = _flasksFor(taken, rs.volumeMl);
      if (rs.makeTimes > 1) notes.add('${rs.code} (${rs.name}): ${jsToFixed(taken, 1)} mL needed — prepare ${_s(rs.makeTimes)} flasks.');
    }
    checkOne(rs.id, rs.code, rs.name, rs.volumeMl, rs.makeTimes);
  }
  for (final s in solutions.values) {
    if (s.role != 'inter') continue;
    if (s.id.startsWith('sol_std')) {
      double taken = 0;
      for (final u in volUsers[s.id] ?? const <_User>[]) {
        taken = taken + u.vol * u.times;
      }
      s.makeTimes = _flasksFor(taken, s.finalVolume);
    }
    checkOne(s.id, s.code, s.name, s.finalVolume, s.makeTimes);
  }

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
    if (!s.vessel) flasksPerGroup[s.group] = (flasksPerGroup[s.group] ?? 0) + s.makeTimes;
  }
  final perBath = jsMax([1.0, dis.vesselsPerBath]);
  final summary = DissSummary(
    totalVessels: totalVessels,
    totalRuns: (totalVessels / perBath).ceilToDouble(),
    vesselsPerBath: perBath,
    mediumLitres: (totalVessels * med) / 1000,
    mediumPrepLitres: (totalVessels * med * 1.1) / 1000,
    vesselsPerGroup: vesselsPerGroup,
    flasksPerGroup: flasksPerGroup,
  );

  final standardMaterials = <DissStdMaterial>[];
  for (final rs in rawStocks.values) {
    for (final a in act) {
      final w = rs.weights[a.id] ?? 0;
      standardMaterials.add(DissStdMaterial(activeId: a.id, activeName: a.name, usage: '${rs.code} ${rs.name}', weighMg: w, nPreps: rs.makeTimes, totalMg: w * rs.makeTimes));
    }
  }
  if (nStd > 0 && dil.isEmpty) {
    for (final a in act) {
      standardMaterials.add(DissStdMaterial(
          activeId: a.id, activeName: a.name, usage: 'System suitability — standard solutions — weighed into flask', weighMg: null, nPreps: nStd, totalMg: nStd * or(req.std.weights[a.id], 0)));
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
    return DissUnitsPlacebo(strengthId: s.id, strengthName: s.name, unitsCount: units, placeboVessels: pv, totalPlaceboMg: pv * (placeboOf(s) ?? 0));
  }).where((u) => u.unitsCount > 0 || u.placeboVessels > 0).toList();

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
