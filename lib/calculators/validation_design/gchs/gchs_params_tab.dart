import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'gchs_model.dart';
import 'gchs_widgets.dart';

enum _K { num, sw, levels, src }

class _F {
  const _F(this.label, this.key, this.kind);
  final String label, key;
  final _K kind;
}

class _P {
  const _P(this.on, this.title, this.sub, this.icon, this.fields);
  final String on, title, sub;
  final IconData icon;
  final List<_F> fields;
}

const _params = <_P>[
  _P('sstOn', 'System Precision (SST)', 'Standard preparations injected from replicate vials.', Icons.speed, [_F('Standard preps', 'sstN', _K.num), _F('Vials each', 'sstVials', _K.num)]),
  _P('specOn', 'Specificity', 'Blank vials and individual solvent identification.', Icons.filter_alt_outlined,
      [_F('Individual solvent solutions', 'specIndiv', _K.sw), _F('Blank vials', 'specBlanks', _K.num)]),
  _P('loqOn', 'LOD & LOQ', 'Sensitivity solutions at a % of each solvent limit.', Icons.vertical_align_bottom,
      [_F('LOQ (% of limit)', 'loqPct', _K.num), _F('LOD ratio (x LOQ)', 'lodRatio', _K.num), _F('LOQ vials', 'loqVials', _K.num), _F('LOD vials', 'lodVials', _K.num)]),
  _P('linOn', 'Linearity', 'Levels as % of each solvent limit.', Icons.show_chart,
      [_F('Levels (% of limit)', 'linLevelsStr', _K.levels), _F('Replicates per level', 'linReps', _K.num), _F('Prepared from', 'linSrc', _K.src)]),
  _P('mpOn', 'Method Precision', 'Independent sample preparations (repeatability).', Icons.repeat,
      [_F('Spiked at 100% of limit', 'mpSpiked', _K.sw), _F('Sample preparations', 'mpN', _K.num)]),
  _P('ipOn', 'Intermediate Precision', 'Different analyst, instrument or day.', Icons.people_outline,
      [_F('Spiked at 100% of limit', 'ipSpiked', _K.sw), _F('Sample preparations', 'ipN', _K.num)]),
  _P('accOn', 'Accuracy / Recovery', 'Sample spiked at each level (% of limit).', Icons.track_changes,
      [_F('Levels (% of limit)', 'accLevelsStr', _K.levels), _F('Preps per level', 'accReps', _K.num)]),
  _P('robOn', 'Robustness', 'Deliberate variations in GC-HS conditions.', Icons.tune, [_F('Conditions', 'robConds', _K.num), _F('Reps per condition', 'robReps', _K.num)]),
  _P('rangeOn', 'Range', 'Preparations at the range extremes.', Icons.straighten, [_F('Preparations', 'rangeN', _K.num)]),
  _P('stabOn', 'Solution Stability', 'Standard and spiked sample re-injected over time.', Icons.hourglass_bottom, []),
];

class GchsParamsTab extends StatelessWidget {
  const GchsParamsTab({super.key, required this.model});
  final GchsModel model;

  @override
  Widget build(BuildContext context) {
    final m = model;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Section(
          title: 'Validation parameters',
          subtitle: 'Tick the parameters to include. Levels (% of each solvent limit) and preparations are set inside each parameter.',
          children: []),
      for (final pr in _params) ...[
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(pr.icon, size: 20),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(pr.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(pr.sub, style: const TextStyle(fontSize: 12)),
                ])),
                Switch(key: ValueKey('sw-${pr.on}'), value: m.on[pr.on] ?? false, onChanged: (v) => m.edit(() => m.on[pr.on] = v)),
              ]),
              if ((m.on[pr.on] ?? false) && pr.fields.isNotEmpty) ...[
                const SizedBox(height: 10),
                GchsGrid(children: [for (final f in pr.fields) _field(context, m, f)]),
              ],
            ]),
          ),
        ),
      ],
      const SizedBox(height: 12),
      Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: () => m.setTab(2), child: const Text('Next: glassware & weighing'))),
    ]);
  }

  Widget _field(BuildContext context, GchsModel m, _F f) => switch (f.kind) {
        _K.num => NumField(label: f.label, text: m.p[f.key] ?? '', onChanged: (v) => m.edit(() => m.p[f.key] = v)),
        _K.sw => SwitchField(label: f.label, value: m.on[f.key] ?? false, onChanged: (v) => m.edit(() => m.on[f.key] = v)),
        _K.src => DropdownField<String>(
            label: f.label,
            value: m.p[f.key] == 'std' ? 'std' : 'stock',
            items: const ['stock', 'std'],
            itemLabel: (v) => v == 'std' ? 'Standard' : 'Stock',
            onChanged: (v) => m.edit(() => m.p[f.key] = v ?? 'stock')),
        _K.levels => _Levels(model: m, f: f),
      };
}

class _Levels extends StatelessWidget {
  const _Levels({required this.model, required this.f});
  final GchsModel model;
  final _F f;
  @override
  Widget build(BuildContext context) {
    final lv = gParseList(model.p[f.key] ?? '');
    void set(List<double> l) => model.edit(() => model.p[f.key] = l.map(gFmt).join(', '));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${f.label} | ${lv.length} levels', style: const TextStyle(fontSize: 12.5)),
      const SizedBox(height: 6),
      Wrap(spacing: 6, runSpacing: 4, children: [
        for (var i = 0; i < lv.length; i++) InputChip(label: Text(gFmt(lv[i])), onDeleted: () => set([...lv]..removeAt(i))),
        ActionChip(
            avatar: const Icon(Icons.add, size: 14),
            label: const Text('Add level'),
            onPressed: () async {
              final c = TextEditingController();
              final v = await showDialog<String>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                        title: const Text('Add level (% of limit)'),
                        content: TextField(controller: c, autofocus: true, keyboardType: TextInputType.number),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Add')),
                        ],
                      ));
              final x = double.tryParse(v ?? '');
              if (x != null && x > 0) set([...lv, x]..sort());
            }),
      ]),
    ]);
  }
}
