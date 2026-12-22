// Assay design: "Designed solutions" and "Bench SOP" tabs (incl. the preparation flow).
import 'package:flutter/material.dart';

import '../../../engines/design/assay_design_solver.dart';
import '../../../ui/ui.dart';
import '../common/ad_flow.dart';
import '../common/ad_pdf.dart';
import '../common/ad_widgets.dart';
import 'assay_model.dart';
import 'assay_text.dart';

class AssaySolutionsTab extends StatefulWidget {
  const AssaySolutionsTab(this.m, {super.key});
  final AssayDesignModel m;
  @override
  State<AssaySolutionsTab> createState() => _AssaySolutionsTabState();
}

class _AssaySolutionsTabState extends State<AssaySolutionsTab> {
  String _filter = 'all';
  final Set<String> _open = {};

  AssayDesignModel get m => widget.m;

  @override
  Widget build(BuildContext context) {
    final res = m.result;
    final req = m.calcReq;
    if (res == null || req == null) return EmptyDesign(onGo: () => m.setTab(AssayTab.glass));
    final groups = solutionFilters.firstWhere((f) => f.$1 == _filter).$3;
    final list = [for (final s in res.solutions) if (groups.isEmpty || groups.contains(s.group)) s];
    final val = (req['strengths'] as List).cast<Map>().where((s) => s['id'] == req['valStrengthId']);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      NotesBlock(warnings: res.warnings, notes: res.notes),
      CardBox(
        child: Row(children: [
          const Icon(Icons.science_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${res.solutions.length} designed solutions', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              if (!m.api && val.isNotEmpty) Text('Validation strength: ${val.first['name']}'),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      ChipRow(options: [for (final f in solutionFilters) (f.$1, f.$2)], value: _filter, onChanged: (v) => setState(() => _filter = v)),
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        if (m.ov.values.any((o) => o.values.any((v) => v.trim().isNotEmpty))) TextButton.icon(onPressed: m.resetOverrides, icon: const Icon(Icons.restart_alt, size: 16), label: const Text('Reset edits')),
        TextButton(onPressed: () => setState(() => _open.addAll(list.map((s) => s.id))), child: const Text('Expand all')),
        TextButton(onPressed: () => setState(_open.clear), child: const Text('Collapse all')),
      ]),
      for (final s in list)
        Padding(
          key: ValueKey('sol-${s.id}'),
          padding: const EdgeInsets.only(bottom: 8),
          child: Collapsible(
            leading: CodeChip(s.code, group: s.group),
            title: s.name,
            subtitle: '${fmt(s.finalVolumeMl)} mL flask · ${s.reps > 1 ? '${fmt(s.reps, 0)} preps' : '1 prep'}${s.makeTimes > 1 ? ' (make ${fmt(s.makeTimes, 0)}x)' : ''}${m.isPinned(s.code) ? ' · edited' : ''}',
            open: _open.contains(s.id),
            onToggle: () => setState(() => _open.contains(s.id) ? _open.remove(s.id) : _open.add(s.id)),
            child: _card(req, res, s),
          ),
        ),
    ]);
  }

  Widget _card(Map<String, dynamic> req, AssayDesignResult res, DASolution s) {
    final names = namesOf(req);
    final byId = {for (final x in res.solutions) x.id: x};
    final rows = concRows(req, s);
    final inj = s.thenDilute;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('How to prepare', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      NumberedLines(stepsOf(res, s)),
      for (final c in s.components.where((c) => c.src != null))
        Padding(
          padding: const EdgeInsets.only(left: 24, top: 2),
          child: Row(children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: const Color(0xFF0B3954), borderRadius: BorderRadius.circular(5)), child: Text('${fmt(c.vol, 2)} mL', style: const TextStyle(color: Colors.white, fontSize: 11))),
            const SizedBox(width: 8),
            Expanded(child: Text('${byId[c.src]?.name ?? ''}  (${byId[c.src]?.code ?? ''})', style: const TextStyle(fontSize: 12))),
          ]),
        ),
      if (rows.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(inj ? 'Resulting concentration (as injected, after ${testDilText(req)})' : 'Resulting concentration', style: const TextStyle(fontWeight: FontWeight.w700)),
        for (final (n, inFlask, injected) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Expanded(child: Text(n)),
              Text('${inj ? injected : inFlask} µg/mL', style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
          ),
        if (inj) Text('In the ${fmt(s.finalVolumeMl)} mL flask: ${rows.map((r) => '${r.$1} ${r.$2}').join(', ')} µg/mL', style: const TextStyle(fontSize: 12, color: Colors.black54)),
      ],
      if (usedIn(res.solutions, s.id).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Used in: ${usedIn(res.solutions, s.id).join(', ')}', style: const TextStyle(fontSize: 12))),
      const SizedBox(height: 12),
      _pins(names, byId, s),
    ]);
  }

  /// Pin fields: flask, weights, pipetted volumes. Empty = computed value.
  Widget _pins(Map<String, String> names, Map<String, DASolution> byId, DASolution s) {
    String val(String key, double? computed) => m.ov[s.code]?.containsKey(key) == true ? m.ov[s.code]![key]! : fmt(computed, 4).replaceAll('-', '');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0x0A000000), borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Edit this preparation (pin a value)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
        const SizedBox(height: 8),
        FieldGrid(cols: 4, minWidth: 150, children: [
          NumField(key: ValueKey('pin-${s.code}-flask'), label: 'Flask', unit: 'mL', text: val('flask', s.finalVolumeMl), onChanged: (v) => m.pin(s.code, 'flask', v)),
          for (final c in s.components.where((c) => c.weighAnalyte != null))
            NumField(key: ValueKey('pin-${s.code}-w-${c.weighAnalyte}'), label: 'Weigh ${names[c.weighAnalyte] ?? c.weighAnalyte}', unit: 'mg', text: val('w:${c.weighAnalyte}', c.weighMg), onChanged: (v) => m.pin(s.code, 'w:${c.weighAnalyte}', v)),
          for (final c in s.components.where((c) => c.src != null))
            NumField(key: ValueKey('pin-${s.code}-v-${c.src}'), label: 'Pipette ${byId[c.src]?.code ?? ''}', unit: 'mL', text: val('v:${c.src}', c.vol), onChanged: (v) => m.pin(s.code, 'v:${c.src}', v)),
        ]),
        if (m.isPinned(s.code)) TextButton(onPressed: () => m.resetOverrides(s.code), child: const Text('Reset this solution')),
      ]),
    );
  }
}

class AssayBenchTab extends StatelessWidget {
  const AssayBenchTab(this.m, {super.key});
  final AssayDesignModel m;

  @override
  Widget build(BuildContext context) {
    final res = m.result;
    final req = m.calcReq;
    if (res == null || req == null) return EmptyDesign(onGo: () => m.setTab(AssayTab.glass));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SegmentedButton<int>(
        segments: const [ButtonSegment(value: 0, label: Text('Bench SOP')), ButtonSegment(value: 1, label: Text('Preparation flow'))],
        selected: {m.benchSub},
        onSelectionChanged: (s) => m.setBenchSub(s.first),
      ),
      const SizedBox(height: 14),
      if (m.benchSub == 1)
        FlowView(cards: flowCards(req, res), filters: flowFilters, onPrint: (f) => _printFlow(context, req, res, f))
      else
        _sop(context, res),
    ]);
  }

  Future<void> _printFlow(BuildContext context, Map<String, dynamic> req, AssayDesignResult res, String filterId) {
    final groups = flowFilters.firstWhere((f) => f.$1 == filterId).$3;
    final cards = flowCards(req, res).where((c) => groups.isEmpty || groups.contains(c.group)).toList();
    return exportDesignPdf(context, title: 'Assay Preparation Flow', sections: [
      PdfSection.text('PREPARATION FLOW - ${req['productName']}', 'Each card: source and amount taken, then make up to the flask volume with diluent.'),
      PdfSection.table('Solutions', ['Stage', 'Code', 'Solution', 'Take / weigh', 'Make up'], [
        for (final c in cards) ['${c.stage}', c.code, c.name, [for (final r in c.rows) '${r.$1} ${r.$2}'].join('; '), '${c.action}${c.repsText == null ? '' : ' ${c.repsText}'}'],
      ]),
      PdfSection.text('Sign-off', 'Sign: ____________   Date: ___/___/______'),
    ]);
  }

  Widget _sop(BuildContext context, AssayDesignResult res) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (res.materialRequirements.isNotEmpty)
        Section(title: 'Stock volume check', children: [
          for (final x in res.materialRequirements)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(x.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('Prepared ${fmt(x.flaskVolume)} mL · ${x.usedInSolutions.length} uses', style: const TextStyle(fontSize: 12)),
                  ]),
                ),
                Text(x.isShortfall ? 'Shortfall' : 'Sufficient', style: TextStyle(fontWeight: FontWeight.w700, color: x.isShortfall ? const Color(0xFFC62828) : const Color(0xFF2E7D32))),
                const SizedBox(width: 12),
                Text(fmt(x.totalVolumeNeeded, 1), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const Text(' mL needed', style: TextStyle(fontSize: 12)),
              ]),
            ),
        ]),
      const SizedBox(height: 14),
      Text('Bench preparation SOP · ${res.solutions.length} solutions', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      for (final g in groupOrder)
        if (res.solutions.any((s) => s.group == g)) ...[
          Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(groupTitle[g]!, style: TextStyle(fontWeight: FontWeight.w700, color: groupColor(g)))),
          for (final s in res.solutions.where((s) => s.group == g))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: CardBox(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    CodeChip(s.code, group: s.group),
                    Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${fmt(s.finalVolumeMl)} mL flask${s.reps > 1 ? ' · prepare ${fmt(s.reps, 0)} flasks' : ''}', style: const TextStyle(fontSize: 12)),
                  ]),
                  const SizedBox(height: 8),
                  NumberedLines(stepsOf(res, s)),
                ]),
              ),
            ),
        ],
    ]);
  }
}
