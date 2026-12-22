/// Request model of the three assay validation screens that share one layout: method precision, method precision
/// by recovery and the three-level solid-spike recovery. It is the form as typed (all text) and turns into the
/// request map `engines/assay_validation.dart` reads.
library;

import '../../../engines/assay_validation.dart';
import 'layout.dart';
import 'std_prep_form.dart';

enum AssayKind { methodPrecision, methodPrecisionRecovery, recoverySolid }

/// One preparation / set: the amount (sample weight or API added, mg) and the two injections.
typedef SetRow = List<String>;

/// Number of typed columns of a [SetRow]: amount, area 1, area 2.
const int setColumns = 3;

const List<String> levelLabels = ['50 %', '100 %', '150 %'];

SetRow blankSet() => blankCells(setColumns);

class AssayValidationForm {
  AssayValidationForm(this.kind) {
    clear();
  }

  final AssayKind kind;
  final StdPrepForm std = StdPrepForm();
  String avgWt = '';
  String labelClaim = '';
  String theoSampleWt = '';
  String sampleDil1 = '';
  String sampleMl2 = '';
  String sampleDil2 = '';
  String spikePotency = '';
  String spikeMwBase = '1';
  String spikeMwSalt = '1';
  String nlt = '';
  String nmt = '';
  String rsdNmt = '';
  String dpMean = '1';
  String dpRsd = '2';
  List<SetRow> preps = [];
  List<List<SetRow>> levels = [];

  bool get hasLevels => kind == AssayKind.recoverySolid;
  bool get isPrecision => kind == AssayKind.methodPrecision;
  bool get hasTheoreticalWeight => kind != AssayKind.methodPrecision;

  void clear() {
    std.load({});
    avgWt = labelClaim = theoSampleWt = sampleDil1 = sampleMl2 = sampleDil2 = spikePotency = nlt = nmt = rsdNmt = '';
    spikeMwBase = spikeMwSalt = '1';
    dpMean = '1';
    dpRsd = '2';
    preps = [for (var i = 0; i < 6; i++) blankSet()];
    levels = [for (final _ in levelLabels) [for (var i = 0; i < 3; i++) blankSet()]];
  }

  String get _amountKey => isPrecision ? 'wt' : 'apiAdded';

  SetRow _setOf(Object? m) {
    final s = m as Map;
    return ['${s[_amountKey] ?? ''}', '${s['area1'] ?? ''}', '${s['area2'] ?? ''}'];
  }

  /// Loads a request map (the shape of [toRequest]); keys it does not carry are blanked.
  void load(Map<String, dynamic> m) {
    clear();
    std.load(m);
    String s(String k, [String d = '']) => '${m[k] ?? d}';
    avgWt = s('avgWt');
    labelClaim = s('labelClaim');
    theoSampleWt = s('theoSampleWt');
    sampleDil1 = s('sampleDil1');
    sampleMl2 = s('sampleMl2');
    sampleDil2 = s('sampleDil2');
    spikePotency = s('spikePotency');
    spikeMwBase = s('spikeMwBase', '1');
    spikeMwSalt = s('spikeMwSalt', '1');
    nlt = s(isPrecision ? 'assayNlt' : 'recNlt');
    nmt = s(isPrecision ? 'assayNmt' : 'recNmt');
    rsdNmt = s('rsdNmt');
    dpMean = s('dpMean', '1');
    dpRsd = s('dpRsd', '2');
    if (m['preps'] != null) preps = [for (final p in m['preps'] as List) _setOf(p)];
    if (m['levels'] != null) {
      levels = [
        for (final l in m['levels'] as List) [for (final p in (l as Map)['sets'] as List) _setOf(p)],
      ];
    }
  }

  Map<String, dynamic> _setBody(SetRow r) => {_amountKey: r[0], 'area1': r[1], 'area2': r[2]};

  /// The request map for the engine.
  Map<String, dynamic> toRequest() => {
        ...std.toMap(),
        'avgWt': avgWt,
        'labelClaim': labelClaim,
        'sampleDil1': sampleDil1,
        'sampleMl2': sampleMl2,
        'sampleDil2': sampleDil2,
        'dpMean': dpMean,
        'dpRsd': dpRsd,
        'rsdNmt': rsdNmt,
        if (isPrecision) ...{'assayNlt': nlt, 'assayNmt': nmt},
        if (!isPrecision) ...{
          'theoSampleWt': theoSampleWt,
          'spikePotency': spikePotency,
          'spikeMwBase': spikeMwBase,
          'spikeMwSalt': spikeMwSalt,
          'recNlt': nlt,
          'recNmt': nmt,
        },
        if (!hasLevels) 'preps': [for (final p in preps) _setBody(p)],
        if (hasLevels)
          'levels': [
            for (final (i, sets) in levels.indexed) {'label': levelLabels[i], 'sets': [for (final p in sets) _setBody(p)]},
          ],
      };

  Map<String, dynamic> run() {
    final req = toRequest();
    return switch (kind) {
      AssayKind.methodPrecision => methodPrecision(req),
      AssayKind.methodPrecisionRecovery => assayMpRecovery(req),
      AssayKind.recoverySolid => assayRecoverySolid(req),
    };
  }
}
