// Pieces shared by the related-substances / validation calculators ported from LabQuants:
// lenient number reading, mean / SD / %RSD, the standard-preparation chain, status words and
// the impurity-table cell logic (RRF / CF, ND / BQL / VAL).
//
// Ported 1:1 from the TypeScript engine rsShared.ts (ChemBrain repo).
// Source corpus: exercised through the rs_* / filter_compat_* / swab_recovery corpora
// (labquants_capture/corpus), see rs_validation.dart, filter_compat.dart, swab_recovery.dart.
// Verification: test/engines/rs_shared_test.dart (unit checks) and the corpus tests of the
// engines built on top of it - identical match counts to the TS port.
//
// Pure Dart, no Flutter imports. Inputs stay dynamic (strings or numbers) exactly as typed.
import 'assay_std.dart' as std;

export 'assay_std.dart' show numOf, pos, mean, sd, listOf, at, mapOf, jsTrunc, jsToFixed;

const String complies = 'Complies';
const String doesNotComply = 'Does Not Comply';

bool isBlank(dynamic v) => v == null || v.toString().trim() == '';

double? rsdPct(List<double> v) {
  if (v.length < 2) return null;
  final m = std.mean(v);
  return m == 0 ? null : (std.sd(v) / m) * 100;
}

/// Readings typed into a list of cells: only the numeric ones count (a blank or text is a missing injection).
List<double> readings(dynamic cells, [bool positiveOnly = false]) {
  final out = <double>[];
  for (final c in std.listOf(cells)) {
    final x = std.numOf(c);
    if (x != null && (!positiveOnly || x > 0)) out.add(x);
  }
  return out;
}

/// Base / salt molecular-weight correction. A blank (or non-numeric) value counts as 1; a number that
/// is not positive is an error. The factor is base / salt.
({bool ok, double factor}) mwFactor(dynamic base, dynamic salt, [bool strict = false]) {
  final b = std.numOf(base);
  final s = std.numOf(salt);
  if (strict && (b == null) != (s == null)) return (ok: false, factor: 1);
  if ((b != null && b <= 0) || (s != null && s <= 0)) return (ok: false, factor: 1);
  return (ok: true, factor: (b ?? 1) / (s ?? 1));
}

// -- standard preparation ------------------------------------------------------

/// Dilution chain: a step is a (volume taken, made up to) pair. An empty pair is skipped, a half-filled one breaks the chain.
({List<double?> concs, bool ok}) chainConcs(double start, List<List<dynamic>> steps) {
  final concs = <double?>[];
  double cur = start;
  var ok = true;
  for (final s in steps) {
    final a = std.numOf(s[0]);
    final b = std.numOf(s[1]);
    if ((a == null && b == null) || !ok) {
      concs.add(null);
      continue;
    }
    if (!std.pos(a) || !std.pos(b)) {
      ok = false;
      concs.add(null);
      continue;
    }
    cur = (cur * a!) / b!;
    concs.add(cur);
  }
  return (concs: concs, ok: ok);
}

class StdPrep {
  final bool potencyOk;
  /// null when MW-I / MW-II are not positive.
  final double? mwFactor;
  /// After each step; steps that are not used stay null.
  final List<double?> stdStageConcs;
  /// The last stage of the chain, null while the preparation is incomplete.
  final double? stdConc;
  final bool chainOk;
  final double? stdMean;
  final double? stdSd;
  final double? stdRsd;
  final List<double?> bktRsds;
  StdPrep({
    required this.potencyOk,
    required this.mwFactor,
    required this.stdStageConcs,
    required this.stdConc,
    required this.chainOk,
    required this.stdMean,
    required this.stdSd,
    required this.stdRsd,
    required this.bktRsds,
  });
}

/// The standard front end shared by the related-substances and filter / swab calculators: working-standard
/// concentration (weight x potency x MW factor over the dilutions; [scale] 1000 reports ug/mL from mg), the
/// replicate standard injections and each bracketing injection's %RSD against them (as an extra injection).
StdPrep stdPrep(Map<String, dynamic> inp, [double scale = 1, bool strictMw = false, bool positiveAreas = false]) {
  final potency = std.numOf(inp['potency']);
  final mw = mwFactor(inp['mwBase'], inp['mwSalt'], strictMw);
  final wt = std.numOf(inp['stdWt']);
  final dil1 = std.numOf(inp['stdDil1']);
  final potencyOk = std.pos(potency);
  final double? stage1 = potencyOk && mw.ok && std.pos(wt) && std.pos(dil1)
      ? ((((wt! * potency!) / 100) * mw.factor) / dil1!) * scale
      : null;
  final ch = chainConcs(stage1 ?? 0, stage1 == null
      ? []
      : [
          [inp['stdMl2'], inp['stdDil2']],
          [inp['stdMl3'], inp['stdDil3']],
          [inp['stdMl4'], inp['stdDil4']],
        ]);
  final stdStageConcs = <double?>[stage1, ...(stage1 == null ? <double?>[null, null, null] : ch.concs)];
  double? stdConc = stage1;
  for (final c in ch.concs) {
    if (c != null) stdConc = c;
  }
  final chainOk = stage1 != null && ch.ok;
  final areas = readings(inp['stdAreas'], positiveAreas);
  return StdPrep(
    potencyOk: potencyOk,
    mwFactor: mw.ok ? mw.factor : null,
    stdStageConcs: stdStageConcs,
    stdConc: chainOk ? stdConc : null,
    chainOk: chainOk,
    stdMean: areas.isNotEmpty ? std.mean(areas) : null,
    stdSd: areas.isNotEmpty ? std.sd(areas) : null,
    stdRsd: rsdPct(areas),
    bktRsds: std.listOf(inp['bktAreas']).map((b) {
      final v = std.numOf(b);
      return !std.pos(v) ? null : rsdPct([...areas, v!]);
    }).toList(),
  );
}

/// Decimal places typed on the screen: whole numbers only (0.96 is 0), blank falls back to the default.
int decimals(dynamic v, int dflt) {
  final n = std.numOf(v);
  if (n == null) return dflt;
  final t = n.truncateToDouble();
  return (t < 0 ? 0.0 : (t > 10 ? 10.0 : t)).toInt();
}

/// NLT / NMT check; a limit that is blank or not positive is not applied.
bool within(double x, double? nlt, double? nmt) => (!std.pos(nlt) || x >= nlt!) && (!std.pos(nmt) || x <= nmt!);

// -- impurity table ------------------------------------------------------------

/// Impurity % of the sample: area against the standard, corrected by RRF (divide) or CF (multiply).
double impurityPct(double area, double stdMean, double stdConc, double sampleConc, double factor, dynamic type) {
  final base = (((area / stdMean) * stdConc) / sampleConc) * 100;
  return type == 'CF' ? base * factor : base / factor;
}

/// Reads one impurity cell: ND when there is no area, BQL when the result is under the LOQ, otherwise the value.
({String tag, double? pct}) impurityCell(
  dynamic areaRaw, {
  required double? stdMean,
  required double? stdConc,
  required double? sampleConc,
  required double? factor,
  required dynamic type,
  required double? loq,
  double scale = 1,
}) {
  if (stdMean == null || stdConc == null || sampleConc == null || factor == null) return (tag: '', pct: null);
  final a = std.numOf(areaRaw);
  if (a == null || a <= 0) return (tag: 'ND', pct: null);
  final pct = impurityPct(a, stdMean, stdConc, sampleConc, factor, type) * scale;
  if (std.pos(loq) && pct < loq!) return (tag: 'BQL', pct: null);
  return (tag: 'VAL', pct: pct);
}
