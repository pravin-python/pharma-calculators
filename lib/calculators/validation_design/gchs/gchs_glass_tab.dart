import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'gchs_model.dart';
import 'gchs_widgets.dart';

class GchsGlassTab extends StatelessWidget {
  const GchsGlassTab({super.key, required this.model});
  final GchsModel model;

  @override
  Widget build(BuildContext context) {
    final m = model;
    Widget txt(String label, String key, {String? hint, bool list = false}) => list
        ? LabeledField(label: label, value: m.gw[key] ?? '', onChanged: (v) => m.edit(() => m.gw[key] = v))
        : NumField(label: label, hint: hint, text: m.gw[key] ?? '', onChanged: (v) => m.edit(() => m.gw[key] = v));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Section(title: 'Glassware & weighing', subtitle: 'Check the pipettes, flasks and weight limits the design may use, then press Calculate.', children: []),
      const SizedBox(height: 12),
      Section(title: 'Glassware, Weighing & Tolerances', children: [
        GchsGrid(width: 340, children: [
          txt('Volumetric pipettes available (mL)', 'pipettes', list: true),
          txt('Volumetric flasks available (mL)', 'flasks', list: true),
        ]),
        const SizedBox(height: 12),
        GchsGrid(children: [
          txt('Largest flask (mL)', 'maxFlaskMl'),
          txt('Solvent min weight (mg)', 'solvMin'),
          txt('Solvent max weight (mg)', 'solvMax'),
          txt('Balance minimum weight, USP <41> (mg)', 'balMin', hint: 'Not checked'),
          txt('Allowed shift (%)', 'tol'),
          txt('LOQ / LOD shift (%)', 'tolLoq'),
        ]),
        SwitchField(
            label: 'Allow graduated-pipette volumes (0.1 mL steps)',
            subtitle: m.allowGrad ? null : 'Off: volumetric (bulb) pipettes only.',
            value: m.allowGrad,
            onChanged: (v) => m.edit(() => m.allowGrad = v)),
        if (m.allowGrad) SizedBox(width: 230, child: txt('Largest graduated pipette (mL)', 'gradMaxMl')),
      ]),
      const SizedBox(height: 12),
      CardBox(
        child: Row(children: [
          Expanded(
              child: Text('Sample: ${m.sampleMg} mg into ${m.sampleVol} mL  |  ${m.valid.length} residual solvent(s)', style: const TextStyle(fontSize: 13))),
          FilledButton(
            key: const ValueKey('gchs-calc'),
            onPressed: m.busy
                ? null
                : () {
                    if (!m.calculate(jump: true)) showToast(context, m.error ?? 'Calculation failed.');
                  },
            child: Text(m.busy ? 'Calculating...' : (m.calculated ? 'Recalculate' : 'Calculate')),
          ),
        ]),
      ),
      if (m.error != null) ...[const SizedBox(height: 10), InfoBanner(m.error!, kind: BannerKind.error)],
    ]);
  }
}
