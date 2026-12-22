import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'rs_model.dart';
import 'rs_text.dart';
import 'rs_widgets.dart';

/// Validation parameters: one row per study (include switch, description, spike % / preps / setting / levels).
class RsParamsGrid extends StatelessWidget {
  const RsParamsGrid(this.m, {super.key});
  final RsModel m;

  Widget _num(String key, String label, {String? unit}) => SizedBox(width: 120, child: NumField(label: label, unit: unit, text: m.f[key]!, onChanged: (v) => m.setF(key, v)));

  Widget _levels(String label, List<String> levels, String id) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 12.5)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (var i = 0; i < levels.length; i++)
            SizedBox(
              width: 92,
              child: Stack(alignment: Alignment.centerRight, children: [
                GridTextCell(key: ValueKey('$id-lv$i'), value: levels[i], onChanged: (v) => m.mutate(() => levels[i] = v)),
                if (levels.length > 1) InkWell(onTap: () => m.mutate(() => levels.removeAt(i)), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.close, size: 12))),
              ]),
            ),
          IconButton.outlined(
            key: ValueKey('$id-add'),
            tooltip: 'Add level',
            icon: const Icon(Icons.add, size: 16),
            onPressed: () => m.mutate(() {
              final last = levels.isEmpty ? 100.0 : (parseNum(levels.last) ?? 100);
              levels.add(nm(last + 20));
            }),
          ),
        ]),
      ]);

  Widget _row(String key, String title, String sub, List<Widget> fields, {String? chip}) {
    final on = m.studyOn(key);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.25)))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Switch(
          key: ValueKey('study-$key'),
          value: on,
          onChanged: (v) {
            if (key == 'specOn') {
              m.mutate(() {
                m.sw['indivOn'] = v;
                m.sw['specSpikeOn'] = v && m.sw['specSpikeOn']!;
              });
            } else {
              m.setSw(key, v);
            }
          },
        ),
        SizedBox(
          width: 230,
          child: Padding(
            padding: const EdgeInsets.only(top: 6, right: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(sub, style: const TextStyle(fontSize: 12)),
              if (chip != null && on) Padding(padding: const EdgeInsets.only(top: 4), child: RsStatus(chip, amber: false)),
            ]),
          ),
        ),
        Expanded(
          child: on
              ? Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.end, children: fields)
              : const Padding(padding: EdgeInsets.only(top: 12), child: Text('-')),
        ),
      ]),
    );
  }

  Widget _check(String key, String label) => SizedBox(width: 190, child: CheckboxListTile(dense: true, contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, title: Text(label, style: const TextStyle(fontSize: 13)), value: m.sw[key]!, onChanged: (v) => m.setSw(key, v ?? false)));

  @override
  Widget build(BuildContext context) {
    return Section(
      title: 'Validation parameters',
      subtitle: '${m.studiesOn} of 9 included | spike and levels in % of each specification limit',
      child: Column(children: [
        _row('sysPrecOn', 'System precision', 'Replicate injections of the standard', [_num('sysPrecInj', 'Injections')]),
        _row('specOn', 'Specificity', 'Individual impurities and spiked test', [
          _num('indivPct', 'Spike %', unit: '%'),
          _check('indivOn', 'Individual'),
          _check('specSpikeOn', 'Spiked test'),
          _num('specSpikePct', 'Spiked test %', unit: '%'),
        ]),
        _row('loqOn', 'LOQ & LOD', 'Every impurity and the API', [_num('lodRatio', 'LOD ratio (x LOQ)')], chip: 'LOQ + LOD'),
        _row('linOn', 'Linearity', 'LOQ plus the levels', [_levels('Levels (% of limit)', m.linLevels, 'lin')], chip: 'LOQ'),
        _row('mpOn', 'Method precision', 'Independent spiked preparations', [_num('mpPct', 'Spike %', unit: '%'), _num('mpReps', 'Preps')]),
        _row('ipOn', 'Intermediate precision', 'Another day, analyst or column', [_num('ipPct', 'Spike %', unit: '%'), _num('ipReps', 'Preps')]),
        _row('recOn', 'Accuracy / recovery', 'Preps per level, LOQ and each level', [_num('recReps', 'Preps per level'), _levels('Levels (% of limit)', m.recLevels, 'rec')], chip: 'LOQ'),
        _row('robOn', 'Robustness', 'Varied chromatographic conditions', [_num('robPct', 'Spike %', unit: '%'), _num('robN', 'Conditions')]),
        _row('stabOn', 'Solution stability', 'Bench / autosampler, re-injected', [_num('stabPct', 'Spike %', unit: '%'), _check('stabAsIs', 'Also as-is sample')]),
      ]),
    );
  }
}
