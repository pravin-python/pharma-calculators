// Shared front end of the LabQuants assay / recovery / linearity calculators:
// working-standard preparation chain, replicate standard injections (mean / SD /
// %RSD) and bracketing standards, plus small numeric helpers.
//
// Ported 1:1 from the TypeScript engine assayStd.ts (ChemBrain repo).
// Source corpus: labquants_capture/corpus (assay_method_precision, assay_mp_recovery,
// assay_recovery_solid, dissolution_recovery_*, liquid_assay_hplc, linearity_assay_diss).
// Verification: see test/engines/assay_validation_test.dart and the other group tests
// (exact numeric parity with the captured live LabQuants responses).
//
// Pure Dart, no Flutter imports. Inputs are Map<String, dynamic> exactly as the
// screen / API request holds them (strings or numbers); results are Maps / small
// typed classes with toJson().
import 'dart:math' as math;

/// A typed value as a number; blank or not a finite number is null (JS `Number()` semantics).
double? numOf(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.isFinite ? v.toDouble() : null;
  final t = v.toString().trim();
  if (t.isEmpty) return null;
  double? n = double.tryParse(t);
  if (n == null) {
    final m = RegExp(r'^0([xXbBoO])([0-9a-fA-F]+)$').firstMatch(t);
    if (m != null) {
      final radix = {'x': 16, 'b': 2, 'o': 8}[m.group(1)!.toLowerCase()]!;
      final i = int.tryParse(m.group(2)!, radix: radix);
      if (i != null) n = i.toDouble();
    }
  }
  if (n == null || !n.isFinite) return null;
  return n;
}

bool pos(double? v) => v != null && v > 0;

double mean(List<double> v) {
  double s = 0;
  for (final x in v) {
    s += x;
  }
  return s / v.length;
}

/// Sample standard deviation (n - 1); 0 for a single value.
double sd(List<double> v) {
  if (v.length < 2) return 0;
  final m = mean(v);
  double s = 0;
  for (final b in v) {
    s += (b - m) * (b - m);
  }
  return math.sqrt(s / (v.length - 1));
}

double? rsdOf(List<double> v) {
  if (v.isEmpty) return null;
  final m = mean(v);
  return m == 0 ? null : (sd(v) / m) * 100;
}

/// Safe list access (a missing / non-list value is an empty list).
List<dynamic> listOf(dynamic v) => v is List ? v : const [];

/// Safe element access (out of range reads as undefined = null).
dynamic at(dynamic list, int i) {
  if (list is List && i >= 0 && i < list.length) return list[i];
  return null;
}

/// Safe map access.
Map<String, dynamic> mapOf(dynamic v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

double jsTrunc(double v) => v.truncateToDouble();

/// JavaScript `Number.prototype.toFixed` (negative zero prints as 0).
String jsToFixed(double v, int d) {
  if (v == 0) v = 0.0;
  if (v.isNaN) return 'NaN';
  if (v.isInfinite) return v < 0 ? '-Infinity' : 'Infinity';
  return v.toStringAsFixed(d);
}

/// Two-sided 95 % Student t for df = 1..30, then the normal-ish tail values.
const List<double> _t95 = [
  12.706204736432095, 4.302652729911275, 3.182446305284263, 2.7764451051977987, 2.5705818366147395,
  2.4469118487916806, 2.3646242510102993, 2.306004135033371, 2.2621571627409915, 2.2281388519649385,
  2.200985160082949, 2.1788128296634177, 2.160368656461013, 2.1447866879169273, 2.131449545559323,
  2.1199052992210112, 2.109815577833317, 2.10092204024096, 2.093024054408263, 2.0859634472658364,
  2.079613844727662, 2.0738730679040147, 2.0686576104190406, 2.0638985616280205, 2.059538552753294,
  2.055529438642871, 2.0518305164802833, 2.048407141795244, 2.045229642132703, 2.0422724563012373,
];

double t95(int df) {
  if (df < 1) return double.nan;
  if (df <= 30) return _t95[df - 1];
  if (df <= 40) return 2.0422724563012373 - ((df - 30) / 10) * (2.0422724563012373 - 2.021075390306273);
  if (df <= 60) return 2.021075390306273 - ((df - 40) / 20) * (2.021075390306273 - 2.000297822012);
  if (df <= 120) return 2.000297822012 - ((df - 60) / 60) * (2.000297822012 - 1.979930405052777);
  return 1.959963984540054;
}

/// Round to a number of decimal places and print it fixed (the "reported" values).
String? fixed(double? v, double? dp, [int fallback = 1]) {
  if (v == null || !v.isFinite) return null;
  final int d = dp == null ? fallback : math.max(0.0, math.min(10.0, dp.floorToDouble())).toInt();
  return jsToFixed(v, d);
}

// -- the standard preparation ------------------------------------------------

class StdPrepResult {
  final double? mwFactor;
  final double? stdConc;
  final List<double?> stdStageConcs;
  final double? stdMean;
  final double? stdSd;
  final double? stdRsd;
  final List<double?> bktRsds;
  StdPrepResult({
    required this.mwFactor,
    required this.stdConc,
    required this.stdStageConcs,
    required this.stdMean,
    required this.stdSd,
    required this.stdRsd,
    required this.bktRsds,
  });

  Map<String, dynamic> toJson() => {
        'mwFactor': mwFactor,
        'stdConc': stdConc,
        'stdStageConcs': stdStageConcs,
        'stdMean': stdMean,
        'stdSd': stdSd,
        'stdRsd': stdRsd,
        'bktRsds': bktRsds,
      };
}

/// Salt/base factor: base / salt molecular weight, when both are given.
double? mwFactorOf(dynamic base, dynamic salt) {
  final b = numOf(base);
  final s = numOf(salt);
  if (b == null && s == null) return 1;
  return pos(b) && pos(s) ? b! / s! : null;
}

/// A dilution stage pair: both blank (skipped), both positive (used), anything else is incomplete.
String stage(dynamic ml, dynamic dil) {
  final a = numOf(ml);
  final b = numOf(dil);
  if ((a == null && b == null) || (a == 0 && b == 0)) return 'skip';
  return pos(a) && pos(b) ? 'ok' : 'bad';
}

/// Salt/base factor where a blank or unreadable molecular weight counts as 1; null if one is not positive.
double? mwFactorLenient(dynamic base, dynamic salt) {
  final b = numOf(base) ?? 1;
  final s = numOf(salt) ?? 1;
  return b > 0 && s > 0 ? b / s : null;
}

/// `liquid` is the liquid-assay flavour: a blank molecular weight counts as 1, and a zero
/// injection is left out of the standard statistics (the other calculators keep it).
StdPrepResult standardPrep(Map<String, dynamic> r, {bool liquid = false}) {
  final mwFactor = liquid ? mwFactorLenient(r['mwBase'], r['mwSalt']) : mwFactorOf(r['mwBase'], r['mwSalt']);
  final wt = numOf(r['stdWt']);
  final potency = numOf(r['potency']);
  final d1 = numOf(r['stdDil1']);
  final stages = <double?>[null, null, null, null];
  double? conc;
  if (pos(wt) && pos(potency) && pos(d1) && mwFactor != null) {
    conc = (((wt! * potency!) / 100) * mwFactor) / d1!;
    stages[0] = conc;
    final pairs = [
      [r['stdMl2'], r['stdDil2']],
      [r['stdMl3'], r['stdDil3']],
      [r['stdMl4'], r['stdDil4']],
    ];
    for (var i = 0; i < pairs.length; i++) {
      if (conc == null) continue;
      final k = stage(pairs[i][0], pairs[i][1]);
      if (k == 'skip') continue;
      if (k == 'bad') {
        conc = null;
        continue;
      }
      conc = (conc * numOf(pairs[i][0])!) / numOf(pairs[i][1])!;
      stages[i + 1] = conc;
    }
  }
  final areas = <double>[];
  for (final a in listOf(r['stdAreas'])) {
    final x = numOf(a);
    if (liquid ? pos(x) : x != null) areas.add(x!);
  }
  final m = areas.isNotEmpty ? mean(areas) : null;
  final bkt = listOf(r['bktAreas']).map(numOf).toList();
  return StdPrepResult(
    mwFactor: mwFactor,
    stdConc: conc,
    stdStageConcs: stages,
    stdMean: m,
    stdSd: areas.isNotEmpty ? sd(areas) : null,
    stdRsd: areas.isNotEmpty ? rsdOf(areas) : null,
    bktRsds: bkt.map((b) => pos(b) ? rsdOf([...areas, b!]) : null).toList(),
  );
}

/// Combined dilution factor: first volume times each (made up to / taken) stage; null when a stage is incomplete.
double? sampleFactor(dynamic dil1, List<List<dynamic>> steps) {
  final d1 = numOf(dil1);
  if (!pos(d1)) return null;
  double f = d1!;
  for (final s in steps) {
    final k = stage(s[0], s[1]);
    if (k == 'skip') continue;
    if (k == 'bad') return null;
    f *= numOf(s[1])! / numOf(s[0])!;
  }
  return f;
}
