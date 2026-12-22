/// Assay by HPLC / UV: working standard with replicate and bracketing injections, an optional response-factor
/// check, and batches of sample preparations (duplicate injections) giving % assay per preparation and the batch
/// average against the 95.0 - 105.0 % window (engine: assayHplc). Import fills standard and sample peak areas.
library;

import 'package:flutter/material.dart';

import '../../engines/assay_hplc.dart';
import '../../ui/ui.dart';
import 'assay_hplc_data.dart';
import 'common.dart';
import 'wire.dart';
import 'wire_widgets.dart';

class AssayByHplcUv extends StatefulWidget {
  const AssayByHplcUv({super.key});

  @override
  State<AssayByHplcUv> createState() => _State();
}

class _State extends State<AssayByHplcUv> {
  late final Wire wire = Wire.blank(exampleHplc(), keep: hplcKeep, empty: blankHplc())..addListener(() => setState(() {}));

  @override
  void dispose() {
    wire.dispose();
    super.dispose();
  }

  List<String> _strings(String path) => [for (final c in wire.list(path)) c.toString()];

  /// Injections per preparation (the first preparation decides).
  int get _inj {
    final preps = wire.list('batches.0.preps');
    return preps.isEmpty ? 2 : wire.list('batches.0.preps.0.readings').length;
  }

  void _setInj(int n) {
    final batches = wire.list('batches');
    for (var b = 0; b < batches.length; b++) {
      for (var p = 0; p < wire.list('batches.$b.preps').length; p++) {
        wire.put('batches.$b.preps.$p.readings', resized(_strings('batches.$b.preps.$p.readings'), n));
      }
    }
  }

  Future<void> _import() async {
    final r = await showImportDialog(context, calculatorName: 'Assay by HPLC / UV');
    if (r == null || !mounted) return;
    final before = wire.snapshot();
    final n = applyAssayImport(wire, r);
    toastFilled(context, n, () => wire.restore(before));
  }

  Map<String, dynamic> get _request => wire.data;

  @override
  Widget build(BuildContext context) {
    final res = assayHplc(_request);
    final batches = (res['batches'] as List).cast<Map<String, dynamic>>();
    return CalcScaffold(
      title: 'Assay by HPLC / UV',
      description: 'Standard and sample calculation with replicate statistics',
      onExample: wire.loadExample,
      onClear: wire.clear,
      onImport: _import,
      onExportPdf: () => _export(res, batches),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _standardCard(res),
        const SizedBox(height: 14),
        _readingsCard('Standard readings', 'stdReadings', 'Std', 'Replicate standard peak areas.'),
        const SizedBox(height: 14),
        _readingsCard('Bracketing standards', 'bracketing', 'Bkt', '% RSD of the standard readings together with each bracketing standard.',
            note: (res['bracketingReadings'] as List).isEmpty ? null : '% RSD: ${(res['bracketingRsds'] as List).map((x) => fx(x as num, 2)).join(' / ')}'),
        const SizedBox(height: 14),
        _readingsCard('RF standard (check)', 'rfReadings', 'RF', 'Response-factor check standard readings (optional).',
            note: (res['rfAvg'] as double) > 0 ? 'RF average area ${fx(res['rfAvg'] as double, 1)} - correlation ${fx(res['rfCorrelation'] as double, 2)} %' : null),
        const SizedBox(height: 14),
        _sampleConfig(),
        for (var bi = 0; bi < wire.list('batches').length; bi++) ...[const SizedBox(height: 14), _batchCard(bi, batches[bi])],
        const SizedBox(height: 8),
        TextButton.icon(onPressed: () => wire.put('batches', [...wire.list('batches'), newHplcBatch(_inj)]), icon: const Icon(Icons.add, size: 16), label: const Text('Add another batch')),
      ]),
      result: _resultCard(res, batches),
    );
  }

  Widget _standardCard(Map<String, dynamic> res) {
    final conc = res['concentration'] as double;
    return Section(title: 'Standard details', subtitle: conc > 0 ? 'Standard working concentration ${fx(conc, 6)} mg/mL' : 'Weight, potency and dilutions.', children: [
      FieldWrap([
        WField(wire, 'std.potency', 'Potency', unit: '%'),
        WField(wire, 'std.molWt1', 'Mol. wt (base)'),
        WField(wire, 'std.molWt2', 'Mol. wt (salt)'),
        WField(wire, 'std.rfStandardWt', 'RF std wt', unit: 'mg'),
        WField(wire, 'std.stdWt1', 'Stock weight', unit: 'mg'),
        WField(wire, 'std.stdDil1', 'Stock diluted to', unit: 'mL'),
        WField(wire, 'std.stdVol2', 'Dilution 1 - taken', unit: 'mL'),
        WField(wire, 'std.stdDil2', 'Dilution 1 - to', unit: 'mL'),
        WField(wire, 'std.stdVol3', 'Dilution 2 - taken', unit: 'mL'),
        WField(wire, 'std.stdDil3', 'Dilution 2 - to', unit: 'mL'),
        WField(wire, 'std.stdVol4', 'Dilution 3 - taken', unit: 'mL'),
        WField(wire, 'std.stdDil4', 'Dilution 3 - to', unit: 'mL'),
      ]),
    ]);
  }

  Widget _readingsCard(String title, String path, String label, String hint, {String? note}) {
    final n = wire.list(path).length;
    return Section(title: title, subtitle: hint, children: [
      SizedBox(width: 160, child: DropdownField<int>(label: 'Injections', value: n, items: List.generate(10, (i) => i + 1), onChanged: (v) => wire.put(path, resized(_strings(path), v ?? n)))),
      const SizedBox(height: 10),
      WCells(wire, path, label),
      if (title == 'Standard readings') ...[
        const SizedBox(height: 10),
        Builder(builder: (_) {
          final r = assayHplc(_request);
          return Text('Average area ${fx(r['avgReading'] as double, 1)} | SD ${fx(r['stdDev'] as double, 2)} | % RSD ${fx(r['rsd'] as double, 2)}');
        }),
      ],
      if (note != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(note, style: const TextStyle(fontSize: 12))),
    ]);
  }

  Widget _sampleConfig() => Section(title: 'Sample configuration', subtitle: 'Dilution of each preparation: made up to, then optional dilutions (taken to made up to).', children: [
        FieldWrap([
          WField(wire, 'sampleDil1', 'Sample made up to', unit: 'mL'),
          WField(wire, 'sampleVol2', 'Dilution 1 - taken', unit: 'mL'),
          WField(wire, 'sampleDil2', 'Dilution 1 - to', unit: 'mL'),
          WField(wire, 'sampleVol3', 'Dilution 2 - taken', unit: 'mL'),
          WField(wire, 'sampleDil3', 'Dilution 2 - to', unit: 'mL'),
          DropdownField<int>(label: 'Inj / sample', value: _inj.clamp(1, 4), items: const [1, 2, 3, 4], onChanged: (v) => _setInj(v ?? 2)),
        ]),
      ]);

  Widget _batchCard(int bi, Map<String, dynamic> rb) {
    final inj = _inj;
    final preps = wire.list('batches.$bi.preps');
    final prepRes = (rb['preps'] as List).cast<Map<String, dynamic>>();
    final average = rb['average'] as double;
    return Section(
      title: 'Batch ${bi + 1}',
      subtitle: 'Passes with an average assay from ${fx(hplcPassLow, 1)} to ${fx(hplcPassHigh, 1)} %.',
      trailing: wire.list('batches').length > 1
          ? TextButton.icon(
              onPressed: () => wire.put('batches', [for (var i = 0; i < wire.list('batches').length; i++) if (i != bi) wire.list('batches')[i]]),
              icon: const Icon(Icons.delete_outline, size: 16),
              label: const Text('Remove batch'))
          : null,
      children: [
        FieldWrap([WField(wire, 'batches.$bi.avgWt', 'Average weight', unit: 'mg'), WField(wire, 'batches.$bi.labelClaim', 'Label claim', unit: 'mg')]),
        const SizedBox(height: 12),
        DataGrid(
          indexTitle: 'Prep',
          columns: [
            const GridColumn('Weight', unit: 'mg'),
            for (var i = 0; i < inj; i++) GridColumn('Area ${i + 1}'),
            const GridColumn('Average', readOnly: true),
            const GridColumn('Assay %', readOnly: true),
          ],
          rows: [
            for (var p = 0; p < preps.length; p++)
              [
                wire.text('batches.$bi.preps.$p.weight'),
                for (var i = 0; i < inj; i++) wire.text('batches.$bi.preps.$p.readings.$i'),
                p < prepRes.length ? fx(prepRes[p]['avg'] as double, 1) : '',
                p < prepRes.length && (prepRes[p]['assay'] as double) > 0 ? fx(prepRes[p]['assay'] as double, 2) : '-',
              ],
          ],
          onChanged: (rows) => wire.put('batches.$bi.preps', [
            for (final r in rows) {'weight': r[0], 'readings': [for (var i = 0; i < inj; i++) i + 1 < r.length ? r[i + 1] : '']},
          ]),
        ),
        if (average > 0) ...[
          const SizedBox(height: 12),
          InfoBanner('${rb['pass'] == true ? 'Complies' : 'Does not comply'}: average assay ${fx(average, 2)} % - ${rb['pass'] == true ? 'PASS' : 'FAIL'}', kind: rb['pass'] == true ? BannerKind.success : BannerKind.error),
        ],
      ],
    );
  }

  Widget _resultCard(Map<String, dynamic> res, List<Map<String, dynamic>> batches) {
    return Section(title: 'Results', children: [
      KeyValueList([
        KV('Standard concentration', fx(res['concentration'] as double, 6), unit: 'mg/mL'),
        KV('Standard mean area', fx(res['avgReading'] as double, 1)),
        KV('Standard % RSD', fx(res['rsd'] as double, 2)),
        for (var i = 0; i < batches.length; i++)
          KV('Batch ${i + 1} average assay', (batches[i]['average'] as double) > 0 ? fx(batches[i]['average'] as double, 2) : '-', unit: '%', bold: true, verdict: (batches[i]['average'] as double) > 0 ? ((batches[i]['pass'] as bool) ? Verdict.pass : Verdict.fail) : null),
      ]),
    ]);
  }

  Future<void> _export(Map<String, dynamic> res, List<Map<String, dynamic>> batches) async {
    if (!batches.any((b) => (b['average'] as double) > 0)) {
      showToast(context, 'Enter standard and sample data first.');
      return;
    }
    await exportPdf(context, title: 'Assay Calculation Report', sections: [
      PdfSection.keyValue('Working standard', [
        ('Potency (%)', sx(wire.text('std.potency'))),
        ('Standard concentration (mg/mL)', fx(res['concentration'] as double, 6)),
        ('Mean area', fx(res['avgReading'] as double, 1)),
        ('SD', fx(res['stdDev'] as double, 2)),
        ('% RSD', fx(res['rsd'] as double, 2)),
        for (var i = 0; i < (res['bracketingReadings'] as List).length; i++) ('Bracketing ${i + 1} (% RSD with standards)', '${(res['bracketingReadings'] as List)[i]}  (${fx((res['bracketingRsds'] as List)[i] as num, 2)})'),
      ]),
      PdfSection.table('Standard injections', ['#', 'Peak area'], [for (final e in (res['readings'] as List).asMap().entries) ['${e.key + 1}', '${e.value}']]),
      if ((res['rfAvg'] as double) > 0) PdfSection.keyValue('Response factor check', [('RF average area', fx(res['rfAvg'] as double, 1)), ('Correlation (%)', fx(res['rfCorrelation'] as double, 2))]),
      for (var bi = 0; bi < batches.length; bi++)
        PdfSection.table('Batch ${bi + 1} (average weight ${sx(wire.text('batches.$bi.avgWt'))} mg, label claim ${sx(wire.text('batches.$bi.labelClaim'))} mg)', ['Prep', 'Weight (mg)', 'Responses', 'Assay %'], [
          for (var p = 0; p < wire.list('batches.$bi.preps').length; p++)
            [
              '${p + 1}',
              sx(wire.text('batches.$bi.preps.$p.weight')),
              _strings('batches.$bi.preps.$p.readings').where((x) => x.trim().isNotEmpty).join(', '),
              (batches[bi]['preps'] as List)[p]['assay'] > 0 ? fx((batches[bi]['preps'] as List)[p]['assay'] as double, 2) : '-',
            ],
          ['Average assay', '', '', '${fx(batches[bi]['average'] as double, 2)} %'],
          ['Result', '', '', batches[bi]['pass'] == true ? 'PASS' : 'FAIL'],
        ]),
    ]);
  }
}
