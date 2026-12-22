/// Sample Solution Stability - Related Substances: one sample solution read at several time points; each impurity's
/// change from the first time point is judged by |diff| or %RSD (by its initial level), with new-peak detection
/// and the hours the solution is stable up to.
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
  'productType', 'factorType', 'dateTime', 'srNo', 'name', 'rrt', 'rf', 'loqPct', 'mwBase', 'mwSalt', 'criteriaLevelPct', //
  'indivDiffLimit', 'totalDiffLimit', 'aboveRsdLimit', 'dpHours', 'dpDiff', 'dpRsd', 'dpTotal',
];

class SampleSolutionStabilityRelatedSubstances extends StatelessWidget {
  const SampleSolutionStabilityRelatedSubstances({super.key});

  @override
  Widget build(BuildContext context) => RsPage(
        title: 'Sample Solution Stability — Related Substances',
        description: 'Single sample impurity growth (|diff| vs %RSD tiering, new peak check & stable hours)',
        example: sampleStabilityExample,
        keep: _keep,
        compute: computeSampleStability,
        inputs: _inputs,
        results: _results,
        pdf: _pdf,
      );

  static List<Widget> _inputs(RsWire w) => [
        const ProductCard(),
        const StdPrepCard(),
        const SamplePrepCard(),
        const Section(
          title: 'Time points',
          subtitle: 'Date and time as YYYY-MM-DD HH:MM: the elapsed hours are counted from the first row.',
          child: WGrid(path: 'timePoints', addRow: true, minRows: 2, cols: [RsCol('dateTime', 'Date / time', w: 160, numeric: false)]),
        ),
        Section(
          title: 'Impurity peak areas',
          subtitle: 'Area of each impurity at every time point, in the order above.',
          child: WGrid(path: 'impurities', addRow: true, cols: [
            const RsCol('srNo', 'Sr', w: 50, numeric: false),
            const RsCol('name', 'Name', w: 120, numeric: false),
            const RsCol('rrt', 'RRT', w: 60),
            RsCol('rf', factorLabel(w), w: 60),
            const RsCol('loqPct', 'LOQ %', w: 64),
            ...areaCols(w.count('timePoints'), 'T'),
          ]),
        ),
        const Section(
          title: 'Criteria',
          child: FieldGrid([
            WNum('Criteria level', 'criteriaLevelPct', unit: '%'),
            WNum('Individual |diff| limit', 'indivDiffLimit', unit: '%'),
            WNum('Total |diff| limit', 'totalDiffLimit', unit: '%'),
            WNum('%RSD limit (above level)', 'aboveRsdLimit', unit: '%'),
            WNum('Decimals - hours', 'dpHours'),
            WNum('Decimals - diff', 'dpDiff'),
            WNum('Decimals - %RSD', 'dpRsd'),
            WNum('Decimals - total', 'dpTotal'),
          ]),
        ),
      ];

  static List<double?> _hours(R r) => [for (final h in (r['elapsedHours'] as List)) h as double?];

  static List<Widget> _results(RsWire w, R r) {
    if (r['ok'] != true) return [RsError(r)];
    final hours = _hours(r);
    final tp = (r['tpStatuses'] as List).cast<String?>();
    final extra = (r['additionalPeaksPerTp'] as List).cast<int>();
    return [
      Section(title: 'Standard', child: StdSummary(r)),
      Section(
        title: 'Change from the first time point',
        subtitle: 'Sample concentration ${fx(r['sampleConc'], 1)} ug/mL. |diff| is the change in %; %RSD is of the first and the later result.',
        child: RsTable(
          heads: ['Impurity', 'By', for (final h in hours.skip(1)) '${fx(h, 1)} h', 'Max', 'Status'],
          rows: [
            for (final i in rows(r['impurities']))
              [
                '${sx(i['displayName'])}${i['newPeak'] == true ? ' (new peak)' : ''}',
                sx(i['judgedBy']),
                for (final c in i['changes'] as List) fx(c),
                fx(i['maxChange']),
                statusPill(i['status'] as String?),
              ],
            [
              'Total',
              sx(r['totalJudgedBy']),
              for (final c in r['totalChanges'] as List) fx(c),
              fx(r['totalMaxChange']),
              statusPill(r['totalStatus'] as String?),
            ],
          ],
        ),
      ),
      Section(title: 'Time points', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        RsTable(heads: const ['Hours', 'Total %', 'Additional peaks', 'Status'], rows: [
          for (var k = 0; k < tp.length; k++) [fx(hours[k + 1], 1), fx((r['totalPerTp'] as List)[k + 1]), '${extra[k]}', statusPill(tp[k])],
        ]),
        const SizedBox(height: 12),
        StatGrid([
          StatTile(label: 'Stable up to (h)', value: sx(r['reportedStableUpTo'])),
          StatTile(label: 'Highest |diff|', value: sx(r['reportedHighestDiff'])),
          StatTile(label: 'Highest %RSD', value: sx(r['reportedHighestRsd'])),
          StatTile(label: 'Largest total change', value: sx(r['reportedTotalMaxChange'])),
        ]),
        OverallBanner(r['overallStatus'] as String?),
      ])),
    ];
  }

  static List<PdfSection> _pdf(RsWire w, R r) {
    final hours = _hours(r);
    final tp = (r['tpStatuses'] as List).cast<String?>();
    return [
      PdfSection.keyValue('Inputs', inputPairs(w, {
        'productType': 'Product',
        'factorType': 'Factor',
        ...stdInputLabels,
        'sampleWt': 'Sample weight (mg)',
        'sampleDil1': 'Sample made up to (mL)',
        'criteriaLevelPct': 'Criteria level (%)',
        'indivDiffLimit': 'Individual |diff| limit (%)',
        'totalDiffLimit': 'Total |diff| limit (%)',
        'aboveRsdLimit': '%RSD limit (%)',
      })),
      PdfSection.table('Impurities', const ['Impurity', 'Judged by', 'Max change', 'New peak', 'Status'], [
        for (final i in rows(r['impurities'])) [sx(i['displayName']), sx(i['judgedBy']), fx(i['maxChange']), i['newPeak'] == true ? 'Yes' : 'No', sx(i['status'])],
      ]),
      PdfSection.keyValue('Total impurities', [
        ('Judged by', sx(r['totalJudgedBy'])),
        ('Largest change', sx(r['reportedTotalMaxChange'])),
        ('Status', sx(r['totalStatus'])),
      ]),
      PdfSection.table('Time points', const ['Hours', 'Additional peaks', 'Status'], [
        for (var k = 0; k < tp.length; k++) [fx(hours[k + 1], 1), '${(r['additionalPeaksPerTp'] as List)[k]}', sx(tp[k])],
      ]),
      PdfSection.keyValue('Conclusion', [
        ('Stable up to (h)', sx(r['reportedStableUpTo'])),
        ('Highest |diff|', sx(r['reportedHighestDiff'])),
        ('Highest %RSD', sx(r['reportedHighestRsd'])),
        ('Overall', sx(r['overallStatus'])),
      ]),
    ];
  }
}
