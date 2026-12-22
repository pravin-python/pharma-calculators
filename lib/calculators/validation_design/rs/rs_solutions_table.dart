import 'package:flutter/material.dart';

import '../../../engines/design/rs_design_solver.dart';
import '../../../ui/ui.dart';
import 'rs_model.dart';
import 'rs_text.dart';
import 'rs_widgets.dart';

/// Design summary stat tiles + notes / warnings.
class RsSummaryCard extends StatelessWidget {
  const RsSummaryCard(this.m, {super.key});
  final RsModel m;
  @override
  Widget build(BuildContext context) {
    final r = m.result;
    final v = r == null ? null : RsView(m.solvedReq!, r);
    var maxU = 0.0;
    if (v != null) {
      for (final s in r!.solutions) {
        final u = v.uOf(s);
        if (u > maxU) maxU = u;
      }
    }
    final short = r?.materialRequirements.where((x) => x.isShortfall).length ?? 0;
    final subtitle = r == null ? 'Press Calculate to design the solutions' : '${m.approach[0].toUpperCase()}${m.approach.substring(1)} approach | ${m.imps.length} impurities';
    return Section(
      title: 'Design summary',
      subtitle: subtitle,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 12, runSpacing: 12, children: [
          SizedBox(width: 200, child: StatTile(label: 'Solutions', value: r == null ? '-' : '${r.solutions.length}')),
          SizedBox(width: 200, child: StatTile(label: 'Impurity stocks', value: r == null ? '-' : '${r.updatedImpurityStocks.length}')),
          SizedBox(width: 200, child: StatTile(label: 'Highest U (k=2)', value: r == null ? '-' : f2(maxU), unit: r == null ? null : '%')),
          SizedBox(width: 200, child: StatTile(label: 'Volume check', value: r == null ? '-' : (short == 0 ? 'All OK' : '$short short'), verdict: r == null ? null : (short == 0 ? Verdict.pass : Verdict.fail))),
        ]),
        if (r != null) ...[
          for (final w in r.warnings) Padding(padding: const EdgeInsets.only(top: 8), child: InfoBanner(w, kind: BannerKind.warning)),
          if (r.notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final n in r.notes) Padding(padding: const EdgeInsets.only(bottom: 2), child: Text('- $n', style: const TextStyle(fontSize: 12.5))),
          ],
        ],
      ]),
    );
  }
}

/// Designed solutions: filter pills, text filter, expandable rows (steps + resulting concentration).
class RsSolutionsTable extends StatelessWidget {
  const RsSolutionsTable(this.m, {super.key, required this.onCalculate});
  final RsModel m;
  final VoidCallback onCalculate;

  @override
  Widget build(BuildContext context) {
    final r = m.result;
    if (r == null) return RsEmpty(title: 'Designed solutions', onCalculate: onCalculate);
    final v = RsView(m.solvedReq!, r);
    final rows = v.filtered(m.solFilter, m.solText);
    final shown = m.showAllSolutions ? rows : rows.take(12).toList();
    Widget cell(Widget w, int flex) => Expanded(flex: flex, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: w));
    Widget h(String t, int flex) => cell(Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)), flex);
    return Section(
      title: 'Designed solutions',
      trailing: Text('${r.solutions.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        RsPills(items: rsTableFilters, value: m.solFilter, onChanged: m.setSolFilter),
        const SizedBox(height: 10),
        SizedBox(width: 320, child: LabeledField(label: 'Filter by code or name', value: m.solText, onChanged: m.setSolText)),
        const SizedBox(height: 10),
        Container(
          color: Colors.grey.withValues(alpha: 0.08),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [const SizedBox(width: 32), h('Code', 1), h('Solution', 4), h('Prepared from', 3), h('Flask', 1), h('API ug/mL', 2), h('Preps', 1), h('U (k=2)', 2), h('Status', 2)]),
        ),
        for (final s in shown) ...[
          InkWell(
            key: ValueKey('sol-row-${s.code}'),
            onTap: () => m.toggleExpanded(s.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                SizedBox(width: 32, child: Icon(m.expanded.contains(s.id) ? Icons.expand_less : Icons.expand_more, size: 18)),
                cell(Align(alignment: Alignment.centerLeft, child: RsCode(s.code, color: rsColorOf(rsGroup(s)))), 1),
                cell(Text(s.name), 4),
                cell(Text(v.preparedFrom(s), style: const TextStyle(fontSize: 12.5)), 3),
                cell(Text('${nm(s.finalVolume)} mL'), 1),
                cell(Text(f3(r.resolvedConcentrations[s.id]?[rsApiAnalyte])), 2),
                cell(Text(s.makeTimes > 1 ? 'x${nm(s.makeTimes)}' : '1'), 1),
                cell(Text(v.uOf(s) > 0 ? '+/-${f2(v.uOf(s))} %' : '-'), 2),
                cell(Align(alignment: Alignment.centerLeft, child: RsStatus(v.solutionOk(s) ? 'OK' : 'Check', ok: v.solutionOk(s))), 2),
              ]),
            ),
          ),
          if (m.expanded.contains(s.id)) _Detail(v, s),
          const Divider(height: 1),
        ],
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text('Showing ${shown.length} of ${rows.length} solutions | click a row for steps and results', style: const TextStyle(fontSize: 12))),
          TextButton(onPressed: () => m.toggleAllExpanded([for (final s in shown) s.id]), child: Text(m.expanded.length >= shown.length && shown.isNotEmpty ? 'Collapse all' : 'Expand all')),
          if (rows.length > 12) TextButton(key: const ValueKey('show-all'), onPressed: m.toggleShowAll, child: Text(m.showAllSolutions ? 'Show fewer' : 'Show all')),
        ]),
      ]),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.v, this.s);
  final RsView v;
  final RsSolution s;
  @override
  Widget build(BuildContext context) {
    final steps = <String>[
      'Take into one ${nm(s.finalVolume)} mL flask:',
      for (final c in s.components) '${v.parentName(c.parentId)} (${v.codeOf(c.parentId)}) - ${f1(c.volume)} mL',
      'Make up with diluent to ${nm(s.finalVolume)} mL and mix.',
      if (s.makeTimes > 1) 'Prepare ${nm(s.makeTimes)} separate flasks for the study.' else if (rsGroup(s) != 'stock') 'Prepare 1 separate flask for the study.',
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(32, 4, 8, 12),
      child: Wrap(spacing: 24, runSpacing: 12, children: [
        SizedBox(
          width: 380,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('HOW TO PREPARE', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
            const SizedBox(height: 4),
            for (final l in steps) Padding(padding: const EdgeInsets.symmetric(vertical: 1), child: Text(l)),
          ]),
        ),
        SizedBox(
          width: 520,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('RESULTING CONCENTRATION', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
            ResultTable(headers: const ['Analyte', 'ug/mL', '% of test', 'Target', 'U (k=2)', 'Status'], rows: v.resulting(s)),
          ]),
        ),
      ]),
    );
  }
}
