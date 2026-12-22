/// HPLC-only cards of the Chromatographic Adjustments screen: column dimensions, flow / injection scaling and
/// gradient time points with dwell-volume correction.
library;

import 'package:flutter/material.dart';

import '../../engines/chrom_adjustments.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import 'chrom_adjustments_cards.dart';
import 'chrom_adjustments_model.dart';

class ColumnCard extends StatelessWidget {
  const ColumnCard({super.key, required this.tab, required this.form, required this.analysis, required this.onChanged});
  final ChromTab tab;
  final AdjustForm form;
  final TabAnalysis analysis;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final t = tab.key;
    final grd = tab == ChromTab.grd;
    final tpp = form.tpp[t] ?? false;
    final nLabel = grd ? '(tR/wh)²' : 'Plate count N';
    final dim = analysis.col?.dim;
    Widget f(String k, String label, String unit) => Expanded(child: NumField(
        label: label, unit: unit.isEmpty ? null : unit, text: form['$t.$k'],
        onChanged: (x) {
          form['$t.$k'] = x;
          onChanged();
        }));
    Widget row(List<Widget> c) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(children: [for (var i = 0; i < c.length; i++) ...[if (i > 0) const SizedBox(width: 12), c[i]]]));
    return Section(
      title: 'Column dimensions and particle size',
      subtitle: 'L/dp must stay within -25 % to +50 % of the monograph column',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        row([f('L1', 'Monograph column length L1', 'mm'), f('dc1', 'Monograph internal diameter dc1', 'mm'), f('dp1', 'Monograph particle size dp1', 'µm')]),
        row([f('L2', 'Proposed column length L2', 'mm'), f('dc2', 'Proposed internal diameter dc2', 'mm'), f('dp2', 'Proposed particle size dp2', 'µm')]),
        SwitchField(label: 'Totally porous to superficially porous (TPP to SPP) change', value: tpp, onChanged: (v) {
          form.tpp[t] = v;
          onChanged();
        }),
        if (tpp) ...[
          row([f('n1', '$nLabel 1 (monograph column)', ''), f('n2', '$nLabel 2 (proposed column)', '')]),
          Text(grd
              ? 'Efficiency is checked with (tR/wh)² of the principal peak, which must stay within -25 % to +50 %.'
              : 'Requires identical substituent chemistry and plate count N within -25 % to +50 %.'),
        ],
        if (dim != null) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            SizedBox(width: 170, child: StatTile(label: 'L/dp monograph', value: fmt(dim.ldp1))),
            SizedBox(width: 170, child: StatTile(label: 'L/dp proposed', value: fmt(dim.ldp2))),
            SizedBox(width: 200, child: StatTile(label: 'L/dp deviation', value: fmt(dim.ldpDeviationPct, 1), unit: '%', verdict: dim.ldpPass ? Verdict.pass : Verdict.fail)),
            if (dim.secondaryDeviationPct != null)
              SizedBox(width: 200, child: StatTile(label: '${grd ? '(tR/wh)²' : 'N'} deviation', value: fmt(dim.secondaryDeviationPct, 1), unit: '%', verdict: (dim.secondaryPass ?? false) ? Verdict.pass : Verdict.fail)),
          ]),
          const SizedBox(height: 12),
          InfoBanner('${dim.verdictTitle}\n${dim.verdictDetails}', kind: dim.overallPass ? BannerKind.success : BannerKind.error),
        ],
      ]),
    );
  }
}

class FlowCard extends StatelessWidget {
  const FlowCard({super.key, required this.tab, required this.form, required this.analysis, required this.onChanged});
  final ChromTab tab;
  final AdjustForm form;
  final TabAnalysis analysis;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final t = tab.key;
    final col = analysis.col;
    final flowRange = col?.f2 != null ? isoFlowRange(col!.f2!) : null;
    Widget f(String k, String label, String unit) => NumField(label: label, unit: unit, text: form['$t.$k'], onChanged: (x) {
          form['$t.$k'] = x;
          onChanged();
        });
    return Section(
      title: 'Flow rate and injection volume',
      subtitle: 'F2 = F1 x (dc2² x dp1) / (dc1² x dp2)  -  V2 = V1 x (L2 x dc2²) / (L1 x dc1²)',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: f('f1', 'Monograph flow F1', 'mL/min')),
          const SizedBox(width: 12),
          Expanded(child: f('v1', 'Monograph injection V1', 'µL')),
          const SizedBox(width: 12),
          Expanded(child: StatTile(label: 'Scaled flow F2', value: fmt(col?.f2, 3), unit: 'mL/min')),
          const SizedBox(width: 12),
          Expanded(child: StatTile(label: 'Scaled injection V2', value: fmt(col?.v2), unit: 'µL')),
        ]),
        if (tab == ChromTab.iso) ...[
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: f('fprop', 'Proposed flow', 'mL/min')),
            const SizedBox(width: 12),
            Expanded(child: StatTile(label: 'Permitted flow (F2 ± 50 %)', value: flowRange == null ? '-' : fmtRange(flowRange, 3))),
            const SizedBox(width: 12),
            Expanded(child: Align(alignment: Alignment.centerLeft, child: ResultBadge(analysis.byKey('flow')))),
          ]),
        ] else
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('For a gradient method the flow is scaled to F2 and the gradient time points follow it (below); flow may then change by ± 50 %.'),
          ),
      ]),
    );
  }
}

class GradientCard extends StatelessWidget {
  const GradientCard({super.key, required this.form, required this.analysis, required this.onChanged});
  final AdjustForm form;
  final TabAnalysis analysis;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final g = analysis.gradient;
    Widget f(String k, String label, String unit) => NumField(
        label: label, unit: unit, text: form['grd.$k'],
        onChanged: (x) {
          form['grd.$k'] = x;
          onChanged();
        });
    return Section(
      title: 'Gradient time points',
      subtitle: 'tG2 = tG1 x (F1 / F2) x (L2 x dc2²) / (L1 x dc1²)  -  dwell correction tc = t - (D - D0) / F2',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: LabeledField(label: 'Monograph time points (min, comma separated)', value: form['grd.times'], onChanged: (x) {
            form['grd.times'] = x;
            onChanged();
          })),
          const SizedBox(width: 12),
          Expanded(child: f('d0', 'Dwell volume D0 (method)', 'mL')),
          const SizedBox(width: 12),
          Expanded(child: f('d', 'Dwell volume D (your system)', 'mL')),
        ]),
        if (g != null) ...[
          const SizedBox(height: 12),
          ResultTable(
            headers: ['Monograph (min)', 'Scaled (min)', if (g.dwell != null) 'Dwell-corrected (min)'],
            rows: [
              for (var i = 0; i < g.times.length; i++) [fmt(g.times[i]), fmt(g.scaled[i]), if (g.dwell != null) fmt(g.dwell!.correctedTimes[i])],
            ],
          ),
        ],
        if (g?.dwell != null) ...[
          const SizedBox(height: 12),
          InfoBanner('Time shift Δt ${fmt(g!.dwell!.deltaT)} min\n${g.dwell!.guidance}'),
        ],
      ]),
    );
  }
}
