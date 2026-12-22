/// Linearity, RRF & LOD/LOQ - Related Substances: impurity calibration curve from stock dilutions, residuals,
/// ICH Q2 LOD/LOQ prediction (3.3 / 10 x Syx / slope) and the RRF / CF against the API slope.
library;

import 'package:flutter/material.dart';

import '../../engines/rs_validation.dart';
import '../../ui/ui.dart';
import 'shared_g3/calibration_chart.dart';
import 'shared_g3/rs_cards.dart';
import 'shared_g3/rs_examples.dart';
import 'shared_g3/rs_fields.dart';
import 'shared_g3/rs_page.dart';
import 'shared_g3/rs_results.dart';
import 'shared_g3/rs_wire.dart';

const _keep = ['mwBase', 'mwSalt', 'rNlt', 'r2Nlt', 'yInterceptNmt', 'dpSlope', 'dpIntercept', 'dpR', 'dpR2', 'dpYInt', 'dpRss', 'dpLodLoq', 'dpRrfCf', 'stockNo'];

class LinearityRrfAndLodLoqRelatedSubstances extends StatelessWidget {
  const LinearityRrfAndLodLoqRelatedSubstances({super.key});

  @override
  Widget build(BuildContext context) => RsPage(
        title: 'Linearity, RRF & LOD/LOQ — Related Substances',
        description: 'Impurity calibration curve, residuals, ICH Q2 LOD/LOQ prediction and RRF/CF',
        example: linearityExample,
        keep: _keep,
        compute: computeLinearityRrf,
        inputs: _inputs,
        results: _results,
        pdf: _pdf,
      );

  static List<Widget> _inputs(RsWire w) => [
        const Section(
          title: 'Test concentration',
          subtitle: 'The sample solution the impurity is expressed against. Average weight and label claim apply to a formulation.',
          child: FieldGrid([
            WNum('Average weight', 'avgWt', unit: 'mg'),
            WNum('Label claim', 'labelClaim', unit: 'mg'),
            WNum('Sample weight', 'sampleWt', unit: 'mg'),
            WNum('Made up to', 'sampleDil1', unit: 'mL'),
            WNum('Dilution - taken', 'sampleMl2', unit: 'mL'),
            WNum('Dilution - to', 'sampleDil2', unit: 'mL'),
            WNum('Specification limit', 'specLimitPct', unit: '%'),
          ]),
        ),
        const Section(
          title: 'Impurity standard stocks',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FieldGrid(columns: 3, [WNum('Potency', 'potency', unit: '%'), WNum('MW-I (base)', 'mwBase'), WNum('MW-II (salt)', 'mwSalt')]),
            SizedBox(height: 14),
            WGrid(path: 'stocks', cols: stockCols),
          ]),
        ),
        Section(
          title: 'Linearity levels',
          subtitle: 'Each level: stock used, volume taken, made up to and the peak areas.',
          child: WGrid(path: 'levels', addRow: true, minRows: 2, cols: [
            const RsCol('stockNo', 'Stock', w: 56),
            const RsCol('mlTaken', 'Taken (mL)', w: 90),
            const RsCol('dilutionMl', 'To (mL)', w: 84),
            ...areaCols(2, 'Area'),
          ]),
        ),
        const Section(
          title: 'RRF and limits',
          child: FieldGrid([
            WNum('API slope', 'apiSlope'),
            WNum('100 % level no.', 'level100Index'),
            WNum('r NLT', 'rNlt'),
            WNum('r2 NLT', 'r2Nlt'),
            WNum('Y-intercept NMT', 'yInterceptNmt', unit: '%'),
            WNum('Decimals - slope', 'dpSlope'),
            WNum('Decimals - intercept', 'dpIntercept'),
            WNum('Decimals - r', 'dpR'),
            WNum('Decimals - r2', 'dpR2'),
            WNum('Decimals - Y-int %', 'dpYInt'),
            WNum('Decimals - RSS', 'dpRss'),
            WNum('Decimals - LOD/LOQ', 'dpLodLoq'),
            WNum('Decimals - RRF/CF', 'dpRrfCf'),
          ]),
        ),
      ];

  static List<Widget> _results(RsWire w, R r) {
    if (r['ok'] != true) return [RsError(r)];
    final levels = rows(r['levels']);
    final pts = [
      for (final l in levels)
        if (l['conc'] != null && l['meanArea'] != null) (l['conc'] as double, l['meanArea'] as double),
    ];
    final xs = pts.map((p) => p.$1);
    final slope = r['slope'] as double, intercept = r['intercept'] as double;
    final line = pts.isEmpty
        ? <(double, double)>[]
        : [for (final x in [xs.reduce((a, b) => a < b ? a : b), xs.reduce((a, b) => a > b ? a : b)]) (x, intercept + slope * x)];
    return [
      Section(
        title: 'Concentrations',
        subtitle: 'Test concentration ${fx(r['testConc'], 3)} ug/mL; specification level ${fx(r['specLevelConc'], 4)} ug/mL.',
        child: RsTable(heads: const ['Stock', 'Conc 1', 'Conc 2', 'Final (ug/mL)'], rows: [
          for (final s in rows(r['stocks'])) ['#${s['stockNo']}', fx(s['conc1']), fx(s['conc2']), fx(s['finalConc'], 5)],
        ]),
      ),
      Section(title: 'Calibration curve', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CalibrationChart(points: pts, line: line),
        const SizedBox(height: 12),
        RsTable(heads: const ['Level', 'Conc', '% of spec', 'Mean area', 'Predicted', 'Residual', 'Residual %'], rows: [
          for (final l in levels)
            ['${l['levelNo']}', fx(l['conc'], 5), fx(l['pctOfSpecLevel'], 1), fx(l['meanArea'], 1), fx(l['predictedArea'], 1), fx(l['residual'], 2), fx(l['residualPct'], 3)],
        ]),
      ])),
      Section(title: 'Regression, LOD / LOQ and RRF', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        StatGrid([
          StatTile(label: 'Slope', value: sx(r['reportedSlope'])),
          StatTile(label: 'Intercept', value: sx(r['reportedIntercept'])),
          StatTile(label: 'r', value: sx(r['reportedR']), verdict: verdictOf(r['rStatus'] as String?)),
          StatTile(label: 'r2', value: sx(r['reportedR2']), verdict: verdictOf(r['r2Status'] as String?)),
          StatTile(label: 'Y-int % of 100 %', value: sx(r['reportedYIntPct']), verdict: verdictOf(r['yIntStatus'] as String?)),
          StatTile(label: 'RSS', value: sx(r['reportedRss'])),
          StatTile(label: 'LOD (ug/mL)', value: sx(r['reportedLodUgMl'])),
          StatTile(label: 'LOQ (ug/mL)', value: sx(r['reportedLoqUgMl'])),
          StatTile(label: 'LOD (% of test)', value: fx(r['lodPct'])),
          StatTile(label: 'LOQ (% of test)', value: fx(r['loqPct'])),
          StatTile(label: 'RRF', value: sx(r['reportedRrf'])),
          StatTile(label: 'CF', value: sx(r['reportedCf'])),
        ]),
        OverallBanner(r['overallStatus'] as String?),
      ])),
    ];
  }

  static List<PdfSection> _pdf(RsWire w, R r) => [
        PdfSection.keyValue('Inputs', inputPairs(w, {
          'sampleWt': 'Sample weight (mg)',
          'sampleDil1': 'Made up to (mL)',
          'specLimitPct': 'Specification limit (%)',
          'potency': 'Impurity potency (%)',
          'apiSlope': 'API slope',
          'rNlt': 'r NLT',
          'r2Nlt': 'r2 NLT',
          'yInterceptNmt': 'Y-intercept NMT (%)',
        })),
        PdfSection.table('Linearity levels', const ['Level', 'Conc (ug/mL)', '% of spec', 'Mean area', 'Predicted', 'Residual %'], [
          for (final l in rows(r['levels'])) ['${l['levelNo']}', fx(l['conc'], 5), fx(l['pctOfSpecLevel'], 1), fx(l['meanArea'], 1), fx(l['predictedArea'], 1), fx(l['residualPct'], 3)],
        ]),
        PdfSection.keyValue('Regression', [
          ('Slope', sx(r['reportedSlope'])),
          ('Intercept', sx(r['reportedIntercept'])),
          ('r', sx(r['reportedR'])),
          ('r2', sx(r['reportedR2'])),
          ('Y-intercept (% of 100 % response)', sx(r['reportedYIntPct'])),
          ('Residual sum of squares', sx(r['reportedRss'])),
        ]),
        PdfSection.keyValue('LOD / LOQ and RRF', [
          ('LOD (ug/mL)', sx(r['reportedLodUgMl'])),
          ('LOQ (ug/mL)', sx(r['reportedLoqUgMl'])),
          ('LOD (% of test)', fx(r['lodPct'])),
          ('LOQ (% of test)', fx(r['loqPct'])),
          ('RRF', sx(r['reportedRrf'])),
          ('CF', sx(r['reportedCf'])),
          ('Overall', sx(r['overallStatus'])),
        ]),
      ];
}
