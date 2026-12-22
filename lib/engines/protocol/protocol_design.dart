// Purpose : Validation-protocol "design" structure of the Assay / Dissolution / Related Substances / Residual Solvents
//           design sheets: which solutions the chosen studies need, their codes, names, replicate counts and order.
// Corpus  : corpus/{assay,diss,rs,gchs}_design.json (solution lists of the captured /v1/*/design responses).
// Result  : STRUCTURE ONLY (stocks / aliquots / flask sizing of the glassware optimiser are NOT here - see
//           lib/engines/design/*_design_solver.dart). Solution lists identical to the TS port; protocols built from
//           these lists match the live protocols in 47/160 cases (the live lists contain optimiser-made stocks);
//           built from the live lists the protocol text is 160/160 exact (protocol_text_test).
//
// Pure Dart.

import '../design/js_compat.dart';
import 'protocol_text.dart';

class DesignSolution extends ProtoSolution {
  DesignSolution({required super.code, required super.name, required super.group, required super.role, super.reps, super.makeTimes, super.level, this.finalVolumeMl});

  /// Final volume (mL) when it follows directly from the entered request.
  final double? finalVolumeMl;

  Map<String, dynamic> toJson() => {
        'code': code,
        'name': name,
        'group': group,
        'role': role,
        'reps': reps,
        'makeTimes': makeTimes,
        'level': level,
        'finalVolumeMl': finalVolumeMl,
      };
}

DesignSolution _sol(String code, String name, String group, String role, [double reps = 1, double? finalVolumeMl, Object? level]) =>
    DesignSolution(code: code, name: name, group: group, role: role, reps: reps, makeTimes: 1, finalVolumeMl: finalVolumeMl, level: level);

class Dilution {
  Dilution(this.aliquotMl, this.toVolumeMl);
  factory Dilution.fromJson(Map j) => Dilution(jd(j['aliquotMl']), jd(j['toVolumeMl']));
  final double aliquotMl;
  final double toVolumeMl;
}

List<Dilution> _dils(Object? v) => (v as List).map((e) => Dilution.fromJson(e as Map)).toList();

// ------------------------------------------------------------------------------------------------ assay

class AssayRequest implements AssayProtocolInput {
  AssayRequest.fromJson(Map j)
      : productName = js(j['productName']),
        actives = (j['actives'] as List).map((e) => js((e as Map)['name'])).toList(),
        strengthsFull = (j['strengths'] as List).map((e) => e as Map).toList(),
        valStrengthId = js(j['valStrengthId']),
        testRefActiveId = js(j['testRefActiveId']),
        testEquivMg = jd(j['testEquivMg']),
        testFlaskMl = jd(j['testFlaskMl']),
        testDilutions = _dils(j['testDilutions']),
        stdFlaskMl = jd(j['stdFlaskMl']),
        stdDilutions = _dils(j['stdDilutions']),
        impurityNames = (j['impurities'] as List).map((e) => js((e as Map)['name'])).toList(),
        p = j['params'] as Map,
        glassware = j['glassware'] as Map;
  @override
  final String productName;
  final List<String> actives;
  final List<Map> strengthsFull;
  @override
  final String valStrengthId;
  final String testRefActiveId;
  final double testEquivMg;
  final double testFlaskMl;
  final List<Dilution> testDilutions;
  final double stdFlaskMl;
  final List<Dilution> stdDilutions;
  final List<String> impurityNames;
  final Map p;
  final Map glassware;

  @override
  List<String> get activeNames => actives;
  @override
  List<({String id, String name})> get strengths => [for (final s in strengthsFull) (id: js(s['id']), name: js(s['name']))];
  @override
  List<double> get linLevels => jdl(p['linLevels']);
}

/// The solution list of an assay validation design (structure only).
List<DesignSolution> designAssay(AssayRequest req) {
  final p = req.p;
  final out = <DesignSolution>[];
  final strengths = req.strengths;
  String valName = '';
  {
    final f = strengths.where((s) => s.id == req.valStrengthId);
    if (f.isNotEmpty) {
      valName = f.first.name;
    } else if (strengths.isNotEmpty) {
      valName = strengths.first.name;
    }
  }
  final nStd = jb(p['sstOn']) ? jsMax([1, jd(p['sstCount'])]) : 1.0;
  final nd = req.stdDilutions.length;
  for (var i = 1; i <= nStd; i++) {
    if (nd == 0) {
      out.add(_sol('STD-$i', 'Standard Solution $i', 'sst', 'std', 1, req.stdFlaskMl));
      continue;
    }
    out.add(_sol('STD-STK-$i', 'Standard Stock $i', 'sst', 'stdStock', 1, req.stdFlaskMl));
    for (var j = 1; j < nd; j++) {
      out.add(_sol('STD-DIL-$i.$j', 'Standard Intermediate $i.$j', 'sst', 'std', 1, req.stdDilutions[j - 1].toVolumeMl));
    }
    out.add(_sol('STD-$i', 'Standard Solution $i', 'sst', 'std', 1, req.stdDilutions[nd - 1].toVolumeMl));
  }
  final testVol = req.testFlaskMl;
  final specSpike = jsNum(jd(p['specSpikePct']));
  if (jb(p['specOn'])) {
    if (jb(p['specPlacebo'])) out.add(_sol('PLACEBO', 'Placebo Blank ($valName)', 'spec', 'placebo', 1, testVol));
    for (var k = 0; k < req.impurityNames.length; k++) {
      out.add(_sol('IMP-STK-${k + 1}', '${req.impurityNames[k]} Stock', 'stock', 'impStock'));
      if (jb(p['specIndiv'])) out.add(_sol('IMP-${k + 1}', '${req.impurityNames[k]} Specificity ($specSpike%)', 'spec', 'indiv', 1, testVol));
    }
    out.add(_sol('SPEC-SPK', 'Spiked Sample ($specSpike%)', 'spec', 'spiked', 1, testVol));
  }
  if (jb(p['linOn'])) {
    out.add(_sol('LIN-STK', 'Linearity Stock', 'stock', 'linStock'));
    final lv = jdl(p['linLevels']);
    for (var k = 0; k < lv.length; k++) {
      out.add(_sol('LIN-${k + 1}', 'Linearity Level ${k + 1} (${jsNum(lv[k])}%)', 'lin', 'lin'));
    }
  }
  void perStr(bool on, String base, String label, double n) {
    final g = base.toLowerCase();
    if (on) {
      for (var k = 0; k < strengths.length; k++) {
        out.add(_sol('$base-${k + 1}', '$label — ${strengths[k].name} (${jsNum(n)} preps)', g, g, n, testVol));
      }
    } else {
      out.add(_sol(base, '$label — $valName (${jsNum(n)} preps)', g, g, n, testVol));
    }
  }

  if (jb(p['mpOn'])) perStr(jb(p['mpPerStrength']), 'MP', 'Method Precision', jd(p['mpCount']));
  if (jb(p['ipOn'])) perStr(jb(p['ipPerStrength']), 'IP', 'Intermediate Precision', jd(p['ipCount']));
  final sortedAcc = jdl(p['accLevels'])..sort((a, b) => a.compareTo(b));
  final accMode = js(p['accMode']);
  final accOn = jb(p['accOn']);
  final rangeOn = jb(p['rangeOn']);
  final accActive = accOn || rangeOn;
  final accReps = jd(p['accReps']);
  if (accActive && accMode == 'stock') out.add(_sol('ACC-STK', 'Accuracy Spiking Stock', 'stock', 'accStock'));
  if (accOn || (accMode != 'stock' && rangeOn)) {
    for (var k = 0; k < sortedAcc.length; k++) {
      out.add(_sol('ACC-${k + 1}', 'Accuracy ${jsNum(sortedAcc[k])}% (${jsNum(accReps)} preps)', 'acc', 'acc', accReps, testVol));
    }
  }
  if (rangeOn && sortedAcc.isNotEmpty) {
    final lo = sortedAcc.first;
    final hi = sortedAcc.last;
    final rc = jd(p['rangeCount']);
    for (final lv in lo == hi ? [lo] : [lo, hi]) {
      out.add(_sol('RNG-${jsNum(lv)}', 'Range ${jsNum(lv)}% (${jsNum(rc)} preps)', 'range', 'range', rc, testVol));
    }
  }
  if (accActive && jb(p['accPerStrengthCorners']) && sortedAcc.isNotEmpty) {
    var c = 0;
    for (final s in strengths) {
      if (s.id == req.valStrengthId) continue;
      c += 1;
      out.add(_sol('ACC-C$c', 'Accuracy Corner — ${s.name} at ${jsNum(sortedAcc.first)}% (${jsNum(accReps)} preps)', 'acc', 'acc', accReps, testVol));
    }
  }
  if (jb(p['robOn'])) {
    final n = jd(p['robConditions']) * jsMax([1, jd(p['robReps'])]);
    out.add(_sol('ROB', 'Robustness (${jsNum(n)} preps)', 'rob', 'rob', n, testVol));
  }
  if (jb(p['filtOn'])) {
    final ff = jd(p['filtFilters']);
    out.add(_sol('FILT', 'Filter Study (${jsNum(ff)} filters + centrifuged)', 'filt', 'filt', ff + 1, testVol));
  }
  if (jb(p['stabOn'])) out.add(_sol('STAB', 'Solution Stability Sample', 'stab', 'stab', 1, testVol));
  if (jb(p['cuOn'])) {
    final flasks = req.glassware['flasks'] == null ? <double>[] : jdl(req.glassware['flasks']);
    final maxFlask = jdn(req.glassware['maxFlaskMl']);
    final cuUnits = jd(p['cuUnits']);
    for (var k = 0; k < req.strengthsFull.length; k++) {
      final s = req.strengthsFull[k];
      final claim = jdn((s['labelClaims'] as Map)[req.testRefActiveId]);
      final direct = truthy(claim) && req.testEquivMg > 0 ? (claim! * req.testFlaskMl) / req.testEquivMg : 0.0;
      final nm = js(s['name']);
      if (req.testDilutions.isEmpty && truthy(direct) && flasks.contains(direct) && direct <= (maxFlask ?? double.infinity)) {
        out.add(_sol('CU-${k + 1}', 'Content Uniformity — $nm (${jsNum(cuUnits)} units individual)', 'cu', 'cu', cuUnits, direct));
        continue;
      }
      out.add(_sol('CU-${k + 1}-STK', 'Content Uniformity Stock — $nm (${jsNum(cuUnits)} units individual)', 'cu', 'cu', cuUnits));
      out.add(_sol('CU-${k + 1}', 'Content Uniformity — $nm (${jsNum(cuUnits)} units individual)', 'cu', 'cu', cuUnits));
    }
  }
  return out;
}

// ------------------------------------------------------------------------------------------------ dissolution

class DissRequest implements DissolutionProtocolInput {
  DissRequest.fromJson(Map j)
      : productName = js(j['productName']),
        activeNames = (j['actives'] as List).map((e) => js((e as Map)['name'])).toList(),
        strengths = [for (final s in (j['strengths'] as List)) (id: js((s as Map)['id']), name: js(s['name']))],
        valStrengthId = js(j['valStrengthId']),
        mediumVolumeMl = jd((j['diss'] as Map)['mediumVolumeMl']),
        p = j['params'] as Map;
  @override
  final String productName;
  @override
  final List<String> activeNames;
  @override
  final List<({String id, String name})> strengths;
  @override
  final String valStrengthId;
  final double mediumVolumeMl;
  final Map p;
  @override
  String get linLevelsStr => js(p['linLevelsStr']);
}

/// The solution list of a dissolution validation design (non-stock solutions).
List<DesignSolution> designDiss(DissRequest req) {
  final p = req.p;
  final out = <DesignSolution>[];
  String valName = '';
  {
    final f = req.strengths.where((s) => s.id == req.valStrengthId);
    if (f.isNotEmpty) {
      valName = f.first.name;
    } else if (req.strengths.isNotEmpty) {
      valName = req.strengths.first.name;
    }
  }
  final vol = req.mediumVolumeMl;
  if (jb(p['sstOn'])) {
    final n = jsMax([1, jd(p['sstN'])]);
    for (var i = 1; i <= n; i++) {
      out.add(_sol('STD-$i', 'Standard solution $i', 'sst', 'std'));
    }
  }
  if (jb(p['specOn'])) {
    for (var k = 0; k < req.strengths.length; k++) {
      out.add(_sol('PLACEBO-${k + 1}', 'Placebo — ${req.strengths[k].name}', 'spec', 'placebo', 1, vol));
    }
  }
  if (jb(p['linOn'])) {
    final lv = parsePositiveList(js(p['linLevelsStr']));
    for (var k = 0; k < lv.length; k++) {
      out.add(_sol('LIN-${k + 1}', 'Linearity level-${k + 1} (${jsNum(lv[k])}%)', 'lin', 'lin', 1, null, lv[k]));
    }
  }
  void perStr(bool on, String base, String label, double n) {
    final g = base.toLowerCase();
    if (on) {
      for (var k = 0; k < req.strengths.length; k++) {
        out.add(_sol('$base-${k + 1}', '$label — ${req.strengths[k].name}', g, 'vessel', n, vol));
      }
    } else {
      out.add(_sol(base, '$label — $valName', g, 'vessel', n, vol));
    }
  }

  if (jb(p['mpOn'])) perStr(jb(p['mpPerStr']), 'MP', 'Method precision', jd(p['mpN']));
  if (jb(p['ipOn'])) perStr(jb(p['ipPerStr']), 'IP', 'Intermediate precision', jd(p['ipN']));
  final acc = parsePositiveList(js(p['accLevelsStr']))..sort((a, b) => a.compareTo(b));
  final accReps = jd(p['accReps']);
  var accN = 0;
  if (jb(p['accOn'])) {
    for (final lv in acc) {
      accN += 1;
      out.add(_sol('ACC-$accN', 'Accuracy level-$accN (${jsNum(lv)}%)', 'acc', 'acc', accReps, vol, lv));
    }
  } else {
    accN = acc.length;
  }
  if (jb(p['accOn']) && acc.isNotEmpty) {
    for (final s in req.strengths) {
      if (s.id == req.valStrengthId) continue;
      accN += 1;
      out.add(_sol('ACC-$accN', 'Accuracy corner — ${s.name} (${jsNum(acc.first)}%)', 'acc', 'acc', accReps, vol, acc.first));
    }
  }
  if (jb(p['rangeOn']) && acc.isNotEmpty) {
    final rn = jd(p['rangeN']);
    for (final lv in acc.length > 1 ? [acc.first, acc.last] : acc) {
      out.add(_sol('RNG-${jsNum(lv)}', 'Range — ${jsNum(lv)}% level', 'range', 'acc', rn, vol, lv));
    }
  }
  if (jb(p['robOn'])) {
    out.add(_sol('ROB-1', 'Robustness — dissolution parameters', 'rob', 'vessel', jd(p['robDConds']) * jd(p['robDUnits']), vol));
    out.add(_sol('ROB-2', 'Robustness — chromatographic parameters', 'rob', 'vessel', jd(p['robHConds']) * jd(p['robHUnits']), vol));
  }
  if (jb(p['filtOn'])) out.add(_sol('FILT', 'Filter study — dissolution sample', 'filt', 'vessel', 1, vol));
  if (jb(p['stabOn'])) out.add(_sol('STAB', 'Solution stability — dissolution sample', 'stab', 'vessel', 1, vol));
  return out;
}

// ------------------------------------------------------------------------------------------------ related substances

class RsRequest implements RsProtocolInput {
  RsRequest.fromJson(Map j)
      : productName = js(j['productName']),
        impurityNames = (j['impurities'] as List).map((e) => js((e as Map)['name'])).toList(),
        st = j['studies'] as Map;
  @override
  final String productName;
  @override
  final List<String> impurityNames;
  final Map st;
  @override
  bool get sysPrecOn => jb(st['sysPrecOn']);
  @override
  double get sysPrecInj => jd(st['sysPrecInj']);
  @override
  List<double> get linLevels => jdl(st['linLevels']);
  @override
  double get recReps => jd(st['recReps']);
  @override
  double get mpReps => jd(st['mpReps']);
  @override
  double get mpPct => jd(st['mpPct']);
}

DesignSolution _rsSol(String code, String name, String role, String level) => DesignSolution(code: code, name: name, group: '', role: role, reps: 1, level: level, makeTimes: 1);

/// The injected solutions of a related-substances validation design (stocks / intermediates are not sized here).
List<DesignSolution> designRs(RsRequest req) {
  final st = req.st;
  final out = <DesignSolution>[];
  final loqOn = jb(st['loqOn']);
  if (loqOn) {
    out.add(_rsSol('LOQ', 'LOQ Solution', 'loqSol', 'LOQ'));
    out.add(_rsSol('LOD', 'LOD Solution', 'lodSol', 'LOD'));
  }
  if (jb(st['linOn'])) {
    final lv = jdl(st['linLevels']);
    for (var k = 0; k < lv.length; k++) {
      out.add(_rsSol('L${k + 1}', 'Linearity ${jsNum(lv[k])}%', 'linLevel', jsNum(lv[k])));
    }
  }
  if (jb(st['recOn'])) {
    var n = 0;
    if (loqOn) out.add(_rsSol('R0', 'Recovery LOQ (spiked sample)', 'recLevel', 'LOQ'));
    for (final lv in jdl(st['recLevels'])) {
      n += 1;
      out.add(_rsSol('R$n', 'Recovery ${jsNum(lv)}% (spiked sample)', 'recLevel', jsNum(lv)));
    }
  }
  if (jb(st['mpOn'])) out.add(_rsSol('MP', 'Method Precision — Spiked Test (${jsNum(jd(st['mpPct']))}%)', 'spike', jsNum(jd(st['mpPct']))));
  if (jb(st['indivOn'])) {
    final ip = jsNum(jd(st['indivPct']));
    for (var k = 0; k < req.impurityNames.length; k++) {
      out.add(_rsSol('ID-${k + 1}', '${req.impurityNames[k]} Individual Solution ($ip% of limit)', 'indivSol', ip));
    }
  }
  return out;
}

// ------------------------------------------------------------------------------------------------ residual solvents (GC-HS)

class GchsRequest implements GchsProtocolInput {
  GchsRequest.fromJson(Map j)
      : productName = js(j['productName']),
        solventNames = (j['solvents'] as List).map((e) => js((e as Map)['name'])).toList(),
        stdIndividual = jb((j['std'] as Map)['individual']),
        stdDilutions = _dils((j['std'] as Map)['dilutions']),
        p = j['params'] as Map;
  @override
  final String productName;
  @override
  final List<String> solventNames;
  final bool stdIndividual;
  final List<Dilution> stdDilutions;
  final Map p;
  @override
  String get linLevelsStr => js(p['linLevelsStr']);
  @override
  bool get loqOn => jb(p['loqOn']);
  @override
  double get sstVials => jd(p['sstVials']);
  @override
  double get specBlanks => jd(p['specBlanks']);
  @override
  double get loqVials => jd(p['loqVials']);
  @override
  double get lodVials => jd(p['lodVials']);
}

/// The injected solutions of a GC-HS residual-solvents design (dilution intermediates of the original designer are not
/// generated, so codes run 1..n over the solutions listed).
List<DesignSolution> designGchs(GchsRequest req) {
  final p = req.p;
  final out = <DesignSolution>[];
  void add(String prefix, String group, String role, String name, [double reps = 1, Object? level]) {
    final n = out.where((s) => s.group == group).length + 1;
    out.add(DesignSolution(code: '$prefix-$n', name: name, group: group, role: role, reps: reps, makeTimes: 1, level: level));
  }

  if (jb(p['sstOn'])) {
    final nd = req.stdDilutions.length;
    final n = jsMax([1, jd(p['sstN'])]);
    for (var i = 1; i <= n; i++) {
      if (req.stdIndividual && nd >= 1) add('WS', 'sst', 'std', 'Mixed standard stock $i');
      for (var j = 1; j < nd; j++) {
        add('WS', 'sst', 'std', 'Standard dilution $i.$j');
      }
      add('WS', 'sst', 'std', 'Standard solution $i');
    }
  }
  if (jb(p['specOn'])) {
    add('SP', 'spec', 'blank', 'Blank (diluent)');
    if (jb(p['specPlacebo'])) add('SP', 'spec', 'placebo', 'Placebo');
    add('SP', 'spec', 'sample', 'Sample (unspiked)');
    add('SP', 'spec', 'spiked', 'Sample spiked at 100% of each limit');
    if (jb(p['specIndiv'])) {
      for (final s in req.solventNames) {
        add('SP', 'spec', 'indiv', '$s — individual solution (100%)');
      }
    }
  }
  final loqOn = jb(p['loqOn']);
  if (loqOn) {
    final loqPct = jd(p['loqPct']);
    add('LQ', 'loq', 'loq', 'LOQ solution (${jsToFixed(loqPct, 1)}% of each limit)');
    add('LQ', 'loq', 'lod', 'LOD solution (${jsToFixed(loqPct * jd(p['lodRatio']), 1)}% of each limit)');
  }
  final lin = parsePositiveList(js(p['linLevelsStr']));
  if (jb(p['linOn'])) {
    if (loqOn) add('LN', 'lin', 'lin', 'Linearity level-1 (LOQ)', 1, 'LOQ');
    for (var k = 0; k < lin.length; k++) {
      add('LN', 'lin', 'lin', 'Linearity level-${k + 1 + (loqOn ? 1 : 0)} (${jsNum(lin[k])}%)', 1, lin[k]);
    }
  }
  if (jb(p['mpOn'])) {
    final sp = jb(p['mpSpiked']);
    add('MP', 'mp', sp ? 'spiked' : 'sample', sp ? 'Method precision — sample spiked at 100%' : 'Method precision — sample', jd(p['mpN']));
  }
  if (jb(p['ipOn'])) {
    final sp = jb(p['ipSpiked']);
    add('IP', 'ip', sp ? 'spiked' : 'sample', sp ? 'Intermediate precision — sample spiked at 100%' : 'Intermediate precision — sample', jd(p['ipN']));
  }
  final acc = parsePositiveList(js(p['accLevelsStr']));
  if (jb(p['accOn'])) {
    var n = 0;
    final reps = jd(p['accReps']);
    if (jb(p['accLoq']) && loqOn) add('AC', 'acc', 'spiked', 'Accuracy level-${++n} (LOQ)', reps, 'LOQ');
    for (final lv in acc) {
      add('AC', 'acc', 'spiked', 'Accuracy level-${++n} (${jsNum(lv)}%)', reps, lv);
    }
  }
  if (jb(p['rangeOn']) && acc.isNotEmpty) {
    final lv = acc.last;
    add('RG', 'range', 'spiked', 'Range — ${jsNum(lv)}% level', jd(p['rangeN']), lv);
  }
  if (jb(p['robOn'])) add('RB', 'rob', 'spiked', 'Robustness — sample spiked at 100%', jd(p['robConds']) * jsMax([1, jd(p['robReps'])]));
  if (jb(p['stabOn'])) add('SS', 'stab', 'spiked', 'Solution stability — sample spiked at 100%');
  return out;
}
