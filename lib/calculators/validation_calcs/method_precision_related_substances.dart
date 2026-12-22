/// Method Precision - Related Substances: six preparations of the sample, each impurity read against the
/// standard (RRF / CF, ND / BQL), judged by |diff| or %RSD depending on its level, plus the total impurities.
/// Import fills the standard injections only (the impurity table is a per-peak table a name/area list cannot fill).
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
  'productType', 'factorType', 'category', 'srNo', 'name', 'rrt', 'rf', 'loqPct', 'mwBase', 'mwSalt', 'criteriaLevelPct', //
  'diffLimit', 'impRsdLimit', 'totalRsdLimit', 'dpTotalMean', 'dpTotalRsd', 'dpMaxDiff', 'dpMaxRsd',
];

class MethodPrecisionRelatedSubstances extends StatelessWidget {
  const MethodPrecisionRelatedSubstances({super.key});

  @override
  Widget build(BuildContext context) => RsPage(
        title: 'Method Precision — Related Substances',
        description: 'Six preparations for known/unknown impurities with |diff| vs %RSD tiering',
        example: methodPrecisionExample,
        keep: _keep,
        compute: computeMethodPrecision,
        importsStandards: true,
        inputs: _inputs,
        results: _results,
        pdf: _pdf,
      );

  static List<Widget> _inputs(RsWire w) {
    final nPrep = w.count('preparations');
    return [
      const ProductCard(),
      const StdPrepCard(),
      const Section(
        title: 'Sample preparations',
        subtitle: 'One row per preparation: weight, made up to, optional dilution, and the retention time of the main peak.',
        child: WGrid(path: 'preparations', addRow: true, cols: [
          RsCol('sampleWt', 'Wt (mg)'),
          RsCol('sampleDil1', 'To (mL)'),
          RsCol('sampleMl2', 'Taken'),
          RsCol('sampleDil2', 'To'),
          RsCol('rt', 'RT'),
        ]),
      ),
      Section(
        title: 'Impurity peak areas',
        subtitle: 'Area of each impurity in every preparation. Blank is not detected; below the LOQ is reported as BQL.',
        child: WGrid(path: 'impurities', addRow: true, cols: [
          const RsCol('srNo', 'Sr', w: 50, numeric: false),
          const RsCol('category', 'known/unknown', w: 96, numeric: false),
          const RsCol('name', 'Name', w: 120, numeric: false),
          const RsCol('rrt', 'RRT', w: 60),
          RsCol('rf', factorLabel(w), w: 60),
          const RsCol('loqPct', 'LOQ %', w: 64),
          ...areaCols(nPrep, 'Prep'),
        ]),
      ),
      const Section(
        title: 'Criteria',
        subtitle: 'Impurities at or above the criteria level are judged by %RSD, the rest by the largest deviation from their mean.',
        child: FieldGrid([
          WNum('Criteria level', 'criteriaLevelPct', unit: '%'),
          WNum('|diff| limit', 'diffLimit', unit: '%'),
          WNum('Impurity %RSD limit', 'impRsdLimit', unit: '%'),
          WNum('Total %RSD limit', 'totalRsdLimit', unit: '%'),
          WNum('Decimals - total mean', 'dpTotalMean'),
          WNum('Decimals - total %RSD', 'dpTotalRsd'),
          WNum('Decimals - max diff', 'dpMaxDiff'),
          WNum('Decimals - max %RSD', 'dpMaxRsd'),
        ]),
      ),
    ];
  }

  static List<Widget> _results(RsWire w, R r) {
    if (r['ok'] != true) return [RsError(r)];
    final nPrep = w.count('preparations');
    return [
      Section(title: 'Standard', child: StdSummary(r)),
      Section(
        title: 'Results by preparation',
        child: RsTable(
          heads: ['Impurity', for (var k = 0; k < nPrep; k++) 'Prep ${k + 1}', 'Mean', '%RSD', 'Max |diff|', 'By', 'Status'],
          rows: [
            for (final i in rows(r['impurities']))
              [
                sx(i['displayName']),
                for (final c in rows(i['cells'])) tagText(c['tag'] as String, c['value'] as double?),
                fx(i['mean']),
                fx(i['rsd'], 1),
                fx(i['maxDiff']),
                sx(i['judgedBy']),
                statusPill(i['status'] as String?),
              ],
            [
              'Total',
              for (final t in r['totalPerPrep'] as List) fx(t),
              fx(r['totalMean']),
              fx(r['totalRsd'], 1),
              fx(r['totalMaxDiff']),
              '',
              statusPill(r['totalStatus'] as String?),
            ],
          ],
        ),
      ),
      Section(title: 'Summary', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        StatGrid([
          StatTile(label: 'Total mean', value: sx(r['reportedTotalMean'])),
          StatTile(label: 'Total %RSD', value: sx(r['reportedTotalRsd'])),
          StatTile(label: 'Highest |diff|', value: sx(r['reportedHighestDiff'])),
          StatTile(label: 'Highest imp %RSD', value: sx(r['reportedHighestImpRsd'])),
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
          'criteriaLevelPct': 'Criteria level (%)',
          'diffLimit': '|diff| limit (%)',
          'impRsdLimit': 'Impurity %RSD limit (%)',
          'totalRsdLimit': 'Total %RSD limit (%)',
        })),
        PdfSection.keyValue('Standard', [
          ('Standard concentration (ug/mL)', fx(r['stdConc'], 5)),
          ('Mean area', fx(r['stdMean'], 1)),
          ('%RSD', fx(r['stdRsd'], 2)),
        ]),
        PdfSection.table('Impurities (%)', const ['Impurity', 'Mean', '%RSD', 'Max |diff|', 'Judged by', 'Status'], [
          for (final i in rows(r['impurities'])) [sx(i['displayName']), fx(i['mean']), fx(i['rsd'], 1), fx(i['maxDiff']), sx(i['judgedBy']), sx(i['status'])],
        ]),
        PdfSection.keyValue('Total impurities', [
          ('Total mean', sx(r['reportedTotalMean'])),
          ('Total %RSD', sx(r['reportedTotalRsd'])),
          ('Total status', sx(r['totalStatus'])),
          ('Highest |diff|', sx(r['reportedHighestDiff'])),
          ('Highest impurity %RSD', sx(r['reportedHighestImpRsd'])),
          ('Overall', sx(r['overallStatus'])),
        ]),
      ];
}
