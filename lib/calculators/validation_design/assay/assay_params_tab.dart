// Assay design: "Parameters" and "Glassware" tabs.
import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import '../common/ad_widgets.dart';
import 'assay_model.dart';

class AssayParamsTab extends StatelessWidget {
  const AssayParamsTab(this.m, {super.key});
  final AssayDesignModel m;

  Map<String, dynamic> get p => m.p;
  bool _b(String k) => p[k] == true;
  Widget _num(String label, String k, {String? unit}) => NumField(label: label, unit: unit, text: sv(p, k), onChanged: (v) => m.edit(() => p[k] = v));
  Widget _sw(String label, String k, {String? sub}) => SwitchField(label: label, subtitle: sub, value: _b(k), onChanged: (v) => m.edit(() => p[k] = v));
  void _on(String k, bool v) => m.edit(() => p[k] = v);

  @override
  Widget build(BuildContext context) {
    final api = m.api;
    List<String> lv(String k) => (p[k] as List).cast<String>();
    final strengths = m.list('strengths');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Validation parameters', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      const Text('Tick the parameters to include. Levels and number of preparations are set inside each parameter (% of the nominal test concentration).'),
      const SizedBox(height: 12),
      ParamCard(title: 'System Precision (SST)', subtitle: 'Standard preparations for replicate injections (system suitability / system precision).', on: _b('sstOn'), onChanged: (v) => _on('sstOn', v), body: _num('Standard preps', 'sstCount')),
      ParamCard(
        title: 'Specificity',
        subtitle: api ? 'API sample spiked with impurities.' : 'Sample spiked with impurities, plus placebo.',
        on: _b('specOn'),
        onChanged: (v) => _on('specOn', v),
        icon: Icons.filter_alt_outlined,
        body: Column(children: [
          _num('Impurity spike (% of assay)', 'specSpike', unit: '%'),
          _sw('Individual impurity solutions', 'specIndiv'),
          if (!api) _sw('Placebo preparation for each strength', 'specPlacebo'),
        ]),
      ),
      ParamCard(
        title: 'Linearity',
        subtitle: 'Calibration levels around the nominal test concentration.',
        on: _b('linOn'),
        onChanged: (v) => _on('linOn', v),
        icon: Icons.show_chart,
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DropdownField<String>(label: 'Prepared from', value: p['linSrc'] as String?, items: const ['stock', 'dilution', 'weigh'], itemLabel: (v) => const {'stock': 'Separate stock', 'dilution': 'Standard stock', 'weigh': 'Weigh each level'}[v]!, onChanged: (v) => m.edit(() => p['linSrc'] = v)),
          const SizedBox(height: 12),
          LevelsEditor(title: 'Levels (% of test conc.)', prefix: 'L', noun: 'Linearity level', addLabel: 'Add linearity level', levels: lv('lin'), onChanged: (i, v) => m.edit(() => lv('lin')[i] = v), onAdd: () => m.addLevel('lin'), onRemove: (i) => m.edit(() => lv('lin').removeAt(i))),
        ]),
      ),
      ParamCard(
        title: 'Method Precision',
        subtitle: 'Assay of independent sample preparations (repeatability).',
        on: _b('mpOn'),
        onChanged: (v) => _on('mpOn', v),
        icon: Icons.repeat,
        body: Column(children: [_num('Preparations', 'mpCount'), if (!api) _sw('Repeat for each dosage strength', 'mpPer')]),
      ),
      ParamCard(title: 'Intermediate Precision', subtitle: 'Different analyst, instrument or day.', on: _b('ipOn'), onChanged: (v) => _on('ipOn', v), icon: Icons.group_outlined, body: _num('Preparations', 'ipCount')),
      ParamCard(
        title: 'Accuracy (Recovery)',
        subtitle: api ? 'Recovery across the assay range (API without placebo).' : 'Recovery across the assay range from placebo matrix.',
        on: _b('accOn'),
        onChanged: (v) => _on('accOn', v),
        icon: Icons.track_changes,
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FieldGrid(children: [
            DropdownField<String>(label: 'Spiking mode', value: p['accMode'] as String?, items: const ['weigh', 'stock'], itemLabel: (v) => v == 'weigh' ? 'Direct weighing' : 'Stock spiking', onChanged: (v) => m.edit(() => p['accMode'] = v)),
            _num('Preps per level', 'accReps'),
          ]),
          const SizedBox(height: 12),
          LevelsEditor(title: 'Levels (% of test conc.)', prefix: 'A', noun: 'Accuracy level', addLabel: 'Add accuracy level', levels: lv('acc'), onChanged: (i, v) => m.edit(() => lv('acc')[i] = v), onAdd: () => m.addLevel('acc'), onRemove: (i) => m.edit(() => lv('acc').removeAt(i))),
          if (!api && strengths.length > 1)
            _sw('Add recovery corners for the other strengths', 'accCorners', sub: 'Lowest strength at the lowest level and highest strength at the highest, each in its own placebo — the extreme excipient-to-API ratios.'),
        ]),
      ),
      ParamCard(title: 'Robustness', subtitle: 'Assay under deliberate chromatographic variations.', on: _b('robOn'), onChanged: (v) => _on('robOn', v), icon: Icons.tune, body: _num('Conditions', 'robConds')),
      ParamCard(title: 'Range', subtitle: 'Confirmation at the lowest and highest accuracy levels.', on: _b('rangeOn'), onChanged: (v) => _on('rangeOn', v), icon: Icons.straighten, body: _num('Replicates', 'rangeCount')),
      ParamCard(title: 'Filter Study', subtitle: 'Centrifuged vs filtered (membrane adsorption).', on: _b('filtOn'), onChanged: (v) => _on('filtOn', v), icon: Icons.filter_list, body: _num('Filters', 'filtFilters')),
      ParamCard(title: 'Solution Stability', subtitle: 'Standard and unspiked test solution over time.', on: _b('stabOn'), onChanged: (v) => _on('stabOn', v), icon: Icons.schedule),
      if (!api)
        ParamCard(
          title: 'Content Uniformity (USP <905>)',
          subtitle: 'Single-unit assay preparations (optional).',
          on: _b('cuOn'),
          onChanged: (v) => _on('cuOn', v),
          icon: Icons.grid_view,
          body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _num('Units', 'cuUnits'),
            const SizedBox(height: 12),
            const Text('Preparation per strength', style: TextStyle(fontWeight: FontWeight.w600)),
            const Text('One unit is dissolved in the first flask, then diluted. Leave blank and the designer chooses glassware so each strength is injected inside the linearity range. Aliquot 0 = no dilution step.', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            for (final s in strengths) ...[
              Text(sv(s, 'name').isEmpty ? 'Strength' : sv(s, 'name'), style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              FieldGrid(cols: 3, minWidth: 140, children: [
                NumField(label: 'First flask', hint: 'auto', text: sv(s, 'cuFlask'), onChanged: (v) => m.edit(() => s['cuFlask'] = v)),
                NumField(label: 'Aliquot', hint: 'auto', text: sv(s, 'cuAl'), onChanged: (v) => m.edit(() => s['cuAl'] = v)),
                NumField(label: 'Dilute to', hint: 'auto', text: sv(s, 'cuDil'), onChanged: (v) => m.edit(() => s['cuDil'] = v)),
              ]),
              const SizedBox(height: 10),
            ],
          ]),
        ),
      Align(alignment: Alignment.centerLeft, child: FilledButton(onPressed: () => m.setTab(AssayTab.glass), child: const Text('Next: glassware & weighing →'))),
    ]);
  }
}

class AssayGlassTab extends StatelessWidget {
  const AssayGlassTab(this.m, {super.key});
  final AssayDesignModel m;

  Map<String, dynamic> get g => m.g;
  Widget _t(String label, String k, {String? unit, String? hint}) => NumField(label: label, unit: unit, hint: hint, text: sv(g, k), onChanged: (v) => m.edit(() => g[k] = v));

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Glassware & weighing', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      const Text('Check the pipettes, flasks and weight limits the design may use, then press Calculate.'),
      const SizedBox(height: 12),
      Collapsible(
        title: 'Weighing & Glassware',
        subtitle: 'Available pipettes and flasks, weight ranges and balance limit',
        open: !m.closed.contains('glass'),
        onToggle: () => m.toggleSection('glass'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          LabeledField(label: 'Volumetric pipettes available (mL, comma-separated)', value: sv(g, 'pipettes'), onChanged: (v) => m.edit(() => g['pipettes'] = v)),
          const SizedBox(height: 12),
          LabeledField(label: 'Volumetric flasks available (mL, comma-separated)', value: sv(g, 'flasks'), onChanged: (v) => m.edit(() => g['flasks'] = v)),
          const SizedBox(height: 12),
          FieldGrid(cols: 3, minWidth: 180, children: [
            _t('Largest flask (mL)', 'maxFlask'),
            _t('Minimum pipette volume (mL)', 'minPipette', hint: 'blank = smallest pipette'),
            _t('Allowed shift from target (%)', 'tol'),
            _t('Active stock min (mg)', 'apiMin'),
            _t('Active stock max (mg)', 'apiMax'),
            const SizedBox.shrink(),
            _t('Impurity stock min (mg)', 'impMin'),
            _t('Impurity stock max (mg)', 'impMax'),
            const SizedBox.shrink(),
          ]),
          const SizedBox(height: 12),
          _t('Balance minimum weight, USP <41> (mg) — blank = not checked', 'balMin', hint: 'e.g. 10.0'),
          const SizedBox(height: 8),
          SwitchField(label: 'Allow graduated-pipette volumes (0.1 mL steps)', value: g['allowGrad'] == true, onChanged: (v) => m.edit(() => g['allowGrad'] = v)),
          _t('Largest graduated pipette (mL)', 'gradMax'),
          const SizedBox(height: 8),
          SwitchField(
            label: 'Correct standard weights for potency',
            subtitle: "Uses each standard's CoA potency (% as is). Off: weigh nominal. The salt / base conversion factor is always applied.",
            value: m.p['applyPotency'] == true,
            onChanged: (v) => m.edit(() => m.p['applyPotency'] = v),
          ),
        ]),
      ),
    ]);
  }
}
