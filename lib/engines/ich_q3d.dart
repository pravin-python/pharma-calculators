// ICH Q3D elemental impurities: concentration limits per route (Option 1 on a fixed 10 g dose, Option 2a on the
// product dose, Option 2b ingredient summation, Option 3 finished-product measurement). Dart port of the
// TypeScript engine `ichQ3d.ts` (+ data/ichElements.ts -> data/ich_elements.dart), pinned against the LabQuants
// `ich_q3d` calculator. PDE in ug/day, concentrations in ug/g. Pure Dart, no Flutter imports.
//
// Source corpus: ich_q3d.json (240 cases) -> test_fixtures/ich_q3d.json.
// Verification: test/engines/ich_q3d_test.dart - 240/240 (as the TypeScript port).
import 'data/ich_elements.dart';
import 'js_compat_b.dart';

export 'data/ich_elements.dart' show Q3dElement, q3dElements, findQ3dElement;

const String msgDoseQ3d = 'Please enter a valid daily dose > 0';
const String msgIntake = 'Enter a valid Maximum Daily Intake > 0 in Step 3';
const String msgWeights = 'Enter component weights > 0 in Step 2';

/// Option 1 limits assume this fixed daily dose (g).
const double option1DoseG = 10;

class Q3dComponentInput {
  const Q3dComponentInput({required this.name, required this.wt, required this.concs});

  final String name;

  /// Weight per unit (g).
  final String wt;
  final Map<String, String> concs;

  factory Q3dComponentInput.fromJson(Map<String, dynamic> j) => Q3dComponentInput(
        name: (j['name'] ?? '').toString(),
        wt: (j['wt'] ?? '').toString(),
        concs: {for (final e in ((j['concs'] as Map?) ?? const {}).entries) e.key.toString(): (e.value ?? '').toString()},
      );
}

class Q3dInput {
  const Q3dInput({required this.option, required this.route, required this.dose, required this.elements, this.components, this.measured});

  /// 'option1' | 'option2a' | 'option2b' | 'option3'
  final String option;

  /// 'oral' | 'parenteral' | 'inhalation'
  final String route;
  final String dose;
  final List<String> elements;
  final List<Q3dComponentInput>? components;

  /// Option 3: measured concentration per element (ug/g).
  final Map<String, String>? measured;

  factory Q3dInput.fromJson(Map<String, dynamic> j) => Q3dInput(
        option: (j['option'] ?? 'option1').toString(),
        route: (j['route'] ?? 'oral').toString(),
        dose: (j['dose'] ?? '').toString(),
        elements: ((j['elements'] as List?) ?? const []).map((e) => e.toString()).toList(),
        components: (j['components'] as List?)?.map((c) => Q3dComponentInput.fromJson(c as Map<String, dynamic>)).toList(),
        measured: (j['measured'] as Map?)?.map((k, v) => MapEntry(k.toString(), (v ?? '').toString())),
      );
}

class Q3dRow {
  const Q3dRow({
    required this.element,
    required this.limit,
    required this.actual,
    required this.intake,
    required this.pde,
    required this.pass,
    required this.showPassFail,
    required this.contributions,
  });
  final String element;
  final double limit, actual, intake, pde;
  final bool pass, showPassFail;
  final Map<String, double> contributions;
  Map<String, dynamic> toJson() => {
        'element': element,
        'limit': limit,
        'actual': actual,
        'intake': intake,
        'pde': pde,
        'pass': pass,
        'showPassFail': showPassFail,
        'contributions': contributions,
      };
}

class Q3dComponentOut {
  const Q3dComponentOut({required this.name, required this.mass, required this.concs});
  final String name;
  final double mass;
  final Map<String, double> concs;
  Map<String, dynamic> toJson() => {'name': name, 'mass': mass, 'concs': concs};
}

class Q3dResult {
  const Q3dResult.error(String message)
      : ok = false,
        error = message,
        results = const [],
        passed = 0,
        failed = 0,
        components = const [];
  const Q3dResult.success({required this.results, required this.passed, required this.failed, required this.components})
      : ok = true,
        error = null;
  final bool ok;
  final String? error;
  final List<Q3dRow> results;
  final int passed, failed;
  final List<Q3dComponentOut> components;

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

Q3dResult calcQ3d(Q3dInput input) {
  final dose = parseCell(input.dose);
  final summation = input.option == 'option2b';
  if (dose == null || !(dose > 0)) return Q3dResult.error(summation ? msgIntake : msgDoseQ3d);

  final elements = input.elements.map(findQ3dElement).whereType<Q3dElement>().toList();

  final comps = summation ? (input.components ?? const <Q3dComponentInput>[]) : const <Q3dComponentInput>[];
  final wtSum = comps.fold<double>(0, (a, c) => a + _numOr0(c.wt));
  if (summation && !(wtSum > 0)) return const Q3dResult.error(msgWeights);
  final compOut = comps.map((c) {
    final concs = <String, double>{};
    for (final e in elements) {
      concs[e.symbol] = _numOr0(c.concs[e.symbol]);
    }
    return Q3dComponentOut(name: c.name, mass: (dose * _numOr0(c.wt)) / wtSum, concs: concs);
  }).toList();

  final measuring = input.option == 'option3';
  final limitDose = input.option == 'option1' ? option1DoseG : dose;
  final results = elements.map((e) {
    final pde = e.pde(input.route);
    final limit = pde / limitDose;
    final contributions = <String, double>{};
    var intake = 0.0;
    var actual = 0.0;
    if (summation) {
      for (final c in compOut) {
        final part = (c.concs[e.symbol] ?? 0) * c.mass;
        if (part > 0) {
          contributions[c.name] = part;
          intake += part;
        }
      }
      actual = intake / dose;
    } else if (measuring) {
      actual = _numOr0(input.measured?[e.symbol]);
      intake = actual * dose;
    }
    return Q3dRow(
      element: e.symbol,
      limit: limit,
      actual: actual,
      intake: intake,
      pde: pde,
      pass: actual <= limit,
      showPassFail: summation || measuring,
      contributions: contributions,
    );
  }).toList();

  final counted = summation || measuring;
  final passed = counted ? results.where((r) => r.pass).length : 0;
  final failed = counted ? results.length - passed : 0;
  return Q3dResult.success(results: results, passed: passed, failed: failed, components: compOut);
}
