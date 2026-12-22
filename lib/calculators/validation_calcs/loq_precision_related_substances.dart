/// LOQ Precision - Related Substances: six replicate injections at the LOQ level for each compound; %RSD against
/// its limit and the lowest S/N against the minimum.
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

const _keep = ['name', 'defaultRsdNmt', 'snNlt', 'dpRsd'];

class LoqPrecisionRelatedSubstances extends StatelessWidget {
  const LoqPrecisionRelatedSubstances({super.key});

  @override
  Widget build(BuildContext context) => RsPage(
        title: 'LOQ Precision — Related Substances',
        description: 'Six-replicate LOQ precision (% RSD and lowest S/N) across compounds',
        example: loqPrecisionExample,
        keep: _keep,
        compute: computeLoqPrecision,
        inputs: _inputs,
        results: _results,
        pdf: _pdf,
      );

  static List<Widget> _inputs(RsWire w) => [
        const Section(
          title: 'Limits',
          child: FieldGrid(columns: 3, [
            WNum('Default %RSD NMT', 'defaultRsdNmt', unit: '%'),
            WNum('S/N NLT', 'snNlt'),
            WNum('Decimals - %RSD', 'dpRsd'),
          ]),
        ),
        Section(
          title: 'LOQ injections',
          subtitle: 'Replicate peak areas at the LOQ level, the lowest S/N seen and an optional own %RSD limit.',
          child: WGrid(path: 'compounds', addRow: true, cols: [
            const RsCol('name', 'Name', w: 130, numeric: false),
            ...areaCols(6, 'Inj'),
            const RsCol('snLowest', 'Lowest S/N', w: 90),
            const RsCol('rsdNmt', 'RSD NMT', w: 80),
          ]),
        ),
      ];

  static List<Widget> _results(RsWire w, R r) => [
        Section(title: 'Results', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          RsTable(
            heads: const ['Compound', 'n', 'Mean area', 'S/N', 'S/N status', '%RSD', 'Limit', 'Status'],
            rows: [
              for (final c in rows(r['compounds']))
                [
                  sx(c['name']),
                  '${c['nInj']}',
                  fx(c['meanArea'], 1),
                  fx(c['snLowest'], 1),
                  statusPill(c['snStatus'] as String?),
                  fx(c['rsd'], 2),
                  fx(c['effectiveRsdLimit'], 1),
                  statusPill(c['status'] as String?),
                ],
            ],
          ),
          const SizedBox(height: 12),
          StatGrid([StatTile(label: 'Highest %RSD', value: sx(r['reportedHighestRsd']))]),
          OverallBanner(r['overallStatus'] as String?),
        ])),
      ];

  static List<PdfSection> _pdf(RsWire w, R r) => [
        PdfSection.keyValue('Inputs', inputPairs(w, {'defaultRsdNmt': 'Default %RSD NMT (%)', 'snNlt': 'S/N NLT'})),
        PdfSection.table('LOQ precision', const ['Compound', 'n', 'Mean area', 'S/N', '%RSD', 'RSD NMT', 'Status'], [
          for (final c in rows(r['compounds']))
            [sx(c['name']), '${c['nInj']}', fx(c['meanArea'], 1), fx(c['snLowest'], 1), fx(c['rsd'], 2), fx(c['effectiveRsdLimit'], 1), sx(c['status'])],
        ]),
        PdfSection.keyValue('Conclusion', [('Highest %RSD', sx(r['reportedHighestRsd'])), ('Overall', sx(r['overallStatus']))]),
      ];
}
