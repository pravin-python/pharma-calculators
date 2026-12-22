/// Assay - Liquid Oral (HPLC): working standard, then any number of liquid samples taken by weight and converted
/// to volume with the density; duplicate injections give % of label claim, judged against NLT / NMT limits
/// (engine: liquidAssayHplc).
library;

import 'package:flutter/material.dart';

import '../../engines/assay_hplc.dart';
import '../../ui/ui.dart';
import 'common.dart';
import 'std_prep.dart';
import 'wire.dart';
import 'wire_widgets.dart';

const _stdKeep = {'mwBase', 'mwSalt', 'dpReported'};

Map<String, dynamic> _sample(String label, {String dp = '1'}) => {
      'label': label, 'labelClaim': '', 'perVolume': '', 'wtPerMl': '', 'sampleWt': '', 'sampleDil1': '', 'sampleMl2': '', 'sampleDil2': '', 'area1': '', 'area2': '', 'dpReported': dp,
    };

Map<String, dynamic> _form(List<Map<String, dynamic>> samples) => {
      'potency': '', 'mwBase': '1', 'mwSalt': '1', 'stdWt': '', 'stdDil1': '', 'stdMl2': '', 'stdDil2': '', 'stdMl3': '', 'stdDil3': '', 'stdMl4': '', 'stdDil4': '',
      'stdAreas': blanks(6), 'bktAreas': blanks(4), 'limitNlt': '', 'limitNmt': '', 'samples': samples,
    };

Map<String, dynamic> _example() => {
      ..._form([
        {'label': 'Sample 1 (Initial)', 'labelClaim': '100', 'perVolume': '5', 'wtPerMl': '1.15', 'sampleWt': '2.8750', 'sampleDil1': '100', 'sampleMl2': '5', 'sampleDil2': '50', 'area1': '1248000', 'area2': '1250000', 'dpReported': '1'},
        {'label': 'Sample 2', 'labelClaim': '100', 'perVolume': '5', 'wtPerMl': '1.15', 'sampleWt': '2.8800', 'sampleDil1': '100', 'sampleMl2': '5', 'sampleDil2': '50', 'area1': '1238000', 'area2': '1240500', 'dpReported': '1'},
      ]),
      'potency': '99.5', 'stdWt': '25.0', 'stdDil1': '50', 'stdMl2': '5', 'stdDil2': '50',
      'stdAreas': ['1245000', '1246200', '1244100', '1245800', '1244900', '1245400'],
      'bktAreas': ['1246800', '1243900', '', ''],
      'limitNlt': '90', 'limitNmt': '110',
    };

class AssayLiquidOralHplc extends StatefulWidget {
  const AssayLiquidOralHplc({super.key});

  @override
  State<AssayLiquidOralHplc> createState() => _State();
}

class _State extends State<AssayLiquidOralHplc> {
  late final Wire wire = Wire.blank(_example(), keep: _stdKeep, empty: _form([_sample('Sample 1 (Initial)')]))..addListener(() => setState(() {}));

  @override
  void dispose() {
    wire.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final res = liquidAssayHplc(wire.data);
    final ok = res['ok'] == true;
    final samples = ok ? (res['samples'] as List).cast<Map<String, dynamic>>() : const <Map<String, dynamic>>[];
    return CalcScaffold(
      title: 'Assay - Liquid Oral (HPLC)',
      description: 'Liquid oral assay by HPLC using sample weight & density (wt/mL), replicate areas & NLT/NMT limits',
      onExample: wire.loadExample,
      onClear: wire.clear,
      onExportPdf: () => _export(res, samples),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        StdPrepSection(wire, title: 'Working standard'),
        const SizedBox(height: 14),
        Section(title: 'Limits', children: [
          FieldWrap([WField(wire, 'limitNlt', 'Assay NLT', unit: '%'), WField(wire, 'limitNmt', 'Assay NMT', unit: '%')]),
        ]),
        for (var i = 0; i < wire.list('samples').length; i++) ...[const SizedBox(height: 14), _sampleCard(i, i < samples.length ? samples[i] : null)],
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => wire.put('samples', [...wire.list('samples'), _sample('Sample ${wire.list('samples').length + 1}')]),
          icon: const Icon(Icons.add, size: 16),
          label: const Text('Add sample'),
        ),
      ]),
      result: Section(title: 'Results', children: [
        if (!ok) InfoBanner(res['error'].toString(), kind: BannerKind.warning) else ...[
          StdSummary.fromMap(res),
          const SizedBox(height: 12),
          KeyValueList([
            for (final s in samples)
              KV('${sx(s['label'])} - average assay', s['avgAssay'] == null ? '-' : sx(s['reportedAssay']), unit: s['avgAssay'] == null ? null : '%', bold: true, verdict: verdictOf(s['status'] as String?)),
          ]),
          const SizedBox(height: 12),
          StatusBanner(res['overallStatus'] as String?),
        ],
      ]),
    );
  }

  Widget _sampleCard(int i, Map<String, dynamic>? r) {
    final p = 'samples.$i';
    final label = wire.text('$p.label');
    return Section(
      title: label.isEmpty ? 'Sample ${i + 1}' : label,
      subtitle: r != null && r['avgAssay'] != null ? 'Average assay ${r['reportedAssay']} % (${r['status'] ?? 'no limits'})' : null,
      trailing: wire.list('samples').length > 1
          ? TextButton.icon(
              onPressed: () => wire.put('samples', [for (var j = 0; j < wire.list('samples').length; j++) if (j != i) wire.list('samples')[j]]),
              icon: const Icon(Icons.delete_outline, size: 16),
              label: const Text('Remove sample'))
          : null,
      children: [
        FieldWrap([
          WField(wire, '$p.label', 'Name', text: true),
          WField(wire, '$p.labelClaim', 'Label claim', unit: 'mg'),
          WField(wire, '$p.perVolume', 'Per volume', unit: 'mL'),
          WField(wire, '$p.wtPerMl', 'Density', unit: 'g/mL'),
          WField(wire, '$p.sampleWt', 'Sample weight', unit: 'g'),
          WField(wire, '$p.sampleDil1', 'Made up to', unit: 'mL'),
          WField(wire, '$p.sampleMl2', 'Dilution - taken', unit: 'mL'),
          WField(wire, '$p.sampleDil2', 'Dilution - to', unit: 'mL'),
          WField(wire, '$p.dpReported', 'Decimals reported'),
          WField(wire, '$p.area1', 'Area 1'),
          WField(wire, '$p.area2', 'Area 2'),
        ]),
        if (r != null) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, children: [
            SizedBox(width: 150, child: StatTile(label: 'Volume taken (mL)', value: fx(r['volTakenMl'] as double?, 4))),
            SizedBox(width: 150, child: StatTile(label: 'Assay 1 (%)', value: fx(r['assay1'] as double?, 2))),
            SizedBox(width: 150, child: StatTile(label: 'Assay 2 (%)', value: fx(r['assay2'] as double?, 2))),
            SizedBox(width: 150, child: StatTile(label: 'Average (%)', value: sx(r['reportedAssay']), verdict: verdictOf(r['status'] as String?))),
          ]),
        ],
      ],
    );
  }

  Future<void> _export(Map<String, dynamic> res, List<Map<String, dynamic>> samples) async {
    if (!samples.any((s) => s['avgAssay'] != null)) {
      showToast(context, 'Enter standard and sample data first.');
      return;
    }
    await exportPdf(context, title: 'Liquid Oral Assay Report', sections: [
      PdfSection.keyValue('Working standard', [
        ('Potency (%)', sx(wire.text('potency'))),
        ('Salt / base factor', fx(res['mwFactor'] as double?, 4)),
        ('Standard concentration (mg/mL)', fx(res['stdConc'] as double?, 6)),
        ('Mean area', fx(res['stdMean'] as double?, 1)),
        ('SD', fx(res['stdSd'] as double?, 2)),
        ('% RSD', fx(res['stdRsd'] as double?, 2)),
      ]),
      for (var i = 0; i < samples.length; i++)
        PdfSection.keyValue(sx(samples[i]['label']), [
          ('Label claim / per volume (mL)', '${wire.text('samples.$i.labelClaim')} / ${wire.text('samples.$i.perVolume')}'),
          ('Sample weight (g) / density (g/mL)', '${wire.text('samples.$i.sampleWt')} / ${wire.text('samples.$i.wtPerMl')}'),
          ('Volume taken (mL)', fx(samples[i]['volTakenMl'] as double?, 4)),
          ('Nominal concentration (mg/mL)', fx(samples[i]['nominalConc'] as double?, 6)),
          ('Assay - injection 1 (%)', fx(samples[i]['assay1'] as double?, 2)),
          ('Assay - injection 2 (%)', fx(samples[i]['assay2'] as double?, 2)),
          ('Average assay (%)', sx(samples[i]['reportedAssay'])),
          ('Result', sx(samples[i]['status'])),
        ]),
      PdfSection.keyValue('Limits', [('Assay NLT / NMT (%)', '${sx(wire.text('limitNlt'))} / ${sx(wire.text('limitNmt'))}'), ('Overall', sx(res['overallStatus']))]),
    ]);
  }
}
