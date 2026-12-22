/// Cards shared by the tabs of the Chromatographic Adjustments screen: verdict banner, the monograph/proposed
/// parameter table, and the mobile phase composition editor.
library;

import 'package:flutter/material.dart';

import '../../engines/chrom_adjustments.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import 'chrom_adjustments_model.dart';

/// "Within" / "Outside" chip for an assessment, or a dash when it was not assessed.
class ResultBadge extends StatelessWidget {
  const ResultBadge(this.assessment, {super.key});
  final Assessment? assessment;
  @override
  Widget build(BuildContext context) => assessment == null
      ? const Text('-')
      : VerdictChip(assessment!.within ? Verdict.pass : Verdict.fail, label: assessment!.within ? 'Within' : 'Outside');
}

/// The "Proposed changes status" banner.
class StatusBanner extends StatelessWidget {
  const StatusBanner(this.a, {super.key});
  final TabAnalysis a;
  @override
  Widget build(BuildContext context) {
    final o = a.overall;
    final kind = switch (o.tone) { 'fail' => BannerKind.error, 'single' => BannerKind.success, 'multi' => BannerKind.warning, _ => BannerKind.info };
    final counts = a.entered == 0 ? '' : '  (${a.entered} entered, ${a.entered - a.failed} pass${a.failed > 0 ? ', ${a.failed} fail' : ''})';
    return InfoBanner('Proposed changes status$counts\n${o.title}: ${o.message}', kind: kind);
  }
}

/// Table of plain "monograph value -> allowed window" parameters.
class ParamTable extends StatelessWidget {
  const ParamTable({super.key, required this.tab, required this.form, required this.analysis, required this.onChanged});
  final ChromTab tab;
  final AdjustForm form;
  final TabAnalysis analysis;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final rows = paramRows(tab, gcPacked: form.gcPacked, fine: form.fine);
    Widget head(String t, {int flex = 1}) => Expanded(flex: flex, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5))));
    Widget cell(String key) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: GridTextCell(key: ValueKey('p-$key'), value: form[key], onChanged: (v) {
          form[key] = v;
          onChanged();
        })));
    return Section(
      title: 'Mobile phase and column conditions',
      subtitle: 'Enter the monograph value and your proposed value - the permitted range follows USP <621> / Ph. Eur. 2.2.46',
      child: Column(children: [
        Row(children: [head('Parameter', flex: 3), head('Monograph'), head('Your proposed'), head('Allowed range', flex: 2), head('Result')]),
        for (final r in rows)
          Builder(builder: (_) {
            final k = '${tab.key}.${r.key}';
            final m = form.num('$k.1');
            final range = m == null ? null : r.range(m);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(flex: 3, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(r.unit.isEmpty ? r.label : '${r.label} (${r.unit})'))),
                cell('$k.1'),
                cell('$k.2'),
                Expanded(flex: 2, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(range == null ? '-' : fmtRange(range, r.decimals)))),
                Expanded(child: Align(alignment: Alignment.centerLeft, child: ResultBadge(analysis.byKey(r.key)))),
              ]),
            );
          }),
      ]),
    );
  }
}

/// Mobile phase composition: amounts, the component to change, proposed value, permitted ranges and the rebalanced mix.
class CompositionCard extends StatelessWidget {
  const CompositionCard({super.key, required this.state, required this.analysis, required this.minor, required this.tlc, required this.onChanged});
  final CompState state;
  final CompAnalysis analysis;
  final Assessment? minor;
  final bool tlc;
  final VoidCallback onChanged;

  void _edit(VoidCallback f) {
    f();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final an = analysis;
    final ml = state.ml;
    final batch = parseNum(state.batch) ?? 0;
    final volBase = ml ? an.total : batch;
    final proposed = an.rebalance?.proposedComps;
    final unitName = tlc ? 'Solvent' : 'Component';
    final pctTotal = [for (final a in state.amounts) parseNum(a) ?? 0.0].fold<double>(0, (s, x) => s + x);
    final minorLabel = letter(an.minorIdx);
    final r = an.range;
    return Section(
      title: tlc ? 'Mobile phase solvent composition' : 'Mobile phase composition',
      subtitle: '${an.n} components - a minor component is <= ${(100 / an.n).toStringAsFixed(1)} % (100/n) and may change by ±30 % relative, max ±10 % absolute',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: DropdownField<String>(
            label: 'Amounts given as', value: ml ? 'mL' : '%', items: const ['%', 'mL'],
            itemLabel: (u) => u == 'mL' ? 'Volume (mL)' : 'Percent (%)', onChanged: (u) => _edit(() => state.ml = u == 'mL'))),
          const SizedBox(width: 16),
          Expanded(child: ml
              ? const SizedBox.shrink()
              : NumField(label: 'Batch volume', unit: 'mL', text: state.batch, onChanged: (b) => _edit(() => state.batch = b))),
          const SizedBox(width: 16),
          Expanded(child: DropdownField<int>(
            label: 'Component to change', value: an.minorIdx, items: [for (var i = 0; i < state.amounts.length; i++) i],
            itemLabel: (i) => '$unitName ${letter(i)}', onChanged: (i) => _edit(() => state.picked = i))),
        ]),
        const SizedBox(height: 12),
        DataGrid(
          columns: [
            GridColumn(unitName, numeric: false, readOnly: true),
            GridColumn(ml ? 'Monograph (mL)' : 'Monograph (%)'),
            GridColumn('% of total', readOnly: true),
            GridColumn('Allowed range (%)', flex: 2, numeric: false, readOnly: true),
            GridColumn('Proposed (%)', readOnly: true),
            GridColumn(ml ? 'Proposed (mL)' : 'Volume (mL)', readOnly: true),
          ],
          rows: [
            for (var i = 0; i < state.amounts.length; i++)
              [
                '${letter(i)}${i == an.minorIdx && r != null ? ' (minor)' : ''}',
                state.amounts[i],
                an.total > 0 ? fmt(an.pct[i]) : '-',
                i < an.ranges.length ? fmtRange(an.ranges[i]) : '-',
                proposed != null ? fmt(proposed[i]) : '-',
                proposed != null && volBase > 0 ? fmt(proposed[i] / 100 * volBase, 1) : '-',
              ],
          ],
          minRows: 2,
          maxRows: 6,
          addLabel: 'Add ${tlc ? 'solvent' : 'component'} (up to 6)',
          onChanged: (rows) => _edit(() {
            state.amounts = [for (final x in rows) x[1]];
            state.picked = null;
          }),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(ml
              ? 'Total ${pctTotal.toStringAsFixed(1)} mL'
              : 'Total ${pctTotal.toStringAsFixed(1)} %${(pctTotal - 100).abs() < 0.1 ? '' : ' - should be 100 %'}'),
        ),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: NumField(label: 'Proposed ${tlc ? 'solvent' : 'component'} $minorLabel', unit: ml ? 'mL' : '%', text: state.proposed, onChanged: (p) => _edit(() => state.proposed = p))),
          const SizedBox(width: 16),
          Expanded(child: StatTile(label: 'Permitted for $minorLabel (%)', value: r == null ? '-' : fmtRange(r))),
          const SizedBox(width: 16),
          Expanded(child: Align(alignment: Alignment.centerLeft, child: ResultBadge(minor))),
        ]),
        if (r != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${r.ruleText}${r.note != null ? ' ${r.note}' : ''}')),
        if (an.rebalance != null && an.rebalance!.mode == 'single_offset')
          Text('Component ${letter(an.rebalance!.offsetIndex ?? 0)} makes up the total to 100 % (absorbs the change in $minorLabel).'),
        if (an.rebalance != null && !an.rebalance!.isValid)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: InfoBanner('A component would drop to zero or below, or change by more than 10 % absolute. Choose a smaller change.', kind: BannerKind.error),
          ),
      ]),
    );
  }
}
