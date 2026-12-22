// Dissolution design: "Parameters" and "Glassware" tabs.
import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import '../common/ad_widgets.dart';
import 'diss_model.dart';

class DissParamsTab extends StatelessWidget {
  const DissParamsTab(this.m, {super.key});
  final DissDesignModel m;

  Map<String, dynamic> get p => m.p;
  bool _b(String k) => p[k] == true;
  void _on(String k, bool v) => m.edit(() => p[k] = v);
  Widget _num(String label, String k) => NumField(label: label, text: sv(p, k), onChanged: (v) => m.edit(() => p[k] = v));
  Widget _sw(String label, String k) => SwitchField(label: label, value: _b(k), onChanged: (v) => m.edit(() => p[k] = v));

  @override
  Widget build(BuildContext context) {
    List<String> lv(String k) => (p[k] as List).cast<String>();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Validation parameters', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      const Text('Tick the parameters to include. Levels and number of preparations are set inside each parameter.'),
      const SizedBox(height: 12),
      ParamCard(title: 'System Precision (SST)', subtitle: 'Standard preparations and standard check.', on: _b('sstOn'), onChanged: (v) => _on('sstOn', v), body: _num('Standard preparations', 'sstN')),
      ParamCard(title: 'Specificity', subtitle: 'Medium blank and placebo in vessel for each strength.', on: _b('specOn'), onChanged: (v) => _on('specOn', v), icon: Icons.filter_alt_outlined),
      ParamCard(
        title: 'Linearity',
        subtitle: 'Levels as % of 100% release.',
        on: _b('linOn'),
        onChanged: (v) => _on('linOn', v),
        icon: Icons.show_chart,
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DropdownField<String>(label: 'Prepared from', value: p['linSrc'] as String?, items: const ['stock', 'weigh'], itemLabel: (v) => v == 'stock' ? 'Separate Linearity Stock Solution' : 'Standard Stock (STD-STK-1 / STD-1)', onChanged: (v) => m.edit(() => p['linSrc'] = v)),
          const SizedBox(height: 12),
          LevelsEditor(title: 'Levels (% of release)', prefix: 'L', noun: 'Linearity level', addLabel: 'Add linearity level', levels: lv('lin'), onChanged: (i, v) => m.edit(() => lv('lin')[i] = v), onAdd: () => m.addLevel('lin'), onRemove: (i) => m.edit(() => lv('lin').removeAt(i))),
        ]),
      ),
      ParamCard(title: 'Method Precision', subtitle: 'Units dissolved in separate vessels (repeatability).', on: _b('mpOn'), onChanged: (v) => _on('mpOn', v), icon: Icons.repeat, body: Column(children: [_num('Units (vessels)', 'mpN'), _sw('Test each strength', 'mpPer')])),
      ParamCard(title: 'Intermediate Precision', subtitle: 'Different analyst, instrument or day.', on: _b('ipOn'), onChanged: (v) => _on('ipOn', v), icon: Icons.group_outlined, body: Column(children: [_num('Units (vessels)', 'ipN'), _sw('Test each strength', 'ipPer')])),
      ParamCard(
        title: 'Accuracy / Recovery',
        subtitle: 'API added to placebo in vessel at each level.',
        on: _b('accOn'),
        onChanged: (v) => _on('accOn', v),
        icon: Icons.track_changes,
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FieldGrid(children: [
            _num('Vessels per level', 'accReps'),
            DropdownField<String>(label: 'API addition', value: p['accMode'] as String?, items: const ['weigh', 'stock'], itemLabel: (v) => v == 'weigh' ? 'Weigh API into vessel' : 'Spike from Accuracy Stock Solution', onChanged: (v) => m.edit(() => p['accMode'] = v)),
          ]),
          const SizedBox(height: 12),
          LevelsEditor(title: 'Levels (% of label claim)', prefix: 'A', noun: 'Accuracy level', addLabel: 'Add accuracy level', levels: lv('acc'), onChanged: (i, v) => m.edit(() => lv('acc')[i] = v), onAdd: () => m.addLevel('acc'), onRemove: (i) => m.edit(() => lv('acc').removeAt(i))),
        ]),
      ),
      ParamCard(
        title: 'Robustness',
        subtitle: 'Deliberate changes in dissolution and chromatographic conditions.',
        on: _b('robOn'),
        onChanged: (v) => _on('robOn', v),
        icon: Icons.tune,
        body: FieldGrid(children: [_num('Dissolution conditions', 'robDConds'), _num('Units per condition', 'robDUnits'), _num('HPLC / UV conditions', 'robHConds'), _num('Units per condition (HPLC / UV)', 'robHUnits')]),
      ),
      ParamCard(title: 'Range', subtitle: 'Vessels at the range extremes.', on: _b('rangeOn'), onChanged: (v) => _on('rangeOn', v), icon: Icons.straighten, body: _num('Vessels', 'rangeN')),
      ParamCard(title: 'Filter Study', subtitle: 'Filtered vs centrifuged / unfiltered sample.', on: _b('filtOn'), onChanged: (v) => _on('filtOn', v), icon: Icons.filter_list, body: FieldGrid(children: [_num('Filters', 'filtFilters'), _num('Units', 'filtUnits')])),
      ParamCard(title: 'Solution Stability', subtitle: 'Standard and sample solutions re-analysed over time.', on: _b('stabOn'), onChanged: (v) => _on('stabOn', v), icon: Icons.schedule),
      Align(alignment: Alignment.centerLeft, child: FilledButton(onPressed: () => m.setTab(DissTab.glass), child: const Text('Next: glassware & weighing →'))),
    ]);
  }
}

class DissGlassTab extends StatelessWidget {
  const DissGlassTab(this.m, {super.key});
  final DissDesignModel m;
  Map<String, dynamic> get g => m.g;
  Widget _t(String label, String k, {String? hint}) => NumField(label: label, hint: hint, text: sv(g, k), onChanged: (v) => m.edit(() => g[k] = v));

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Glassware & weighing', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const Text('Check the pipettes, flasks and weight limits the design may use, then press Calculate.'),
        const SizedBox(height: 12),
        Collapsible(
          title: 'Glassware, Weighing & Tolerance',
          open: !m.closed.contains('glass'),
          onToggle: () => m.toggleSection('glass'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LabeledField(label: 'Volumetric pipettes available (mL)', value: sv(g, 'pipettes'), onChanged: (v) => m.edit(() => g['pipettes'] = v)),
            const SizedBox(height: 12),
            LabeledField(label: 'Volumetric flasks available (mL)', value: sv(g, 'flasks'), onChanged: (v) => m.edit(() => g['flasks'] = v)),
            const SizedBox(height: 12),
            FieldGrid(children: [_t('Largest flask (mL)', 'maxFlask'), _t('Minimum pipette volume (mL)', 'minPipette', hint: 'blank = smallest pipette')]),
            SwitchField(label: 'Allow graduated-pipette volumes (0.1 mL steps)', subtitle: 'Off: volumetric (bulb) pipettes only.', value: g['allowGrad'] == true, onChanged: (v) => m.edit(() => g['allowGrad'] = v)),
            _t('Largest graduated pipette (mL)', 'gradMax'),
            const SizedBox(height: 12),
            FieldGrid(children: [_t('API min weight (mg)', 'apiMin'), _t('API max weight (mg)', 'apiMax'), _t('Balance min weight (mg)', 'balMin', hint: 'blank = not checked'), _t('Allowed shift (%)', 'tol')]),
            const SizedBox(height: 8),
            SwitchField(
              label: 'Correct standard weights for potency',
              subtitle: "Uses each standard's CoA potency (% as is). Off: weigh nominal. The salt / base conversion factor is always applied.",
              value: g['applyPotency'] == true,
              onChanged: (v) => m.edit(() => g['applyPotency'] = v),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Collapsible(
          title: 'Stock design pins (optional)',
          subtitle: 'Fix the linearity / accuracy stock instead of letting the designer choose it',
          open: !m.closed.contains('pins'),
          onToggle: () => m.toggleSection('pins'),
          child: FieldGrid(children: [
            _t('Linearity stock flask (mL)', 'linStockMl', hint: 'auto'),
            _t('Linearity stock (x 100% level)', 'linFactor', hint: 'auto'),
            _t('Accuracy stock flask (mL)', 'accStockMl', hint: 'auto'),
            _t('Accuracy pipette for 100% (mL)', 'accPipette', hint: 'auto'),
          ]),
        ),
      ]);
}
