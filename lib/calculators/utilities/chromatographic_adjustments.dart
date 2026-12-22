/// Chromatographic Adjustments as per USP <621> and Ph. Eur. 2.2.46: four tabs (isocratic HPLC, gradient HPLC,
/// GC, TLC). For each parameter the permitted window around the monograph value is computed and the proposed
/// value is checked against it; an overall compliance verdict summarises the tab. Live results from
/// `engines/chrom_adjustments.dart`; state lives in [AdjustForm], derived values in [TabAnalysis].
library;

import 'package:flutter/material.dart';

import '../../engines/chrom_adjustments.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import 'chrom_adjustments_cards.dart';
import 'chrom_adjustments_hplc.dart';
import 'chrom_adjustments_model.dart';

const _intro =
    'Evaluated under the harmonized criteria of USP <621> and Ph. Eur. 2.2.46. Changes within the specified bounds do not '
    'require full analytical method revalidation, provided system suitability criteria are satisfied. Simultaneous multiple '
    'adjustments require a cumulative risk assessment. The detector wavelength may never be adjusted.';

class ChromatographicAdjustmentsScreen extends StatefulWidget {
  const ChromatographicAdjustmentsScreen({super.key});
  @override
  State<ChromatographicAdjustmentsScreen> createState() => _ChromatographicAdjustmentsScreenState();
}

class _ChromatographicAdjustmentsScreenState extends State<ChromatographicAdjustmentsScreen> {
  ChromTab tab = ChromTab.iso;
  final form = AdjustForm();

  void _changed() => setState(() {});

  void _export(TabAnalysis a) {
    if (a.entered == 0) {
      showToast(context, 'Enter a proposed condition to export.');
      return;
    }
    exportPdf(context, title: 'Chromatographic Adjustments as per USP and EP', sections: _pdfSections(a));
  }

  List<PdfSection> _pdfSections(TabAnalysis a) {
    final c = a.comp;
    final comp = tab == ChromTab.iso ? form.isoComp : form.tlcComp;
    final col = a.col;
    final g = a.gradient;
    return [
      PdfSection.keyValue('Compliance verdict', [
        (a.overall.title, a.overall.message),
        ('Parameters checked', '${a.entered} (${a.entered - a.failed} within, ${a.failed} outside)'),
      ]),
      if (c != null && c.pct.any((x) => x > 0))
        PdfSection.table('Mobile phase composition (monograph)', ['Component', comp.ml ? 'Monograph (mL)' : 'Monograph (%)', 'Share (%)', 'Allowed range'], [
          for (var i = 0; i < c.pct.length; i++)
            ['${letter(i)}${i == c.minorIdx ? ' (minor)' : ''}', comp.amounts[i].isEmpty ? '-' : comp.amounts[i], fmt(c.pct[i]), i < c.ranges.length ? fmtRange(c.ranges[i]) : '-'],
        ]),
      PdfSection.table(tab.title, ['Parameter', 'Proposed', 'Allowed range', 'Result'], [
        for (final x in a.assessments)
          [
            x.label,
            x.key == 'dim' ? '${x.proposed.toStringAsFixed(1)} % (L/dp dev.)' : x.proposed.toStringAsFixed(x.decimals),
            x.key == 'dim' ? '-25 % to +50 %' : fmtRange(x.range, x.decimals),
            x.within ? 'Within' : 'Outside',
          ],
      ]),
      if (col?.dim != null)
        PdfSection.keyValue('Column dimension check', [
          ('L/dp (monograph)', fmt(col!.dim!.ldp1)),
          ('L/dp (proposed)', fmt(col.dim!.ldp2)),
          ('L/dp deviation (%)', fmt(col.dim!.ldpDeviationPct)),
          if (col.dim!.secondaryDeviationPct != null) (tab == ChromTab.grd ? '(tR/wh)² deviation (%)' : 'Plate count N deviation (%)', fmt(col.dim!.secondaryDeviationPct)),
          (col.dim!.verdictTitle, col.dim!.verdictDetails),
        ]),
      if (col != null && (col.f2 != null || col.v2 != null))
        PdfSection.keyValue('Flow rate and injection volume', [
          ('Scaled flow F2 (mL/min)', fmt(col.f2, 3)),
          if (tab == ChromTab.iso && col.f2 != null) ('Permitted flow (mL/min)', fmtRange(isoFlowRange(col.f2!), 3)),
          ('Scaled injection V2 (µL)', fmt(col.v2)),
        ]),
      if (g != null)
        PdfSection.table('Gradient time points (min)', ['Monograph', 'Scaled', 'Dwell-corrected'], [
          for (var i = 0; i < g.times.length; i++) [fmt(g.times[i]), fmt(g.scaled[i]), g.dwell == null ? '-' : fmt(g.dwell!.correctedTimes[i])],
        ]),
      if (g?.dwell != null) PdfSection.text('Dwell volume', 'Time shift = ${fmt(g!.dwell!.deltaT)} min. ${g.dwell!.guidance}'),
      PdfSection.text('Basis', 'USP <621> / Ph. Eur. 2.2.46 - changes within the limits need only a system suitability check; multiple simultaneous changes require a cumulative risk assessment.'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final a = analyse(form, tab);
    return CalcScaffold(
      title: 'Chromatographic Adjustments as per USP & EP',
      description: 'Allowed changes to column, flow, gradient and injection',
      onExample: () => setState(form.loadExample),
      onClear: () => setState(form.reset),
      onExportPdf: () => _export(a),
      tabs: TabsBar(tabs: [for (final t in ChromTab.values) t.label], index: tab.index, onChanged: (i) => setState(() => tab = ChromTab.values[i])),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(_intro),
        const SizedBox(height: 12),
        StatusBanner(a),
        for (final w in _cards(a)) ...[const SizedBox(height: 16), w],
      ]),
    );
  }

  List<Widget> _cards(TabAnalysis a) {
    Widget params() => ParamTable(tab: tab, form: form, analysis: a, onChanged: _changed);
    Widget composition(CompState s, {required bool tlc}) =>
        CompositionCard(state: s, analysis: a.comp!, minor: a.byKey('minor'), tlc: tlc, onChanged: _changed);
    return switch (tab) {
      ChromTab.iso => [
          composition(form.isoComp, tlc: false),
          params(),
          ColumnCard(tab: tab, form: form, analysis: a, onChanged: _changed),
          FlowCard(tab: tab, form: form, analysis: a, onChanged: _changed),
        ],
      ChromTab.grd => [
          params(),
          ColumnCard(tab: tab, form: form, analysis: a, onChanged: _changed),
          FlowCard(tab: tab, form: form, analysis: a, onChanged: _changed),
          GradientCard(form: form, analysis: a, onChanged: _changed),
        ],
      ChromTab.gc => [
          Section(title: 'Stationary phase and column type', child: SizedBox(width: 320, child: DropdownField<bool>(
            label: 'Column', value: form.gcPacked, items: const [false, true],
            itemLabel: (p) => p ? 'Packed (particle size)' : 'Capillary (film thickness)',
            onChanged: (p) => setState(() => form.gcPacked = p ?? false)))),
          params(),
        ],
      ChromTab.tlc => [
          Section(title: 'Plate type', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 320, child: DropdownField<bool>(
              label: 'Plate', value: form.fine, items: const [true, false],
              itemLabel: (f) => f ? 'Fine particle (HPTLC, 2-10 µm)' : 'Conventional',
              onChanged: (f) => setState(() => form.fine = f ?? true))),
            if (!form.fine) const Padding(padding: EdgeInsets.only(top: 8), child: Text('No % allowance for the application volume on conventional plates.')),
          ])),
          composition(form.tlcComp, tlc: true),
          params(),
        ],
    };
  }
}
