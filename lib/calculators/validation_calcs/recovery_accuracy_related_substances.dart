/// Recovery (Accuracy) - Related Substances: an impurity stock is spiked into the sample at the LOQ and target
/// levels; the found impurity (minus the unspiked baseline) over the added amount gives the recovery per level
/// and overall (LOQ level excluded). Import fills the standard injections only.
library;

import 'package:flutter/material.dart';

import '../../engines/rs_validation.dart';
import '../../ui/ui.dart';
import 'shared_g3/rs_cards.dart';
import 'shared_g3/rs_examples.dart';
import 'shared_g3/rs_fields.dart';
import 'shared_g3/rs_page.dart';
import 'shared_g3/rs_results.dart';
import 'shared_g3/rs_wire.dart';

const _keep = [
  'productType', 'factorType', 'label', 'isLoq', 'mwBase', 'mwSalt', 'impMwBase', 'impMwSalt', 'rf', 'stockNo', 'recNlt', 'recNmt', //
  'rsdNmt', 'loqNlt', 'loqNmt', 'loqRsdNmt', 'dpLevel', 'dpOverallMean', 'dpOverallRsd',
];

class RecoveryAccuracyRelatedSubstances extends StatelessWidget {
  const RecoveryAccuracyRelatedSubstances({super.key});

  @override
  Widget build(BuildContext context) => RsPage(
        title: 'Recovery (Accuracy) — Related Substances',
        description: 'Impurity stock spiking recovery across LOQ and target levels vs unspiked baseline',
        example: recoveryExample,
        keep: _keep,
        compute: computeRecovery,
        importsStandards: true,
        inputs: _inputs,
        results: _results,
        pdf: _pdf,
      );

  static List<Widget> _inputs(RsWire w) => [
        const ProductCard(),
        const StdPrepCard(),
        const Section(
          title: 'Sample dilution',
          subtitle: 'Every preparation is made up to dilution-1, with an optional further dilution.',
          child: FieldGrid(columns: 3, [
            WNum('Made up to', 'sampleDil1', unit: 'mL'),
            WNum('Dilution - taken', 'sampleMl2', unit: 'mL'),
            WNum('Dilution - to', 'sampleDil2', unit: 'mL'),
          ]),
        ),
        Section(
          title: 'Impurity standard (spiking)',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FieldGrid([
              const WNum('Potency', 'impPotency', unit: '%'),
              const WNum('MW-I (base)', 'impMwBase'),
              const WNum('MW-II (salt)', 'impMwSalt'),
              WNum(factorLabel(w), 'rf'),
            ]),
            const SizedBox(height: 14),
            const WGrid(path: 'stocks', cols: stockCols),
          ]),
        ),
        const Section(
          title: 'Unspiked sample',
          subtitle: 'The sample without spike: its impurity is subtracted from the spiked results.',
          child: WGrid(path: 'unspiked', addRow: true, cols: [RsCol('sampleWt', 'Sample wt (mg)', w: 110), RsCol('area', 'Area')]),
        ),
        for (var li = 0; li < w.count('levels'); li++)
          Section(
            title: '${w.text('levels.$li.label')}${w.get('levels.$li.isLoq') == true ? ' (LOQ level)' : ''}',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 260, child: WText('Level name', 'levels.$li.label')),
              const SizedBox(height: 12),
              WGrid(path: 'levels.$li.preps', addRow: true, cols: const [
                RsCol('sampleWt', 'Sample wt (mg)', w: 110),
                RsCol('stockNo', 'Stock', w: 56),
                RsCol('mlAdded', 'Added (mL)', w: 90),
                RsCol('area', 'Area'),
              ]),
            ]),
          ),
        const Section(
          title: 'Limits',
          child: FieldGrid([
            WNum('Recovery NLT', 'recNlt', unit: '%'),
            WNum('Recovery NMT', 'recNmt', unit: '%'),
            WNum('%RSD NMT', 'rsdNmt', unit: '%'),
            WNum('LOQ recovery NLT', 'loqNlt', unit: '%'),
            WNum('LOQ recovery NMT', 'loqNmt', unit: '%'),
            WNum('LOQ %RSD NMT', 'loqRsdNmt', unit: '%'),
            WNum('Decimals - level mean', 'dpLevel'),
            WNum('Decimals - overall mean', 'dpOverallMean'),
            WNum('Decimals - overall %RSD', 'dpOverallRsd'),
          ]),
        ),
      ];

  static List<Widget> _results(RsWire w, R r) {
    if (r['ok'] != true) return [RsError(r)];
    return [
      Section(title: 'Standard', child: StdSummary(r)),
      Section(
        title: 'Spiking stocks',
        child: RsTable(heads: const ['Stock', 'Conc 1', 'Conc 2', 'Final (ug/mL)'], rows: [
          for (final s in rows(r['stocks'])) ['#${s['stockNo']}', fx(s['conc1'], 3), fx(s['conc2'], 3), fx(s['finalConc'], 3)],
        ]),
      ),
      Section(
        title: 'Unspiked sample',
        subtitle: 'Sample dilution factor ${fx(r['overallSampleDilFactor'], 3)}',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          RsTable(heads: const ['Set', 'Sample wt', 'Area', 'Impurity %'], rows: [
            for (final u in rows(r['unspiked'])) ['${u['setNo']}', fx(u['sampleWt'], 2), fx(u['area'], 1), fx(u['impPct'], 5)],
          ]),
          Padding(padding: const EdgeInsets.only(top: 8), child: Text('Mean ${fx(r['unspikedMeanPct'], 5)} %', style: const TextStyle(fontSize: 12))),
        ]),
      ),
      for (final l in rows(r['levels']))
        Section(
          title: '${l['label']} recovery',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            RsTable(heads: const ['Set', 'Added %', 'Found %', 'Recovery %'], rows: [
              for (final p in rows(l['preps'])) ['${p['setNo']}', fx(p['addedPct'], 5), fx(p['foundPct'], 5), fx(p['recoveryPct'], 2)],
            ]),
            const SizedBox(height: 10),
            StatGrid([
              StatTile(label: 'Mean', value: sx(l['reportedMean'])),
              StatTile(label: 'SD', value: fx(l['sdRecovery'], 2)),
              StatTile(label: '%RSD', value: fx(l['rsdRecovery'], 2)),
              StatTile(label: 'Status', value: sx(l['status']), verdict: verdictOf(l['status'] as String?)),
            ]),
          ]),
        ),
      Section(title: 'Overall (excluding LOQ)', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        StatGrid([
          StatTile(label: 'Mean recovery', value: sx(r['reportedOverallMean'])),
          StatTile(label: '%RSD', value: sx(r['reportedOverallRsd'])),
        ]),
        OverallBanner(r['overallStatus'] as String?),
      ])),
    ];
  }

  static List<PdfSection> _pdf(RsWire w, R r) => [
        PdfSection.keyValue('Inputs', inputPairs(w, {
          'productType': 'Product',
          'factorType': 'Factor',
          ...stdInputLabels,
          'impPotency': 'Impurity potency (%)',
          'rf': 'RRF / CF',
          'recNlt': 'Recovery NLT (%)',
          'recNmt': 'Recovery NMT (%)',
          'rsdNmt': '%RSD NMT (%)',
        })),
        PdfSection.keyValue('Standard', [
          ('Standard concentration (ug/mL)', fx(r['stdConc'], 5)),
          ('Mean area', fx(r['stdMean'], 1)),
          ('%RSD', fx(r['stdRsd'], 2)),
        ]),
        PdfSection.keyValue('Unspiked sample', [('Mean impurity %', fx(r['unspikedMeanPct'], 5))]),
        PdfSection.table('Recovery', const ['Level', 'Mean recovery %', 'SD', '%RSD', 'Status'], [
          for (final l in rows(r['levels'])) [sx(l['label']), sx(l['reportedMean']), fx(l['sdRecovery'], 2), fx(l['rsdRecovery'], 2), sx(l['status'])],
        ]),
        for (final l in rows(r['levels']))
          PdfSection.table('${l['label']} - preparations', const ['Set', 'Added %', 'Found %', 'Recovery %'], [
            for (final p in rows(l['preps'])) ['${p['setNo']}', fx(p['addedPct'], 5), fx(p['foundPct'], 5), fx(p['recoveryPct'], 2)],
          ]),
        PdfSection.keyValue('Overall (excluding LOQ)', [
          ('Mean recovery %', sx(r['reportedOverallMean'])),
          ('%RSD', sx(r['reportedOverallRsd'])),
          ('Overall', sx(r['overallStatus'])),
        ]),
      ];
}
