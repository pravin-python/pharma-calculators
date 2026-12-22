// Dissolution design: "Designed solutions" and "Preparation flow" tabs.
import 'package:flutter/material.dart';

import '../../../engines/design/diss_design_solver.dart';
import '../../../ui/ui.dart';
import '../common/ad_flow.dart';
import '../common/ad_widgets.dart';
import 'diss_model.dart';
import 'diss_text.dart';

class DissSolutionsTab extends StatefulWidget {
  const DissSolutionsTab(this.m, {super.key});
  final DissDesignModel m;
  @override
  State<DissSolutionsTab> createState() => _DissSolutionsTabState();
}

class _DissSolutionsTabState extends State<DissSolutionsTab> {
  String _filter = 'all';
  final Set<String> _open = {};

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    final r = m.result;
    final req = m.calcReq;
    if (r == null || req == null) return EmptyDesign(onGo: () => m.setTab(DissTab.glass));
    final groups = dissFilters.firstWhere((f) => f.$1 == _filter).$3;
    final sols = [for (final s in m.solutions) if (groups.isEmpty || groups.contains(s.group)) s];
    final sm = r.summary;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CardBox(
        child: FieldGrid(cols: 5, minWidth: 130, children: [
          StatTile(label: 'Solutions', value: '${r.solutions.length}'),
          StatTile(label: 'Stocks to weigh', value: '${r.rawStocks.length}'),
          StatTile(label: 'Vessels', value: fmt(sm.totalVessels, 0)),
          StatTile(label: 'Runs', value: '${fmt(sm.totalRuns, 0)} (${fmt(sm.vesselsPerBath, 0)}/bath)'),
          StatTile(label: 'Medium', value: '${fmt(sm.mediumPrepLitres, 1)} L'),
        ]),
      ),
      const SizedBox(height: 12),
      NotesBlock(warnings: r.warnings, notes: r.notes),
      if (r.rawStocks.isNotEmpty)
        Section(title: 'Stocks to Weigh', children: [
          for (final st in r.rawStocks.values)
            Container(
              key: ValueKey('stock-${st.id}'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(border: Border.all(color: const Color(0x33000000)), borderRadius: BorderRadius.circular(10)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  CodeChip(st.code),
                  Text(st.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${fmt(st.volumeMl)} mL · ${fmt(st.makeTimes, 0)} prep${st.makeTimes == 1 ? '' : 's'}', style: const TextStyle(fontSize: 12)),
                ]),
                const SizedBox(height: 6),
                NumberedLines(stockSteps(req, st)),
              ]),
            ),
        ]),
      const SizedBox(height: 14),
      ChipRow(options: [for (final f in dissFilters) (f.$1, f.$2)], value: _filter, onChanged: (v) => setState(() => _filter = v)),
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        TextButton(onPressed: () => setState(() => _open.addAll(sols.map((s) => s.id))), child: const Text('Expand all')),
        TextButton(onPressed: () => setState(_open.clear), child: const Text('Collapse all')),
      ]),
      for (final s in sols)
        Padding(
          key: ValueKey('sol-${s.id}'),
          padding: const EdgeInsets.only(bottom: 8),
          child: Collapsible(
            leading: CodeChip(s.code, group: s.group),
            title: s.name,
            subtitle: '${groupShort[s.group] ?? s.group} · ${containerText(s)} · ${prepCountText(s)}${s.overTol ? ' · outside tolerance' : ''}',
            open: _open.contains(s.id),
            onToggle: () => setState(() => _open.contains(s.id) ? _open.remove(s.id) : _open.add(s.id)),
            child: _card(req, r, s),
          ),
        ),
      if (sols.isEmpty) const Text('No solutions in this group.'),
      const SizedBox(height: 14),
      _tables(r),
    ]);
  }

  Widget _card(Map<String, dynamic> req, DissDesignResult r, DissSolution s) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('How to prepare', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      NumberedLines(solutionSteps(req, r, s)),
      const SizedBox(height: 10),
      const Text('Expected concentration (µg/mL)', style: TextStyle(fontWeight: FontWeight.w700)),
      ResultTable(headers: const ['Active', 'Result', 'Target', ''], rows: [
        for (final a in req['actives'] as List)
          if (s.concentrations[a['id']] != null)
            [
              a['name'] as String,
              fmt(s.concentrations[a['id']], 5),
              s.targets[a['id']] == null ? '-' : fmt(s.targets[a['id']], 5),
              s.targets[a['id']] == null ? '' : (withinTol(s.concentrations[a['id']]!, s.targets[a['id']], s.tol) ? 'OK' : '!'),
            ],
      ]),
      if (s.prepNote != null && s.prepNote!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(s.prepNote!, style: const TextStyle(fontSize: 12, color: Colors.black54))),
    ]);
  }

  Widget _tables(DissDesignResult r) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(title: 'Material Requirements', children: [
          ResultTable(headers: const ['Active', 'Used for', 'Weigh (mg)', 'Preps', 'Total (mg)'], rows: [
            for (final x in r.standardMaterials) [x.activeName, x.usage, x.weighMg == null ? '-' : fmt(x.weighMg), fmt(x.nPreps, 0), fmt(x.totalMg)],
          ]),
        ]),
        const SizedBox(height: 12),
        Section(title: 'Dosage units & placebo', children: [
          ResultTable(headers: const ['Strength', 'Units', 'Placebo vessels', 'Placebo (mg)'], rows: [
            for (final u in r.unitsPlacebo) [u.strengthName, fmt(u.unitsCount, 0), fmt(u.placeboVessels, 0), fmt(u.totalPlaceboMg)],
          ]),
        ]),
        const SizedBox(height: 12),
        Section(title: 'Stock Volume Check', subtitle: 'A stock needs about 10% over what is taken from it (dead volume and rinsing).', children: [
          for (final v in r.volumeCheck)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                Expanded(child: Text('${v.code}  ${v.name}', style: const TextStyle(fontWeight: FontWeight.w600))),
                Text(v.isShort ? 'Short by ${fmt(v.needMl - v.madeMl, 1)} mL' : 'Sufficient', style: TextStyle(fontWeight: FontWeight.w700, color: v.isShort ? const Color(0xFFC62828) : const Color(0xFF2E7D32))),
                const SizedBox(width: 12),
                Text(fmt(v.needMl, 1), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text(' mL needed (made ${fmt(v.madeMl)})', style: const TextStyle(fontSize: 12)),
              ]),
            ),
        ]),
      ]);
}

class DissFlowTab extends StatelessWidget {
  const DissFlowTab(this.m, {super.key, required this.onPrint});
  final DissDesignModel m;
  final void Function(List<String> groups) onPrint;

  @override
  Widget build(BuildContext context) {
    final r = m.result;
    final req = m.calcReq;
    if (r == null || req == null) return EmptyDesign(onGo: () => m.setTab(DissTab.glass));
    return FlowView(
      cards: flowCards(req, r, m.solutions),
      filters: dissFilters,
      onPrint: (id) => onPrint(dissFilters.firstWhere((f) => f.$1 == id).$3),
    );
  }
}
