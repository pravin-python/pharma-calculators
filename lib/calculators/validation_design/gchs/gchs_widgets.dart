import 'package:flutter/material.dart';

import '../../../engines/design/gchs_design_solver.dart';
import 'gchs_model.dart';

/// Group id -> label / colour used by the lists and the flow chart.
const Map<String, String> gGroupLabel = {
  'stock': 'Intermediate',
  'sst': 'System suitability',
  'spec': 'Specificity',
  'loq': 'LOQ / LOD',
  'lin': 'Linearity',
  'mp': 'Method precision',
  'ip': 'Intermediate precision',
  'acc': 'Accuracy',
  'range': 'Range',
  'rob': 'Robustness',
  'stab': 'Solution stability',
};

const Map<String, Color> gGroupColor = {
  'stock': Color(0xFF616161),
  'sst': Color(0xFF00796B),
  'spec': Color(0xFF6A1B9A),
  'loq': Color(0xFF00838F),
  'lin': Color(0xFF1565C0),
  'mp': Color(0xFFEF6C00),
  'ip': Color(0xFFF9A825),
  'acc': Color(0xFF2E7D32),
  'range': Color(0xFF558B2F),
  'rob': Color(0xFFAD1457),
  'stab': Color(0xFF4E342E),
};

/// Filter chip id -> (label, groups).
const List<(String, String, List<String>)> gFilters = [
  ('all', 'All', []),
  ('sst', 'SST & Specificity', ['sst', 'spec']),
  ('loq', 'LOQ / LOD', ['loq']),
  ('lin', 'Linearity', ['lin']),
  ('prec', 'Precision', ['mp', 'ip']),
  ('acc', 'Accuracy & Range', ['acc', 'range']),
  ('rob', 'Robustness & stability', ['rob', 'stab']),
];

bool gMatchesFilter(String filter, String group) {
  if (filter == 'all') return true;
  for (final f in gFilters) {
    if (f.$1 == filter) return f.$3.contains(group);
  }
  return true;
}

/// Row of filter chips.
class GchsFilterChips extends StatelessWidget {
  const GchsFilterChips({super.key, required this.model});
  final GchsModel model;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 6, children: [
        for (final f in gFilters) ChoiceChip(label: Text(f.$2), selected: model.filter == f.$1, onSelected: (_) => model.setFilter(f.$1)),
      ]);
}

/// Collapsible card (the original's shared "sections").
class GchsCollapse extends StatelessWidget {
  const GchsCollapse({super.key, required this.id, required this.model, required this.title, this.subtitle, this.icon, required this.children});
  final String id;
  final GchsModel model;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Card(
        child: ExpansionTile(
          key: ValueKey('$id-${model.openVersion}'),
          initiallyExpanded: model.allOpen,
          leading: icon == null ? null : Icon(icon, size: 20),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: subtitle == null ? null : Text(subtitle!),
          shape: const Border(),
          collapsedShape: const Border(),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      );
}

class GchsExpandBar extends StatelessWidget {
  const GchsExpandBar({super.key, required this.model});
  final GchsModel model;
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        TextButton(onPressed: () => model.toggleAll(true), child: const Text('Expand all')),
        TextButton(onPressed: () => model.toggleAll(false), child: const Text('Collapse all')),
      ]);
}

/// Two-per-row responsive field wrapper.
class GchsGrid extends StatelessWidget {
  const GchsGrid({super.key, required this.children, this.width = 230});
  final List<Widget> children;
  final double width;
  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 14, runSpacing: 12, children: [for (final c in children) SizedBox(width: width, child: c)]);
}

// ------------------------------------------------------------------ prepare steps

String gSolventNames(GchsModel m, String id) {
  for (final s in m.solvents) {
    if (s.id == id) return s.name;
  }
  return id;
}

String _src(GchsDesignResult r, String id) {
  final rs = r.rawStocks[id];
  if (rs != null) return '${rs.code} ${rs.name}';
  final s = r.solutions[id];
  return s == null ? id : '${s.code} ${s.name}';
}

/// "How to prepare" lines of one designed solution.
List<String> gchsSteps(GchsModel m, GchsDesignResult r, GchsSolution s) {
  final out = <String>[];
  final unit = s.inVial ? 'headspace vial' : '${gFmt(s.finalVolume)} mL flask';
  for (final c in s.components) {
    if (c.weigh != null) {
      out.add('Weigh ${gFmt(c.mg)} mg ${gSolventNames(m, c.weigh!)} into the $unit.');
    } else if (c.matrix != null) {
      out.add('Weigh ${gFmt(c.mg)} mg ${c.matrix} into the $unit.');
    } else if (c.src != null) {
      out.add('Take ${gFmt(c.vol)} mL of ${_src(r, c.src!)}.');
    }
  }
  out.add(s.inVial ? 'Make up to ${gFmt(s.finalVolume)} mL with diluent, seal and mix.' : 'Make up with diluent to ${gFmt(s.finalVolume)} mL and mix.');
  if (s.note.isNotEmpty) out.add(s.note);
  if (s.prepNote != null && s.prepNote!.isNotEmpty) out.add(s.prepNote!);
  if (s.reps > 1) out.add('Prepare ${gFmt(s.reps)} separate ${s.inVial ? 'vials' : 'flasks'} for the study.');
  return out;
}

List<String> gchsStockSteps(GchsModel m, GchsRawStock k) => [
      for (final e in k.weights.entries) 'Weigh ${gFmt(e.value)} mg ${gSolventNames(m, e.key)}.',
      'Make up with diluent to ${gFmt(k.volumeMl)} mL and mix.',
      if (k.makeTimes > 1) 'Prepare ${gFmt(k.makeTimes)} flasks.',
    ];

/// Resulting concentration rows: solvent, conc, target, ok.
List<List<String>> gchsConcRows(GchsModel m, GchsSolution s) => [
      for (final e in s.concentrations.entries)
        [
          gSolventNames(m, e.key),
          '${gFmt(double.parse(e.value.toStringAsFixed(4)))} ug/mL',
          s.targets[e.key] == null ? '-' : '${gFmt(double.parse(s.targets[e.key]!.toStringAsFixed(4)))} ug/mL',
          (s.targets[e.key] == null || s.targets[e.key] == 0) ? '-' : ((e.value / s.targets[e.key]! - 1).abs() <= s.tol / 100 + 1e-9 ? 'OK' : 'Check'),
        ]
    ];
