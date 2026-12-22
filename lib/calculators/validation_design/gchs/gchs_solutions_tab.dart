import 'package:flutter/material.dart';

import '../../../engines/design/gchs_design_solver.dart';
import '../../../ui/ui.dart';
import 'gchs_model.dart';
import 'gchs_widgets.dart';

/// Shown by the result tabs before Calculate.
class GchsEmpty extends StatelessWidget {
  const GchsEmpty({super.key, required this.model});
  final GchsModel model;
  @override
  Widget build(BuildContext context) => CardBox(
        child: Column(children: [
          const Icon(Icons.hourglass_empty, size: 36),
          const SizedBox(height: 8),
          const Text('No design yet', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 8),
          const Text('1. Enter solvents and preparations\n2. Select validation parameters\n3. Check glassware, then Calculate', textAlign: TextAlign.center),
          if (model.error != null) ...[const SizedBox(height: 10), InfoBanner(model.error!, kind: BannerKind.error)],
          const SizedBox(height: 12),
          FilledButton(onPressed: () => model.setTab(2), child: const Text('Go to Glassware')),
        ]),
      );
}

class GchsSolutionsTab extends StatelessWidget {
  const GchsSolutionsTab({super.key, required this.model});
  final GchsModel model;

  @override
  Widget build(BuildContext context) {
    final m = model;
    final r = m.result;
    if (r == null) return GchsEmpty(model: m);
    final sols = r.orderedSolutions().where((s) => gMatchesFilter(m.filter, s.group)).toList();
    final sm = r.summary;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Section(title: '${r.solutions.length} solutions | ${r.rawStocks.length} stocks', children: [
        Wrap(spacing: 12, runSpacing: 12, children: [
          SizedBox(width: 180, child: StatTile(label: 'Sample', value: sm.totalSampleG.toStringAsFixed(2), unit: 'g')),
          SizedBox(width: 180, child: StatTile(label: 'Vials', value: gFmt(sm.totalVials))),
          SizedBox(width: 180, child: StatTile(label: 'Diluent', value: gFmt(sm.approxDiluentMl), unit: 'mL')),
        ]),
        for (final w in [...r.warnings]) Padding(padding: const EdgeInsets.only(top: 8), child: InfoBanner(w, kind: BannerKind.warning)),
      ]),
      const SizedBox(height: 12),
      GchsFilterChips(model: m),
      GchsExpandBar(model: m),
      for (final s in sols) _SolCard(model: m, r: r, s: s),
      const SizedBox(height: 12),
      Section(title: 'Solvent Material Requirements', children: [
        ResultTable(
            headers: const ['Solvent', 'Total (mg)', 'Usage'],
            rows: [for (final x in r.solventMaterials) [x.solventName, gFmt(double.parse(x.totalMg.toStringAsFixed(2))), '${x.usage} | ${gFmt(x.weighMg)} mg x ${gFmt(x.nPreps)}']]),
      ]),
      const SizedBox(height: 12),
      Section(title: 'Stock Volume Check', children: [
        ResultTable(headers: const ['Stock', 'Needed (mL)', 'Made (mL)', 'Flasks', 'Taken (mL)', 'Status'], rows: [
          for (final v in r.volumeCheck)
            [
              '${v.code} ${v.name}',
              gFmt(double.parse(v.needMl.toStringAsFixed(2))),
              gFmt(double.parse(v.madeMl.toStringAsFixed(2))),
              gFmt(v.flasks),
              gFmt(double.parse(v.takenMl.toStringAsFixed(2))),
              v.isShort ? 'Short by ${gFmt(double.parse((v.needMl - v.madeMl).toStringAsFixed(2)))} mL' : 'Sufficient',
            ]
        ]),
      ]),
    ]);
  }
}

class _SolCard extends StatelessWidget {
  const _SolCard({required this.model, required this.r, required this.s});
  final GchsModel model;
  final GchsDesignResult r;
  final GchsSolution s;
  @override
  Widget build(BuildContext context) {
    final color = gGroupColor[s.group] ?? Colors.grey;
    final steps = gchsSteps(model, r, s);
    return Card(
      child: ExpansionTile(
        key: ValueKey('sol-${s.id}-${model.openVersion}'),
        initiallyExpanded: false,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(6)),
            child: Text(s.code, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12))),
        title: Text(s.name),
        subtitle: Text('${gFmt(s.finalVolume)} mL ${s.inVial ? 'vial' : 'flask'} | ${gFmt(s.reps)} prep(s) | ${gFmt(s.vials)} vials'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('How to prepare', style: TextStyle(fontWeight: FontWeight.w700)),
          for (var i = 0; i < steps.length; i++) Padding(padding: const EdgeInsets.only(top: 3), child: Text('${i + 1}. ${steps[i]}')),
          if (s.concentrations.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('Resulting concentration', style: TextStyle(fontWeight: FontWeight.w700)),
            ResultTable(headers: const ['Solvent', 'Concentration', 'Target', 'Status'], rows: gchsConcRows(model, s)),
          ],
        ],
      ),
    );
  }
}
