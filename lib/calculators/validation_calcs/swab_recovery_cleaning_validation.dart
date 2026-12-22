/// Swab Recovery - Cleaning Validation: spiked test plates are swabbed and extracted; each extract is read against a
/// working standard to give the amount recovered and the recovery % against the amount spiked (from up to three
/// spiking stocks). Engine: computeSwabRecovery.
library;

import 'package:flutter/material.dart';

import '../../engines/swab_recovery.dart';
import '../../ui/ui.dart';
import 'shared_g2/examples.dart';
import 'shared_g2/format.dart';
import 'shared_g2/result_widgets.dart';
import 'shared_g2/std_prep.dart';
import 'shared_g2/wire.dart';
import 'shared_g2/wire_widgets.dart';

class SwabRecoveryCleaningValidation extends StatefulWidget {
  const SwabRecoveryCleaningValidation({super.key});

  @override
  State<SwabRecoveryCleaningValidation> createState() => _State();
}

class _State extends State<SwabRecoveryCleaningValidation> {
  final Wire wire = Wire(swabExample(), blank: swabBlank());

  @override
  void initState() {
    super.initState();
    wire.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    wire.removeListener(_refresh);
    wire.dispose();
    super.dispose();
  }

  void _example() {
    wire.loadExample();
    showToast(context, 'Example data loaded and calculated.');
  }

  Future<void> _export(Map<String, dynamic> r) async {
    if (r['ok'] != true) {
      showToast(context, 'Nothing to export yet - ${r['error'] ?? 'enter the standard and the plates'}');
      return;
    }
    await exportPdf(context, title: 'Swab Recovery Report', sections: [
      ...StdSummary(r, concUnit: 'ug/mL', concDigits: 5).pdf(),
      PdfSection.table('Spiking stocks', ['Stock', 'Conc 1', 'Conc 2', 'Final (ug/mL)'], _stockRows(r)),
      PdfSection.table('Swab recovery', ['Plate', 'Added (ug)', 'Recovered (ug)', 'Recovery %', 'Status'], [
        for (final p in r.rows('samples')) [sx(p['label']), fx(p.dbl('amountAdded'), 3), fx(p.dbl('amountRecovered'), 3), fx(p.dbl('recoveryPct'), 1), sx(p['status'])],
      ]),
      PdfSection.keyValue('Summary', [
        ('Mean recovery %', sx(r['reportedMean'])),
        ('SD', fx(r.dbl('sdRecovery'), 3)),
        ('%RSD', sx(r['reportedRsd'])),
        ('%RSD status', sx(r['rsdStatus'])),
        ('Overall', sx(r['overallStatus'])),
      ]),
    ]);
  }

  List<List<String>> _stockRows(Map<String, dynamic> r) =>
      [for (final s in r.rows('stocks')) ['#${s.dbl('stockNo')?.toInt()}', fx(s.dbl('conc1'), 3), fx(s.dbl('conc2'), 3), fx(s.dbl('finalConc'), 3)]];

  @override
  Widget build(BuildContext context) {
    final r = computeSwabRecovery(wire.data);
    return CalcScaffold(
      title: 'Swab Recovery - Cleaning Validation',
      description: 'Cleaning validation swab recovery across spiked test plates',
      onExample: _example,
      onClear: wire.clear,
      onExportPdf: () => _export(r),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        StdPrepSection(wire, title: 'Swab standard', subtitle: 'Standard used to read the plate extracts.'),
        gap,
        Section(title: 'Spiking standard and stocks', subtitle: 'Each stock: weight made up to dilution 1, then up to two dilutions. Plates refer to a stock by its number.', children: [
          FieldWrap([
            WField(wire, 'spikePotency', 'Potency', unit: '%'),
            WField(wire, 'spikeMwBase', 'MW-I (base)'),
            WField(wire, 'spikeMwSalt', 'MW-II (salt)'),
          ]),
          const SizedBox(height: 14),
          WTable(wire, 'stocks', const [
            WColumn('wt', 'Wt (mg)'),
            WColumn('dil1', 'To (mL)'),
            WColumn('ml2', 'Taken 2'),
            WColumn('dil2', 'To 2'),
            WColumn('ml3', 'Taken 3'),
            WColumn('dil3', 'To 3'),
          ]),
        ]),
        gap,
        Section(title: 'Swab plates', subtitle: 'Spiked volume of the stock, extraction volume and the peak areas of the extract.', children: [
          WTable(wire, 'samples', const [
            WColumn('label', 'Plate', width: 100, numeric: false),
            WColumn('stockNo', 'Stock', width: 70),
            WColumn('mlSpiked', 'Spiked (mL)'),
            WColumn('extractionVolMl', 'Extract (mL)'),
            WColumn('areas.0', 'Area 1'),
            WColumn('areas.1', 'Area 2'),
          ], growable: true, addLabel: 'Add plate', keepKeys: {'stockNo'}),
        ]),
        gap,
        Section(title: 'Limits', children: [
          FieldWrap([
            WField(wire, 'recNlt', 'Recovery NLT', unit: '%'),
            WField(wire, 'recNmt', 'Recovery NMT', unit: '%'),
            WField(wire, 'rsdNmt', '%RSD NMT', unit: '%'),
            WField(wire, 'dpMean', 'Decimals - mean'),
            WField(wire, 'dpRsd', 'Decimals - %RSD'),
          ], width: 150),
        ]),
      ]),
      result: _results(r),
    );
  }

  Widget _results(Map<String, dynamic> r) {
    if (r['ok'] != true) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InfoBanner(sx(r['error']), kind: BannerKind.error),
        if (r['stdStageConcs'] != null) ...[gap, Section(title: 'Standard', child: StdSummary(r, concUnit: 'ug/mL', concDigits: 5))],
      ]);
    }
    final rsdStatus = r.str('rsdStatus');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Section(title: 'Standard', child: StdSummary(r, concUnit: 'ug/mL', concDigits: 5)),
      gap,
      Section(title: 'Spiking stocks', child: ResultTable(headers: const ['Stock', 'Conc 1', 'Conc 2', 'Final (ug/mL)'], rows: _stockRows(r))),
      gap,
      Section(title: 'Recovery per plate', children: [
        ResultTable(headers: const ['Plate', 'Added (ug)', 'Mean area', 'Recovered (ug)', 'Recovery %', 'Status'], rows: [
          for (final p in r.rows('samples'))
            [sx(p['label']), fx(p.dbl('amountAdded'), 3), fx(p.dbl('meanArea'), 1), fx(p.dbl('amountRecovered'), 3), fx(p.dbl('recoveryPct'), 2), sx(p['status'])],
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          SizedBox(width: 160, child: StatTile(label: 'Mean recovery', value: sx(r['reportedMean']), unit: '%')),
          SizedBox(width: 160, child: StatTile(label: 'SD', value: fx(r.dbl('sdRecovery'), 3))),
          SizedBox(width: 160, child: StatTile(label: '%RSD', value: sx(r['reportedRsd']), verdict: verdictOf(rsdStatus))),
        ]),
        const SizedBox(height: 12),
        StatusBanner(r.str('overallStatus')),
      ]),
    ]);
  }
}
