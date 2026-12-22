import 'package:flutter/material.dart';

import '../../../engines/data/ich_solvents.dart';
import '../../../ui/ui.dart';
import 'gchs_model.dart';
import 'gchs_widgets.dart';

Q3cSolvent? _exact(String name) {
  final n = name.trim().toLowerCase();
  for (final q in q3cSolvents) {
    if (q.name.toLowerCase() == n) return q;
  }
  return null;
}

List<Q3cSolvent> _hits(String text) {
  final t = text.trim().toLowerCase();
  if (t.isEmpty) return const [];
  return q3cSolvents.where((q) => q.name.toLowerCase().contains(t)).take(6).toList();
}

String _classText(int c) => '$c';

class GchsPrepTab extends StatelessWidget {
  const GchsPrepTab({super.key, required this.model});
  final GchsModel model;

  @override
  Widget build(BuildContext context) {
    final m = model;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GchsExpandBar(model: m),
      GchsCollapse(id: 'product', model: m, title: 'Product & Protocol', icon: Icons.sell_outlined, children: [
        GchsGrid(width: 340, children: [
          LabeledField(label: 'Product name', hint: 'e.g. Paracetamol Tablets 500 mg', value: m.productName, onChanged: (v) => m.edit(() => m.productName = v)),
          LabeledField(label: 'Protocol / reference no. (optional)', hint: 'optional', value: m.protocolNo, onChanged: (v) => m.edit(() => m.protocolNo = v)),
        ]),
      ]),
      const SizedBox(height: 12),
      GchsCollapse(id: 'solvents', model: m, title: 'Solvents (ICH Q3C limit & purity)', subtitle: '${m.valid.length} solvent(s)', icon: Icons.science_outlined, children: [
        for (var i = 0; i < m.solvents.length; i++) _SolventCard(model: m, index: i),
        TextButton.icon(
            onPressed: () => m.edit(() => m.solvents.add(SolventRow(m.newId()))), icon: const Icon(Icons.add, size: 16), label: const Text('Add solvent')),
      ]),
      const SizedBox(height: 12),
      GchsCollapse(id: 'sample', model: m, title: 'Sample Preparation (method)', icon: Icons.description_outlined, children: _sample(m)),
      const SizedBox(height: 12),
      GchsCollapse(id: 'std', model: m, title: 'Standard Preparation (method)', icon: Icons.biotech_outlined, children: _std(m)),
      const SizedBox(height: 12),
      Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: () => m.setTab(1), child: const Text('Next: select parameters'))),
    ]);
  }

  List<Widget> _sample(GchsModel m) => [
        GchsGrid(children: [
          NumField(label: 'Sample', unit: 'mg', text: m.sampleMg, onChanged: (v) => m.edit(() => m.sampleMg = v)),
          NumField(label: 'Into', unit: 'mL', text: m.sampleVol, onChanged: (v) => m.edit(() => m.sampleVol = v)),
          DropdownField<String>(
              label: 'Prepared in',
              value: m.mode,
              items: const ['flask', 'vial'],
              itemLabel: (v) => v == 'flask' ? 'Volumetric flask' : 'Headspace vial (direct)',
              onChanged: (v) => m.edit(() => m.mode = v ?? 'flask')),
          if (m.mode == 'flask') NumField(label: 'Then into vial', unit: 'mL', text: m.sampleVial, onChanged: (v) => m.edit(() => m.sampleVial = v)),
          if (m.mode == 'flask') NumField(label: 'Placebo, if used', unit: 'mg', hint: '= sample', text: m.placebo, onChanged: (v) => m.edit(() => m.placebo = v)),
        ]),
        const SizedBox(height: 10),
        InfoBanner('Target at 100% of limit | LOQ at ${m.p['loqPct'] ?? '10'}%'),
        const SizedBox(height: 8),
        KeyValueList([
          for (final s in m.valid)
            KV(s.name, '${gFmt(m.sampleConc(s)?.let4())} ug/mL',
                unit: null),
        ]),
        for (final s in m.valid)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
                '${s.name}: limit ${s.limit} ppm | LOQ ${gFmt(m.loqPpm(s))} ppm | LOD ${gFmt(m.lodPpm(s)?.let4())} ppm',
                style: const TextStyle(fontSize: 12)),
          ),
      ];

  List<Widget> _std(GchsModel m) => [
        SwitchField(
            label: 'Separate stock for each solvent, then mix',
            subtitle: m.separate
                ? 'Each solvent weighed into its own flask; an aliquot of each stock goes into one mixed-standard flask.'
                : 'Off: all solvents weighed into one flask.',
            value: m.separate,
            onChanged: (v) => m.edit(() => m.separate = v)),
        for (final s in m.valid)
          Card(
            margin: const EdgeInsets.symmetric(vertical: 6),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                GchsGrid(children: [
                  if (m.separate) NumField(label: 'Stock flask', unit: 'mL', text: s.stockFlask, onChanged: (v) => m.edit(() => s.stockFlask = v)),
                  if (m.separate) NumField(label: 'Aliquot into mix', unit: 'mL', text: s.aliquot, onChanged: (v) => m.edit(() => s.aliquot = v)),
                  NumField(
                      label: m.separate ? 'Weight in stock' : 'Weight in standard', unit: 'mg', text: s.weight, onChanged: (v) => m.edit(() => s.weight = v)),
                  _StdConc(model: m, s: s),
                ]),
              ]),
            ),
          ),
        const SizedBox(height: 6),
        GchsGrid(children: [
          NumField(label: m.separate ? 'Mixed standard flask' : 'Primary flask', unit: 'mL', text: m.separate ? m.mixFlask : m.stdFlask, onChanged: (v) => m.edit(() {
                if (m.separate) {
                  m.mixFlask = v;
                } else {
                  m.stdFlask = v;
                }
              })),
          NumField(label: 'Into vial', unit: 'mL', text: m.stdVial, onChanged: (v) => m.edit(() => m.stdVial = v)),
        ]),
        const SizedBox(height: 10),
        const Text('Standard dilution steps', style: TextStyle(fontWeight: FontWeight.w700)),
        DataGrid(
          columns: const [GridColumn('Aliquot', unit: 'mL'), GridColumn('To volume', unit: 'mL')],
          rows: m.dilutions,
          minRows: 0,
          addLabel: 'Add step',
          onChanged: (r) => m.edit(() => m.dilutions = r),
        ),
      ];
}

extension on double {
  double let4() => double.parse(toStringAsFixed(4));
}

class _StdConc extends StatelessWidget {
  const _StdConc({required this.model, required this.s});
  final GchsModel model;
  final SolventRow s;
  @override
  Widget build(BuildContext context) {
    final c = model.stdConc(s), t = model.sampleConc(s);
    final pct = (c != null && t != null && t > 0) ? c / t * 100 : null;
    final warn = pct != null && (pct - 100).abs() > 10;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Std conc.', style: TextStyle(fontSize: 12.5)),
      const SizedBox(height: 10),
      Text(c == null ? '-' : '${gFmt(c.let4())} ug/mL${pct == null ? '' : ' | ${pct.toStringAsFixed(1)}% of limit'}',
          style: TextStyle(fontWeight: FontWeight.w700, color: warn ? const Color(0xFFE65100) : null)),
    ]);
  }
}

class _SolventCard extends StatelessWidget {
  const _SolventCard({required this.model, required this.index});
  final GchsModel model;
  final int index;
  @override
  Widget build(BuildContext context) {
    final m = model;
    final s = m.solvents[index];
    final ex = _exact(s.name);
    final hits = ex == null ? _hits(s.name) : const <Q3cSolvent>[];
    void apply(Q3cSolvent q) => m.edit(() {
          s.name = q.name;
          s.cls = _classText(q.cls);
          s.limit = gFmt(q.limit);
        });
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('${index + 1}', style: const TextStyle(fontWeight: FontWeight.w800)),
            const Spacer(),
            if (m.solvents.length > 1)
              IconButton(tooltip: 'Remove solvent', icon: const Icon(Icons.delete_outline, size: 18), onPressed: () => m.edit(() => m.solvents.removeAt(index))),
          ]),
          LabeledField(label: 'Solvent name (type to search ICH Q3C)', value: s.name, onChanged: (v) => m.edit(() => s.name = v)),
          if (hits.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(spacing: 6, runSpacing: 4, children: [
                for (final q in hits)
                  ActionChip(label: Text('C${q.cls} ${q.name} | ${gFmt(q.limit)} ppm', style: const TextStyle(fontSize: 12)), onPressed: () => apply(q)),
              ]),
            ),
          if (s.name.trim().isNotEmpty && ex == null)
            const Padding(padding: EdgeInsets.only(top: 6), child: Text('Not in the ICH Q3C list - enter class and limit manually.', style: TextStyle(fontSize: 12))),
          if (ex != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                Flexible(child: Text('ICH Q3C: Class ${ex.cls} | ${gFmt(ex.limit)} ppm${ex.pde == null ? '' : ' | PDE ${gFmt(ex.pde)} mg/day'}', style: const TextStyle(fontSize: 12))),
                if (s.cls != _classText(ex.cls) || (m.n(s.limit) ?? -1) != ex.limit) TextButton(onPressed: () => apply(ex), child: const Text('Use Q3C values')),
              ]),
            ),
          const SizedBox(height: 10),
          GchsGrid(width: 170, children: [
            DropdownField<String>(
                label: 'ICH class',
                value: const ['1', '2', '3', 'other'].contains(s.cls) ? s.cls : 'other',
                items: const ['1', '2', '3', 'other'],
                itemLabel: (v) => v == 'other' ? 'Other' : 'Class $v',
                onChanged: (v) => m.edit(() => s.cls = v ?? '2')),
            NumField(label: 'Limit', unit: 'ppm', text: s.limit, onChanged: (v) => m.edit(() => s.limit = v)),
            NumField(label: 'Purity', unit: '%', hint: '100', text: s.purity, onChanged: (v) => m.edit(() => s.purity = v)),
            NumField(label: 'LOQ', unit: 'ppm', hint: 'Auto', text: s.loq, onChanged: (v) => m.edit(() => s.loq = v)),
            NumField(label: 'LOD', unit: 'ppm', hint: 'Auto', text: s.lod, onChanged: (v) => m.edit(() => s.lod = v)),
          ]),
        ]),
      ),
    );
  }
}
