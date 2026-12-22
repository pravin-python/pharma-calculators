/// Form state and derived analysis of the Chromatographic Adjustments screen (USP <621> / Ph. Eur. 2.2.46).
/// No widgets here: the screen and its cards read [AdjustForm] and the [TabAnalysis] computed from it with the
/// engine in `engines/chrom_adjustments.dart`.
library;

import '../../engines/chrom_adjustments.dart';
import '../../ui/ui.dart' show parseNum;

enum ChromTab {
  iso('iso', 'Isocratic HPLC', '1. Isocratic HPLC Adjustments'),
  grd('grd', 'Gradient HPLC', '2. Gradient HPLC Adjustments'),
  gc('gc', 'Gas chromatography', '3. Gas Chromatography Adjustments'),
  tlc('tlc', 'Thin-layer chromatography', '4. Thin-Layer Chromatography Adjustments');

  const ChromTab(this.key, this.label, this.title);
  final String key, label, title;
  bool get isHplc => this == iso || this == grd;
}

String letter(int i) => String.fromCharCode(65 + i);

/// A parameter checked as a plain "monograph value -> allowed window".
class ParamRow {
  const ParamRow(this.key, this.label, this.unit, this.decimals, this.range);
  final String key, label, unit;
  final int decimals;
  final Range? Function(double mono) range;
}

final _ph = ParamRow('ph', 'pH of aqueous component', '', 2, phRange);
final _salt = ParamRow('salt', 'Buffer salt concentration', 'mM', 2, bufferSaltRange);

List<ParamRow> paramRows(ChromTab t, {required bool gcPacked, required bool fine}) => switch (t) {
      ChromTab.iso => [_ph, _salt, ParamRow('temp', 'Column temperature (isocratic ±10 °C)', '°C', 1, isoColumnTempRange)],
      ChromTab.grd => [
          _ph,
          _salt,
          ParamRow('temp', 'Column temperature (gradient ±5 °C)', '°C', 1, gradientColumnTempRange),
          ParamRow('rt', 'Principal peak retention time (unchanged column)', 'min', 2, retentionTimeRange),
        ],
      ChromTab.gc => [
          gcPacked
              ? ParamRow('dp', 'Particle size (packed)', 'µm', 1, gcParticleSizeRange)
              : ParamRow('df', 'Film thickness (capillary)', 'µm', 2, gcFilmThicknessRange),
          ParamRow('L', 'Column length', 'm', 2, gcColumnLengthRange),
          ParamRow('dc', 'Column internal diameter', 'mm', 3, gcInternalDiameterRange),
          ParamRow('T', 'Column / oven temperature', '°C', 1, gcOvenTempRange),
          ParamRow('ramp', 'Temperature ramp rate', '°C/min', 2, gcRampRateRange),
          ParamRow('hold', 'Temperature hold time', 'min', 2, gcHoldTimeRange),
          ParamRow('F', 'Carrier gas flow rate', 'mL/min', 3, gcFlowRateRange),
          ParamRow('inj', 'Injector temperature', '°C', 1, gcInjectorTempRange),
        ],
      ChromTab.tlc => [
          _ph,
          _salt,
          if (fine) ParamRow('vol', 'Application volume (fine-particle plate)', 'µL', 2, (m) => tlcApplicationVolumeRange(m, true)),
        ],
    };

/// Mobile phase composition input (isocratic HPLC and TLC).
class CompState {
  CompState(String batch) : this.of(['', ''], false, batch, '', null);
  CompState.of(this.amounts, this.ml, this.batch, this.proposed, this.picked);
  List<String> amounts;

  /// true: amounts are mL, false: percent.
  bool ml;
  String batch, proposed;

  /// The component the user picked to change; null lets the engine choose.
  int? picked;
}

class CompAnalysis {
  const CompAnalysis({required this.n, required this.total, required this.pct, required this.minorIdx, required this.mono, required this.proposed, required this.range, required this.within, required this.rebalance, required this.ranges});
  final int n;
  final double total;
  final List<double> pct;
  final int minorIdx;
  final double mono;
  final double? proposed;
  final Range? range;
  final bool? within;
  final Rebalance? rebalance;
  final List<Range> ranges;
}

CompAnalysis analyseComp(CompState c, {required bool tlc}) {
  final n = c.amounts.length;
  final q = [for (final a in c.amounts) parseNum(a) ?? 0.0];
  final total = q.fold<double>(0, (s, x) => s + x);
  final pct = c.ml ? [for (final x in q) total > 0 ? x / total * 100 : 0.0] : q;
  final minorIdx = minorComponentIndex(pct, c.picked);
  final mono = minorIdx < pct.length ? pct[minorIdx] : 0.0;
  final k = parseNum(c.proposed);
  final proposed = k == null ? null : (c.ml ? (total > 0 ? k / total * 100 : 0.0) : k);
  final range = mono > 0 ? (tlc ? tlcMinorComponentRange(mono, n) : isoMinorComponentRange(mono, n)) : null;
  final within = range != null && proposed != null ? inRange(range, proposed) : null;
  final rebalance = range != null && proposed != null && proposed > 0 ? rebalanceComposition(pct, minorIdx, proposed) : null;
  final ranges = range != null ? allComponentRanges(pct, minorIdx, range) : <Range>[];
  return CompAnalysis(n: n, total: total, pct: pct, minorIdx: minorIdx, mono: mono, proposed: proposed, range: range, within: within, rebalance: rebalance, ranges: ranges);
}

/// Everything the user typed.
class AdjustForm {
  AdjustForm() : isoComp = CompState('1000'), tlcComp = CompState('100');
  final Map<String, String> _v = {};
  final Map<String, bool> tpp = {};
  bool gcPacked = false, fine = true;
  CompState isoComp, tlcComp;

  String operator [](String k) => _v[k] ?? '';
  void operator []=(String k, String val) => _v[k] = val;
  double? num(String k) => parseNum(_v[k] ?? '');

  void reset() {
    _v.clear();
    tpp.clear();
    isoComp = CompState('1000');
    tlcComp = CompState('100');
  }

  void loadExample() {
    reset();
    _v.addAll(_exampleValues);
    gcPacked = false;
    fine = true;
    isoComp = CompState.of(['60', '30', '10'], false, '1000', '12', null);
    tlcComp = CompState.of(['70', '20', '10'], false, '100', '12', null);
  }
}

const _exampleValues = {
  'iso.ph.1': '3.0', 'iso.ph.2': '3.1',
  'iso.salt.1': '20', 'iso.salt.2': '22',
  'iso.temp.1': '30', 'iso.temp.2': '35',
  'iso.L1': '250', 'iso.L2': '150', 'iso.dc1': '4.6', 'iso.dc2': '2.1', 'iso.dp1': '5', 'iso.dp2': '3',
  'iso.f1': '1.0', 'iso.fprop': '0.35', 'iso.v1': '20',
  'grd.ph.1': '3.0', 'grd.ph.2': '3.1',
  'grd.salt.1': '20', 'grd.salt.2': '21',
  'grd.temp.1': '30', 'grd.temp.2': '33',
  'grd.rt.1': '5.0', 'grd.rt.2': '5.4',
  'grd.L1': '150', 'grd.L2': '100', 'grd.dc1': '4.6', 'grd.dc2': '2.1', 'grd.dp1': '3', 'grd.dp2': '2',
  'grd.f1': '1.0', 'grd.v1': '10',
  'grd.times': '0, 5, 15, 20, 25', 'grd.d0': '1.2', 'grd.d': '0.9',
  'gc.L.1': '30', 'gc.L.2': '25', 'gc.dc.1': '0.32', 'gc.dc.2': '0.25', 'gc.df.1': '0.25', 'gc.df.2': '0.4',
  'gc.T.1': '150', 'gc.T.2': '160', 'gc.ramp.1': '10', 'gc.ramp.2': '11', 'gc.hold.1': '5', 'gc.hold.2': '5.5',
  'gc.F.1': '1.5', 'gc.F.2': '2.0', 'gc.inj.1': '250', 'gc.inj.2': '255',
  'gc.dp.1': '150', 'gc.dp.2': '100',
  'tlc.ph.1': '3.0', 'tlc.ph.2': '3.1', 'tlc.salt.1': '20', 'tlc.salt.2': '21', 'tlc.vol.1': '5', 'tlc.vol.2': '0.8',
};

/// Column / flow / injection scaling of an HPLC tab.
class ColumnAnalysis {
  const ColumnAnalysis({this.l1, this.l2, this.dp1, this.dp2, this.dc1, this.dc2, this.f1, this.v1, this.dim, this.f2, this.v2});
  final double? l1, l2, dp1, dp2, dc1, dc2, f1, v1;
  final ColumnDimension? dim;
  final double? f2, v2;
}

class GradientAnalysis {
  const GradientAnalysis(this.times, this.scaled, this.dwell);
  final List<double> times, scaled;
  final DwellAdjustment? dwell;
}

class TabAnalysis {
  const TabAnalysis({required this.assessments, required this.overall, required this.failed, this.comp, this.col, this.gradient});
  final List<Assessment> assessments;
  final Overall overall;
  final int failed;
  final CompAnalysis? comp;
  final ColumnAnalysis? col;
  final GradientAnalysis? gradient;

  int get entered => assessments.length;
  Assessment? byKey(String k) {
    for (final a in assessments) {
      if (a.key == k) return a;
    }
    return null;
  }
}

TabAnalysis analyse(AdjustForm f, ChromTab t) {
  final comp = switch (t) {
    ChromTab.iso => analyseComp(f.isoComp, tlc: false),
    ChromTab.tlc => analyseComp(f.tlcComp, tlc: true),
    _ => null,
  };
  final col = t.isHplc ? _column(f, t) : null;
  final out = <Assessment>[];
  if (comp != null && comp.range != null && comp.proposed != null) {
    out.add(Assessment(
      key: 'minor',
      label: '${t == ChromTab.tlc ? 'Mobile phase solvent' : 'Mobile phase component'} ${letter(comp.minorIdx)} (minor)',
      proposed: comp.proposed!,
      range: comp.range!,
      within: comp.within == true,
      decimals: 2,
    ));
  }
  for (final r in paramRows(t, gcPacked: f.gcPacked, fine: f.fine)) {
    final m = f.num('${t.key}.${r.key}.1');
    final p = f.num('${t.key}.${r.key}.2');
    if (m == null || p == null) continue;
    final range = r.range(m);
    if (range != null) out.add(Assessment(key: r.key, label: r.label, proposed: p, range: range, within: inRange(range, p), decimals: r.decimals));
  }
  if (col != null) {
    final dim = _dimensionAssessment(f, t, col);
    if (dim != null) out.add(dim);
    if (t == ChromTab.iso) {
      final fp = f.num('iso.fprop');
      if (col.f1 != null && fp != null && col.dc1 != null && col.dc2 != null && col.dp1 != null && col.dp2 != null) {
        final range = isoFlowRange(col.f2!);
        out.add(Assessment(key: 'flow', label: 'Flow rate', proposed: fp, range: range, within: inRange(range, fp), decimals: 3));
      }
    }
  }
  final failed = out.where((a) => !a.within).length;
  return TabAnalysis(
    assessments: out,
    overall: overallVerdict(out.length, failed),
    failed: failed,
    comp: comp,
    col: col,
    gradient: t == ChromTab.grd ? _gradient(f, col!) : null,
  );
}

Assessment? _dimensionAssessment(AdjustForm f, ChromTab t, ColumnAnalysis c) {
  if (c.l1 == null || c.l2 == null || c.dp1 == null || c.dp2 == null) return null;
  if (c.l1 == c.l2 && c.dc1 == c.dc2 && c.dp1 == c.dp2) return null;
  final cd = c.dim!;
  return Assessment(
    key: 'dim',
    label: 'Column dimension (L/dp ratio)',
    proposed: cd.ldpDeviationPct,
    range: const Range(min: -25, max: 50, unit: '%', ruleText: 'L/dp must stay within -25 % to +50 % of the monograph column'),
    within: cd.overallPass,
    decimals: 1,
    note: 'L/dp dev: ${cd.ldpDeviationPct.toStringAsFixed(1)}% (-25% to +50%) — ${cd.verdictTitle}',
  );
}

ColumnAnalysis _column(AdjustForm f, ChromTab t) {
  double? g(String k) => f.num('${t.key}.$k');
  final l1 = g('L1'), l2 = g('L2'), dp1 = g('dp1'), dp2 = g('dp2'), dc1 = g('dc1'), dc2 = g('dc2'), f1 = g('f1'), v1 = g('v1');
  final dim = l1 != null && l2 != null && dp1 != null && dp2 != null
      ? columnDimension(l1: l1, l2: l2, dp1: dp1, dp2: dp2, isTppToSpp: f.tpp[t.key] ?? false, n1: g('n1'), n2: g('n2'), gradient: t == ChromTab.grd)
      : null;
  final f2 = f1 != null && dc1 != null && dc2 != null && dp1 != null && dp2 != null ? scaledFlowRate(f1, dc1, dc2, dp1, dp2) : null;
  final v2 = v1 != null && l1 != null && l2 != null && dc1 != null && dc2 != null ? scaledInjectionVolume(v1, l1, l2, dc1, dc2) : null;
  return ColumnAnalysis(l1: l1, l2: l2, dp1: dp1, dp2: dp2, dc1: dc1, dc2: dc2, f1: f1, v1: v1, dim: dim, f2: f2, v2: v2);
}

GradientAnalysis? _gradient(AdjustForm f, ColumnAnalysis c) {
  final f1 = c.f1, f2 = c.f2, l1 = c.l1, l2 = c.l2, dc1 = c.dc1, dc2 = c.dc2;
  if (f1 == null || f2 == null || l1 == null || l2 == null || dc1 == null || dc2 == null) return null;
  final times = [for (final s in f['grd.times'].split(',')) ?parseNum(s.trim())];
  if (times.isEmpty) return null;
  final scaled = scaledGradientTimes(times, f1, f2, l1, l2, dc1, dc2);
  final d0 = f.num('grd.d0'), d = f.num('grd.d');
  return GradientAnalysis(times, scaled, d0 != null && d != null ? dwellAdjustment(scaled, d0, d, f2) : null);
}
