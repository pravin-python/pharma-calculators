/// The three USP <905> screens in one place: Content Uniformity (HPLC peak areas against a working standard),
/// Weight Variation (unit weights and the composite assay) and Direct AV (unit assays typed in). Each registered
/// screen is a thin wrapper that picks the tab it opens on. Engine: contentUniformity / acceptanceValue.
library;

import 'package:flutter/material.dart';

import '../../engines/uniformity.dart';
import '../../ui/ui.dart';
import 'common.dart';
import 'wire.dart';
import 'wire_widgets.dart';

enum UniformityTab { full, weight, direct }

const _tabTitles = ['Content uniformity', 'Weight variation', 'Direct AV'];
const _stages = {10: 'Stage L1 - 10 units', 30: 'Stage L2 - 30 units'};
const _blankSettings = {'mwBase', 'mwSalt'};

Map<String, dynamic> _example() => {
      'label': '2.5',
      'potency': '99.6',
      'mwBase': '1',
      'mwSalt': '1',
      'stdWt': '25.12',
      'stdDil1': '100',
      'stdMl2': '5',
      'stdDil2': '50',
      'stdMl3': '',
      'stdDil3': '',
      'stdMl4': '',
      'stdDil4': '',
      'stdAreas': ['1250741', '1250027', '1258505', '1250784', '1249920', '1250440'],
      'sampleDil1': '100',
      'sv2': '',
      'sd2': '',
      'sv3': '',
      'sd3': '',
      'readings': ['1240753', '1268270', '1234500', '1254512', '1277026', '1248258', '1224494', '1262016', '1270772', '1237001'],
      'weights': ['101.3', '100.9', '99.2', '99.9', '100.5', '100.7', '100.8', '100.7', '99.3', '99.9'],
      'comp': '100.0',
      'direct': ['99.1', '100.2', '98.7', '101.0', '99.8', '100.4', '97.9', '102.3', '99.5', '100.6'],
    };

/// Fills the wire from an import: standard injections -> standard peak areas (up to 10), sample injections -> unit
/// peak areas in file order (up to [units]). Returns the number of values filled.
int applyUniformityImport(Wire wire, ImportResult r, int units) {
  var count = 0;
  final stds = r.standards;
  if (stds.isNotEmpty) {
    final n = stds.length.clamp(0, 10);
    wire.put('stdAreas', [for (final s in stds.take(n)) areaText(s)]);
    count += n;
  }
  final smp = r.samples;
  if (smp.isNotEmpty) {
    final k = smp.length < units ? smp.length : units;
    final cur = [for (final c in wire.list('readings')) c.toString()];
    for (var i = 0; i < k; i++) {
      cur[i] = areaText(smp[i]);
    }
    wire.put('readings', cur);
    count += k;
  }
  return count;
}

/// A USP <905> screen. [allowImport] adds the Import button on the content-uniformity tab.
class UniformityScreen extends StatefulWidget {
  const UniformityScreen({super.key, required this.title, required this.description, required this.initial, this.allowImport = false});
  final String title;
  final String description;
  final UniformityTab initial;
  final bool allowImport;

  @override
  State<UniformityScreen> createState() => _State();
}

class _State extends State<UniformityScreen> {
  late final Wire wire = Wire.blank(_example(), keep: _blankSettings)..addListener(() => setState(() {}));
  late UniformityTab tab = widget.initial;
  int stage = 10;

  @override
  void dispose() {
    wire.dispose();
    super.dispose();
  }

  List<String> _list(String path) => [for (final c in wire.list(path)) c.toString()];

  void _onStage(int n) {
    setState(() => stage = n);
    for (final k in ['readings', 'weights', 'direct']) {
      wire.put(k, resized(_list(k), n));
    }
  }

  void _loadExample() {
    stage = 10;
    wire.loadExample();
  }

  void _clear() {
    stage = 10;
    wire.clear();
    _onStage(10);
  }

  WorkingStandard get _std {
    double? n(String k) => parseNum(wire.text(k));
    return WorkingStandard(
        potency: n('potency'), molWt1: n('mwBase'), molWt2: n('mwSalt'), stdWt1: n('stdWt'), stdDil1: n('stdDil1'), stdVol2: n('stdMl2'), stdDil2: n('stdDil2'), stdVol3: n('stdMl3'), stdDil3: n('stdDil3'), stdVol4: n('stdMl4'), stdDil4: n('stdDil4'));
  }

  UniformityResult? get _calc {
    if (tab == UniformityTab.direct) return null;
    final weight = tab == UniformityTab.weight;
    final rows = _list(weight ? 'weights' : 'readings');
    double? n(String k) => parseNum(wire.text(k));
    return contentUniformity(UniformityInput(
      mode: weight ? UniformityMode.weightVariation : UniformityMode.fullContentUniformity,
      labelClaim: n('label'),
      unitsToAnalyze: stage.toDouble(),
      compositeAssay: n('comp'),
      std: _std,
      stdReadings: [for (final r in _list('stdAreas')) parseNum(r)],
      sampleDil1: n('sampleDil1'),
      sampleVol2: n('sv2'),
      sampleDil2: n('sd2'),
      sampleVol3: n('sv3'),
      sampleDil3: n('sd3'),
      units: [
        for (var i = 0; i < rows.length; i++) UniformityUnit(weight: parseNum(_list('weights')[i]), readings: weight ? const [] : [parseNum(rows[i])]),
      ],
    ));
  }

  AcceptanceSummary? _summary(UniformityResult? calc) {
    if (tab != UniformityTab.direct) return calc?.summary;
    final typed = _list('direct').where((d) => d.trim().isNotEmpty).toList();
    final v = [for (final d in typed) parseNum(d)].whereType<double>().where((x) => x > 0).toList();
    return v.isNotEmpty && v.length == typed.length ? acceptanceValue(v) : null;
  }

  Future<void> _import() async {
    final r = await showImportDialog(context, calculatorName: widget.title);
    if (r == null || !mounted) return;
    final before = wire.snapshot();
    final n = applyUniformityImport(wire, r, stage);
    toastFilled(context, n, () => wire.restore(before));
  }

  @override
  Widget build(BuildContext context) {
    final calc = _calc;
    final summary = _summary(calc);
    return CalcScaffold(
      title: widget.title,
      description: widget.description,
      onExample: _loadExample,
      onClear: _clear,
      onImport: widget.allowImport && tab == UniformityTab.full ? _import : null,
      onExportPdf: () => _export(calc, summary),
      tabs: TabsBar(tabs: _tabTitles, index: tab.index, onChanged: (i) => setState(() => tab = UniformityTab.values[i])),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FieldWrap([
          DropdownField<int>(label: 'Stage', value: stage, items: _stages.keys.toList(), itemLabel: (k) => _stages[k]!, onChanged: (v) => _onStage(v ?? 10)),
          if (tab != UniformityTab.direct) WField(wire, 'label', 'Label claim', unit: 'mg/unit'),
        ], width: 220),
        const SizedBox(height: 14),
        ..._inputs(calc),
      ]),
      result: _resultCard(summary),
    );
  }

  List<Widget> _inputs(UniformityResult? calc) {
    String assayAt(int i) => calc != null && i < calc.units.length && calc.units[i].assay > 0 ? fx(calc.units[i].assay, 2) : '';
    switch (tab) {
      case UniformityTab.full:
        return [
          _standardCard(calc),
          const SizedBox(height: 14),
          Section(title: 'Sample preparation', subtitle: 'Dilution of each unit: made up to, then optional further dilutions (volume taken to made up to).', children: [
            FieldWrap([
              WField(wire, 'sampleDil1', 'Unit made up to', unit: 'mL'),
              WField(wire, 'sv2', 'Dilution 1 - taken', unit: 'mL'),
              WField(wire, 'sd2', 'Dilution 1 - to', unit: 'mL'),
              WField(wire, 'sv3', 'Dilution 2 - taken', unit: 'mL'),
              WField(wire, 'sd3', 'Dilution 2 - to', unit: 'mL'),
            ]),
          ]),
          const SizedBox(height: 14),
          _unitGrid('Unit peak areas', 'readings', 'Peak area', assayAt),
        ];
      case UniformityTab.weight:
        return [
          Section(title: 'Blend / composite assay', children: [FieldWrap([WField(wire, 'comp', 'Composite assay', unit: '% label claim')])]),
          const SizedBox(height: 14),
          _unitGrid('Unit weights', 'weights', 'Weight (mg)', assayAt),
        ];
      case UniformityTab.direct:
        return [_unitGrid('Unit assays', 'direct', 'Assay (% label claim)', null)];
    }
  }

  Widget _unitGrid(String title, String path, String column, String Function(int)? assayAt) {
    final values = _list(path);
    return Section(
      title: title,
      child: DataGrid(
        indexTitle: 'Unit',
        canEditRows: false,
        columns: [GridColumn(column, flex: 2), if (assayAt != null) const GridColumn('Assay (%)', readOnly: true)],
        rows: [for (var i = 0; i < values.length; i++) [values[i], if (assayAt != null) assayAt(i)]],
        onChanged: (rows) => wire.put(path, [for (final r in rows) r[0]]),
      ),
    );
  }

  Widget _standardCard(UniformityResult? calc) {
    final conc = calc?.std?.concentration ?? 0;
    final n = wire.list('stdAreas').length;
    return Section(title: 'Working standard', subtitle: conc > 0 ? 'Standard concentration ${fx(conc, 6)} mg/mL' : null, children: [
      FieldWrap([
        WField(wire, 'potency', 'Potency', unit: '%'),
        WField(wire, 'mwBase', 'Mol. wt (base)'),
        WField(wire, 'mwSalt', 'Mol. wt (salt)'),
        WField(wire, 'stdWt', 'Stock weight', unit: 'mg'),
        WField(wire, 'stdDil1', 'Stock diluted to', unit: 'mL'),
        WField(wire, 'stdMl2', 'Dilution 1 - taken', unit: 'mL'),
        WField(wire, 'stdDil2', 'Dilution 1 - to', unit: 'mL'),
        WField(wire, 'stdMl3', 'Dilution 2 - taken', unit: 'mL'),
        WField(wire, 'stdDil3', 'Dilution 2 - to', unit: 'mL'),
        WField(wire, 'stdMl4', 'Dilution 3 - taken', unit: 'mL'),
        WField(wire, 'stdDil4', 'Dilution 3 - to', unit: 'mL'),
      ]),
      const SizedBox(height: 14),
      SizedBox(
        width: 180,
        child: DropdownField<int>(
          label: 'Standard injections',
          value: n,
          items: List.generate(10, (i) => i + 1),
          onChanged: (v) => wire.put('stdAreas', resized(_list('stdAreas'), v ?? n)),
        ),
      ),
      const SizedBox(height: 10),
      WCells(wire, 'stdAreas', 'Peak area'),
      if (calc?.std != null && calc!.std!.avgReading > 0) ...[
        const SizedBox(height: 10),
        Text('Mean area ${fx(calc.std!.avgReading, 1)} | SD ${fx(calc.std!.sd, 2)} | % RSD ${fx(calc.std!.rsd, 2)}'),
      ],
    ]);
  }

  Widget _resultCard(AcceptanceSummary? s) {
    if (s == null) {
      final needed = tab == UniformityTab.direct ? 'the' : '$stage';
      return Section(title: 'Acceptance value', children: [Text('Enter all $needed unit results to see the acceptance value.')]);
    }
    final limit = s.stage == 'L1' ? l1AvLimit : l2AvLimit;
    final verdict = s.passed ? Verdict.pass : Verdict.fail;
    return Section(title: 'Acceptance value', children: [
      KeyValueList([
        KV('Mean', fx(s.mean, 2)),
        KV('Standard deviation', fx(s.sd, 3)),
        KV('% RSD', fx(s.rsd, 2)),
        KV('Reference value M', fx(s.m, 2)),
        KV('Constant k', fx(s.k, 2)),
        KV('Acceptance value (max $limit)', fx(s.av, 3), verdict: verdict, bold: true),
      ]),
      const SizedBox(height: 12),
      InfoBanner(
        s.passed
            ? 'Complies - stage ${s.stage}: AV ${fx(s.av, 2)} <= $limit'
            : 'Does not comply - stage ${s.stage}: AV ${fx(s.av, 2)} (limit $limit)${s.stage == 'L2' ? ' or a unit outside 0.75 M - 1.25 M' : ''}',
        kind: s.passed ? BannerKind.success : BannerKind.error,
      ),
      const SizedBox(height: 8),
      Text('Stage L2 applies from $l2Units units.', style: const TextStyle(fontSize: 12)),
    ]);
  }

  Future<void> _export(UniformityResult? calc, AcceptanceSummary? s) async {
    if (s == null) {
      showToast(context, 'Enter all unit results first.');
      return;
    }
    final weight = tab == UniformityTab.weight;
    final sections = <PdfSection>[
      if (tab == UniformityTab.direct)
        PdfSection.table('Unit assays (% label claim)', ['Unit', 'Assay'], [
          for (final e in _list('direct').asMap().entries) if (parseNum(e.value) != null) ['Unit ${e.key + 1}', e.value],
        ])
      else if (calc != null) ...[
        PdfSection.keyValue('Inputs', [('Label claim (mg/unit)', sx(wire.text('label'))), if (weight) ('Composite assay (%)', sx(wire.text('comp'))) else ('Standard concentration (mg/mL)', fx(calc.std?.concentration, 6))]),
        PdfSection.table('Unit results', ['Unit', weight ? 'Weight (mg)' : 'Peak area', 'mg / unit', 'Assay (%)'], [
          for (var i = 0; i < calc.units.length; i++) ['Unit ${i + 1}', sx(_list(weight ? 'weights' : 'readings')[i]), fx(calc.units[i].mgPerUnit, 3), fx(calc.units[i].assay, 2)],
        ]),
      ],
      PdfSection.keyValue('Acceptance value (USP <905>)', [
        ('Stage', s.stage),
        ('Mean', fx(s.mean, 2)),
        ('Standard deviation', fx(s.sd, 3)),
        ('% RSD', fx(s.rsd, 2)),
        ('M', fx(s.m, 2)),
        ('k', fx(s.k, 2)),
        ('Acceptance value', fx(s.av, 3)),
        ('Result', s.passed ? 'Complies' : 'Does not comply'),
      ]),
    ];
    await exportPdf(context, title: 'Content Uniformity Report', sections: sections);
  }
}
