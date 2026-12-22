// ICH Q3C residual solvents: concentration limits (Option 1 fixed table, Option 2a product-dose limit, Option 2b
// ingredient summation). Dart port of the TypeScript engine `ichQ3c.ts` (+ data/ichSolvents.ts ->
// data/ich_solvents.dart), pinned against the LabQuants `ich_q3c` calculator. Pure Dart, no Flutter imports.
//
// Quirks kept on purpose: the Option 2 limit is PDE / dose x 1000 with the dose number as typed (the g / mg switch
// only changes how Option 2b component masses are read); Class 1 solvents keep their table limit in every option.
//
// Source corpus: ich_q3c.json (220 cases) -> test_fixtures/ich_q3c.json (+ q3c_solvents.json, the 63-row table).
// Verification: test/engines/ich_q3c_test.dart - 220/220 (as the TypeScript port).
import 'data/ich_solvents.dart';
import 'js_compat_b.dart';

export 'data/ich_solvents.dart' show Q3cSolvent, q3cSolvents, findQ3cSolvent;

const String msgDose = 'Please enter a valid daily dose > 0';

class Q3cComponentInput {
  const Q3cComponentInput({required this.name, required this.raw, required this.concs});

  final String name;

  /// Component weight per unit (g mode: share of the dose; mg mode: mg of the component).
  final String raw;

  /// Residual solvent per component, ppm, by solvent name.
  final Map<String, String> concs;

  factory Q3cComponentInput.fromJson(Map<String, dynamic> j) => Q3cComponentInput(
        name: (j['name'] ?? '').toString(),
        raw: (j['raw'] ?? '').toString(),
        concs: {for (final e in ((j['concs'] as Map?) ?? const {}).entries) e.key.toString(): (e.value ?? '').toString()},
      );
}

class Q3cInput {
  const Q3cInput({required this.dose, required this.option, required this.unit, required this.solvents, this.components});

  final String dose;

  /// 'option1' | 'option2a' | 'option2b'
  final String option;

  /// 'g' | 'mg'
  final String unit;
  final List<String> solvents;
  final List<Q3cComponentInput>? components;

  factory Q3cInput.fromJson(Map<String, dynamic> j) => Q3cInput(
        dose: (j['dose'] ?? '').toString(),
        option: (j['option'] ?? 'option1').toString(),
        unit: (j['unit'] ?? 'g').toString(),
        solvents: ((j['solvents'] as List?) ?? const []).map((e) => e.toString()).toList(),
        components: (j['components'] as List?)?.map((c) => Q3cComponentInput.fromJson(c as Map<String, dynamic>)).toList(),
      );
}

class Q3cRow {
  const Q3cRow({
    required this.solvent,
    required this.limit,
    required this.actual,
    required this.intake,
    required this.pass,
    required this.showPassFail,
    required this.contributions,
  });
  final Q3cSolvent solvent;
  final double limit, actual, intake;
  final bool pass, showPassFail;
  final Map<String, double> contributions;

  double? get pde => solvent.pde;

  Map<String, dynamic> toJson() => {
        'key': solvent.name,
        'solvent': {
          'name': solvent.name,
          'class': solvent.cls,
          'pde': solvent.pde,
          'limit': solvent.limit,
          'concern': solvent.concern,
        },
        'limit': limit,
        'actual': actual,
        'intake': intake,
        'pde': solvent.pde,
        'pass': pass,
        'showPassFail': showPassFail,
        'contributions': contributions,
      };
}

class Q3cComponentOut {
  const Q3cComponentOut({required this.name, required this.mass, required this.unitMass, required this.concs});
  final String name;
  final double mass;
  final double? unitMass;
  final Map<String, double> concs;
  Map<String, dynamic> toJson() => {'name': name, 'mass': mass, 'unitMass': unitMass, 'concs': concs};
}

class Q3cResult {
  const Q3cResult.error(String message)
      : ok = false,
        error = message,
        results = const [],
        passed = 0,
        failed = 0,
        components = const [];
  const Q3cResult.success({required this.results, required this.passed, required this.failed, required this.components})
      : ok = true,
        error = null;
  final bool ok;
  final String? error;
  final List<Q3cRow> results;
  final int passed, failed;
  final List<Q3cComponentOut> components;

  Map<String, dynamic> toJson() => ok
      ? {
          'results': results.map((r) => r.toJson()).toList(),
          'passed': passed,
          'failed': failed,
          'components': components.map((c) => c.toJson()).toList(),
        }
      : {'error': error};
}

double _numOr0(String? s) => parseCell(s) ?? 0;

Q3cResult calcQ3c(Q3cInput input) {
  final dose = parseCell(input.dose);
  if (dose == null || !(dose > 0)) return const Q3cResult.error(msgDose);

  final summation = input.option == 'option2b';
  final solvents = input.solvents.map(findQ3cSolvent).whereType<Q3cSolvent>().toList();

  // Option 2b: component masses and the per-solvent summation.
  final comps = summation ? (input.components ?? const <Q3cComponentInput>[]) : const <Q3cComponentInput>[];
  final unitG = input.unit == 'g';
  final rawSum = comps.fold<double>(0, (a, c) => a + _numOr0(c.raw));
  final compOut = comps.map((c) {
    final raw = _numOr0(c.raw);
    final mass = unitG ? (rawSum > 0 ? (dose * raw) / rawSum : 0.0) : raw;
    final concs = <String, double>{};
    for (final s in solvents) {
      concs[s.name] = _numOr0(c.concs[s.name]);
    }
    return Q3cComponentOut(name: c.name, mass: mass, unitMass: unitG ? raw : null, concs: concs);
  }).toList();

  final results = solvents.map((s) {
    final pde = s.pde;
    final limit = (input.option == 'option1' || pde == null) ? s.limit : (pde / dose) * 1000;
    final contributions = <String, double>{};
    var intake = 0.0;
    if (summation) {
      for (final c in compOut) {
        final conc = c.concs[s.name] ?? 0;
        final part = (conc * c.mass) / 1000;
        if (part > 0) {
          contributions[c.name] = part;
          intake += part;
        }
      }
    }
    final actual = summation ? (intake / dose) * 1000 : 0.0;
    return Q3cRow(
      solvent: s,
      limit: limit,
      actual: actual,
      intake: intake,
      pass: actual <= limit,
      showPassFail: summation,
      contributions: contributions,
    );
  }).toList();

  final passed = summation ? results.where((r) => r.pass).length : 0;
  final failed = summation ? results.length - passed : 0;
  return Q3cResult.success(results: results, passed: passed, failed: failed, components: compOut);
}
