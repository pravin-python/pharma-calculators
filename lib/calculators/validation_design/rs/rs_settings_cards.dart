import 'package:flutter/material.dart';

import '../../../engines/design/js_compat.dart';
import '../../../ui/ui.dart';
import 'rs_model.dart';
import 'rs_widgets.dart';

const List<double> _pipChips = [0.5, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 20, 25, 50];
const List<double> _flaskChips = [5, 10, 20, 25, 50, 100, 200, 250, 500, 1000];

const List<(String, String, String, String)> _approaches = [
  ('conservative', 'Conservative', 'Min. standard', 'Saves expensive standard (about 3-5 mg), compact 10-25 mL flasks.'),
  ('balanced', 'Balanced', 'Standard', 'Routine weights (about 5-12 mg), 25-50 mL flasks, standard pipettes.'),
  ('accurate', 'Accurate', 'Highest precision', 'Robust weights (10-25 mg or more), bulb pipettes only, U below 1.0 %.'),
];

/// Design approach + glassware + weighing limits + fitting tolerances.
class RsSettingsCards extends StatelessWidget {
  const RsSettingsCards(this.m, {super.key});
  final RsModel m;

  Widget _chips(List<double> sizes, List<double> on, bool pipette) {
    final maxPip = parseNum(m.f['gradMaxMl']) ?? 10;
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (final s in sizes)
        FilterChip(
          key: ValueKey('${pipette ? 'pip' : 'flask'}-${jsNum(s)}'),
          label: Text(jsNum(s)),
          selected: on.contains(s),
          onSelected: (_) => m.toggleGlass(pipette, s),
          labelStyle: TextStyle(color: pipette && s > maxPip ? Colors.grey : null),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final minP = m.f['minPipetteMl']!, maxP = m.f['gradMaxMl']!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Section(
        title: 'Design approach',
        subtitle: 'How impurity stocks and spiking intermediates are sized',
        trailing: m.sw['autoSizeForStudy']! ? const RsStatus('Zero shortfall active') : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 12, runSpacing: 12, children: [
            for (final a in _approaches)
              SizedBox(
                width: 300,
                child: InkWell(
                  key: ValueKey('approach-${a.$1}'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => m.setApproach(a.$1),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: m.approach == a.$1 ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outlineVariant, width: m.approach == a.$1 ? 2 : 1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [Icon(m.approach == a.$1 ? Icons.radio_button_checked : Icons.radio_button_off, size: 18), Text(a.$2, style: const TextStyle(fontWeight: FontWeight.w700)), RsStatus(a.$3, amber: a.$1 == 'accurate')]),
                      const SizedBox(height: 6),
                      Text(a.$4, style: const TextStyle(fontSize: 12.5)),
                    ]),
                  ),
                ),
              ),
          ]),
          SwitchField(label: 'Auto-size for the study (zero shortfall)', subtitle: 'Sizes raw stocks and the mix flask to cover every replicate run (recovery 3 x 3, precision 6 x, ...).', value: m.sw['autoSizeForStudy']!, onChanged: (v) => m.setSw('autoSizeForStudy', v)),
        ]),
      ),
      const SizedBox(height: 12),
      Section(
        title: 'Glassware available',
        subtitle: 'Click a size to add or remove it | the design uses only these',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Bulb (volumetric) pipettes, mL - sizes above the largest pipette volume are greyed', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          _chips(_pipChips, m.pipettes, true),
          const SizedBox(height: 12),
          const Text('Volumetric flasks, mL', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          _chips(_flaskChips, m.flasks, false),
          const SizedBox(height: 12),
          RsGrid(width: 300, children: [
            LabeledField(label: 'Other pipette sizes (type a list, mL)', value: m.pipettes.map(jsNum).join(', '), onChanged: (v) => m.setGlassText(true, v)),
            LabeledField(label: 'Other flask sizes (type a list, mL)', value: m.flasks.map(jsNum).join(', '), onChanged: (v) => m.setGlassText(false, v)),
          ]),
          const SizedBox(height: 12),
          RsGrid(children: [
            NumField(label: 'Minimum pipette volume', unit: 'mL', text: minP, onChanged: (v) => m.setF('minPipetteMl', v)),
            NumField(label: 'Largest designed flask', unit: 'mL', text: m.f['maxFlaskMl']!, onChanged: (v) => m.setF('maxFlaskMl', v)),
            NumField(label: 'Largest pipette volume (all pipettes)', unit: 'mL', text: maxP, onChanged: (v) => m.setF('gradMaxMl', v)),
          ]),
          SwitchField(label: 'Allow graduated pipettes (0.1 mL steps)', subtitle: 'Used only when they hit the target more exactly than a bulb pipette.', value: m.sw['allowGrad']!, onChanged: (v) => m.setSw('allowGrad', v)),
          SwitchField(label: 'Fine-tune stock weights (0.1 mg steps)', subtitle: 'Weights are adjusted to hit the target exactly.', value: m.sw['tuneWeights']!, onChanged: (v) => m.setSw('tuneWeights', v)),
          InfoBanner('Each solution is designed by choosing the flask and the volumes together. Bulb pipettes are preferred; 0.1 mL graduated volumes are used when they hit the target more exactly. Pipetted volumes stay between $minP mL and $maxP mL - below the minimum an intermediate dilution is added instead.'),
        ]),
      ),
      const SizedBox(height: 12),
      Section(
        title: 'Weighing limits',
        subtitle: 'Stock weight range and USP <41> balance checks',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Each stock is weighed within this range (the flask is chosen so the weight fits). The balance minimum weight (USP <41>) is checked against every weight, and the weighing uncertainty feeds the U (k=2) of each solution.', style: TextStyle(fontSize: 13)),
          const SizedBox(height: 12),
          RsGrid(children: [
            NumField(label: 'Impurity weight, minimum', unit: 'mg', text: m.f['minWeightMg']!, onChanged: (v) => m.setF('minWeightMg', v)),
            NumField(label: 'Impurity weight, maximum', unit: 'mg', text: m.f['maxWeightMg']!, onChanged: (v) => m.setF('maxWeightMg', v)),
            NumField(label: 'Balance min. weight (USP <41>)', unit: 'mg', hint: 'Not checked', text: m.f['balanceMinMg']!, onChanged: (v) => m.setF('balanceMinMg', v)),
            NumField(label: 'Weighing uncertainty', unit: 'mg', text: m.f['balanceUMg']!, onChanged: (v) => m.setF('balanceUMg', v)),
            NumField(label: 'Flag U (k=2) above', unit: '%', text: m.f['maxUPct']!, onChanged: (v) => m.setF('maxUPct', v)),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      Section(
        title: 'Fitting tolerances',
        subtitle: 'Allowed shift from each target so the design fits your glassware',
        child: RsGrid(children: [
          NumField(label: 'LOQ / LOD', unit: '%', text: m.f['tolLoqPct']!, onChanged: (v) => m.setF('tolLoqPct', v)),
          NumField(label: 'Other levels', unit: '%', text: m.f['tolLevelPct']!, onChanged: (v) => m.setF('tolLevelPct', v)),
        ]),
      ),
    ]);
  }
}
