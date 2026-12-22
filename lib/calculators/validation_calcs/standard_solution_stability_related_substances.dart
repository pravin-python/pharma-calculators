/// Standard Solution Stability - Related Substances: several compounds of one standard solution read at several
/// time points; each time point's % difference from the initial area is judged against one limit, and the
/// hours the solution is stable up to are reported.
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

const _keep = ['dateTime', 'name', 'mwBase', 'mwSalt', 'diffLimit', 'dpHours', 'dpDiff'];

class StandardSolutionStabilityRelatedSubstances extends StatelessWidget {
  const StandardSolutionStabilityRelatedSubstances({super.key});

  @override
  Widget build(BuildContext context) => RsPage(
        title: 'Standard Solution Stability — Related Substances',
        description: 'Multi-compound standard stability (% diff vs initial & stable-up-to hours)',
        example: stdStabilityExample,
        keep: _keep,
        compute: computeStdStability,
        inputs: _inputs,
        results: _results,
        pdf: _pdf,
      );

  static List<Widget> _inputs(RsWire w) => [
        const StdPrepCard(areas: false),
        const Section(
          title: 'Time points',
          subtitle: 'Date and time as YYYY-MM-DD HH:MM: the elapsed hours are counted from the first row.',
          child: WGrid(path: 'timePoints', addRow: true, minRows: 2, cols: [RsCol('dateTime', 'Date / time', w: 160, numeric: false)]),
        ),
        Section(
          title: 'Compounds',
          subtitle: 'Peak area of each compound at every time point. The first is the initial value.',
          child: WGrid(path: 'compounds', addRow: true, cols: [const RsCol('name', 'Name', w: 130, numeric: false), ...areaCols(w.count('timePoints'), 'T')]),
        ),
        const Section(
          title: 'Criteria',
          child: FieldGrid(columns: 3, [
            WNum('|diff| limit', 'diffLimit', unit: '%'),
            WNum('Decimals - hours', 'dpHours'),
            WNum('Decimals - diff', 'dpDiff'),
          ]),
        ),
      ];

  static List<Widget> _results(RsWire w, R r) {
    if (r['ok'] != true) return [RsError(r)];
    final hours = (r['elapsedHours'] as List).cast<double?>();
    final tp = (r['tpStatuses'] as List).map((s) => (s as String?) ?? '-').join(' / ');
    return [
      Section(title: 'Standard', child: StdSummary({'stdStageConcs': r['stdStageConcs'], 'stdConc': r['stdConc']})),
      Section(title: '% difference from the initial area', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        RsTable(
          heads: ['Compound', for (final h in hours.skip(1)) '${fx(h, 1)} h', 'Max |diff|', 'Status'],
          rows: [
            for (final c in rows(r['compounds']))
              [sx(c['name']), for (final d in c['tpDiffs'] as List) fx(d, 2), fx(c['maxAbsDiff'], 2), statusPill(c['status'] as String?)],
          ],
        ),
        Padding(padding: const EdgeInsets.only(top: 10), child: Text('Time point status: $tp', style: const TextStyle(fontSize: 12))),
        const SizedBox(height: 10),
        StatGrid([
          StatTile(label: 'Stable up to (h)', value: sx(r['reportedStableUpTo'])),
          StatTile(label: 'Highest |diff|', value: sx(r['reportedHighestDiff'])),
        ]),
        OverallBanner(r['overallStatus'] as String?),
      ])),
    ];
  }

  static List<PdfSection> _pdf(RsWire w, R r) => [
        PdfSection.keyValue('Inputs', inputPairs(w, {...stdInputLabels, 'diffLimit': '|diff| limit (%)'})),
        PdfSection.keyValue('Standard', [('Concentration (ug/mL)', fx(r['stdConc'], 5))]),
        PdfSection.table('Compounds', const ['Compound', 'Initial area', 'Max |diff| %', 'Status'], [
          for (final c in rows(r['compounds'])) [sx(c['name']), fx(c['initialArea'], 1), fx(c['maxAbsDiff'], 2), sx(c['status'])],
        ]),
        PdfSection.keyValue('Conclusion', [
          ('Stable up to (h)', sx(r['reportedStableUpTo'])),
          ('Highest |diff| %', sx(r['reportedHighestDiff'])),
          ('Overall', sx(r['overallStatus'])),
        ]),
      ];
}
