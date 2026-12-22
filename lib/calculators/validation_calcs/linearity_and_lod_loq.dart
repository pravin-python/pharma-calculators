/// Linearity and LOD-LOQ: least-squares calibration line through concentration / response levels (replicate
/// injections are averaged), r, R2, residuals and the ICH Q2 detection and quantitation limits (3.3 and 10 sigma / S),
/// optionally as % of the test concentration, with a plot.
library;

import 'package:flutter/material.dart';

import '../../engines/rs_shared.dart' show readings;
import '../../ui/ui.dart';
import 'shared_g1/format.dart';
import 'shared_g1/layout.dart';
import 'shared_g1/lod_loq_calc.dart';
import 'shared_g1/xy_chart.dart';

/// Example calibration (concentration in µg/mL, two peak-area injections per level).
const List<List<String>> lodLoqExampleLevels = [
  ['0.5', '4390', '4410'],
  ['1', '8650', '8610'],
  ['2', '17210', '17150'],
  ['4', '34100', '34300'],
  ['6', '51220', '51050'],
  ['8', '68300', '68620'],
  ['10', '85250', '85090'],
];
const String lodLoqExampleTestConc = '10';

const int _inputCols = 3; // concentration, area 1, area 2

class LinearityAndLodLoqScreen extends StatefulWidget {
  const LinearityAndLodLoqScreen({super.key});

  @override
  State<LinearityAndLodLoqScreen> createState() => _LinearityAndLodLoqScreenState();
}

class _LinearityAndLodLoqScreenState extends State<LinearityAndLodLoqScreen> {
  static const _defaultRows = 6;
  List<List<String>> levels = [for (var i = 0; i < _defaultRows; i++) blankCells(_inputCols)];
  String testConc = '';
  String rNlt = '0.99';
  SigmaBasis basis = SigmaBasis.residualSd;

  void _clear() {
    levels = [for (var i = 0; i < _defaultRows; i++) blankCells(_inputCols)];
    testConc = '';
    rNlt = '0.99';
    basis = SigmaBasis.residualSd;
  }

  /// Usable levels: a concentration and at least one numeric response; the response is the mean of the injections.
  ({List<double> conc, List<double> resp, List<double?> meanByRow}) _usable() {
    final conc = <double>[], resp = <double>[];
    final means = <double?>[];
    for (final l in levels) {
      final x = parseNum(l[0]);
      final areas = readings([l[1], l[2]]);
      final m = areas.isEmpty ? null : areas.reduce((a, b) => a + b) / areas.length;
      means.add(m);
      if (x != null && m != null) {
        conc.add(x);
        resp.add(m);
      }
    }
    return (conc: conc, resp: resp, meanByRow: means);
  }

  @override
  Widget build(BuildContext context) {
    final u = _usable();
    final calc = computeLodLoq(u.conc, u.resp, basis);
    final res = calc.result;
    final test = parseNum(testConc);
    return CalcScaffold(
      title: 'Linearity and LOD-LOQ',
      description: 'Regression, residuals, LOD and LOQ from the calibration line',
      onExample: () {
        setState(() {
          levels = [for (final l in lodLoqExampleLevels) List.of(l)];
          testConc = lodLoqExampleTestConc;
        });
        showToast(context, 'Example data loaded and calculated.');
      },
      onClear: () => setState(_clear),
      onExportPdf: res == null ? null : () => exportPdf(context, title: 'Linearity and LOD-LOQ Report', sections: _pdf(res, test)),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(
          title: 'Settings',
          child: FieldGrid(children: [
            NumField(label: 'Test concentration (optional)', unit: 'µg/mL', text: testConc, onChanged: (v) => setState(() => testConc = v)),
            NumField(label: 'r NLT', text: rNlt, onChanged: (v) => setState(() => rNlt = v)),
            DropdownField<SigmaBasis>(label: 'σ taken as', value: basis, items: SigmaBasis.values, itemLabel: (b) => b.label, onChanged: (b) => setState(() => basis = b ?? basis)),
          ]),
        ),
        cardGap,
        Section(
          title: 'Calibration levels',
          subtitle: 'Concentration and the peak areas of each level; the mean area is regressed on concentration. Blank rows are ignored.',
          child: WideScroll(
            minWidth: 560,
            child: DataGrid(
              indexTitle: 'Level',
              columns: const [
                GridColumn('Conc.', unit: 'µg/mL'),
                GridColumn('Area 1'),
                GridColumn('Area 2'),
                GridColumn('Mean area', readOnly: true),
                GridColumn('Residual', readOnly: true),
              ],
              rows: _gridRows(u.meanByRow, res),
              minRows: 3,
              addLabel: 'Add level',
              onChanged: (rows) => setState(() => levels = inputColumns(rows, _inputCols)),
            ),
          ),
        ),
      ]),
      result: _ResultPanel(error: calc.error, result: res, testConc: test, rNlt: parseNum(rNlt), basis: basis, hasInput: u.meanByRow.any((m) => m != null)),
    );
  }

  /// Grid rows: the typed cells plus mean area and residual (residual only for rows used in the fit).
  List<List<String>> _gridRows(List<double?> means, LodLoqResult? res) {
    var fitIndex = 0;
    return [
      for (final (i, l) in levels.indexed)
        [
          ...l,
          fmt(means[i], 1),
          if (res != null && parseNum(l[0]) != null && means[i] != null) fmt(res.points[fitIndex++].residual, 2) else '-',
        ],
    ];
  }

  List<PdfSection> _pdf(LodLoqResult r, double? test) => [
        PdfSection.table('Calibration levels', ['Conc. (ug/mL)', 'Mean area', 'Fitted', 'Residual', 'Residual %'], [
          for (final p in r.points) [fmt(p.conc, 4), fmt(p.response, 1), fmt(p.fitted, 1), fmt(p.residual, 2), fmt(p.residualPct, 3)],
        ]),
        PdfSection.keyValue('Regression', [
          ('Levels used', '${r.points.length}'),
          ('Slope (S)', fmt(r.slope, 4)),
          ('Intercept', fmt(r.intercept, 4)),
          ('Correlation coefficient (r)', fmt(r.r, 5)),
          ('Coefficient of determination (r2)', fmt(r.r2, 5)),
          ('Residual SD (Sy/x)', fmt(r.syx, 4)),
          ('Residual sum of squares', fmt(r.rss, 2)),
        ]),
        PdfSection.keyValue('Detection and quantitation limits (ICH Q2)', [
          ('sigma basis', basis.label),
          ('sigma', fmt(r.sigma, 4)),
          ('LOD = 3.3 sigma / S (ug/mL)', fmt(r.lod, 4)),
          ('LOQ = 10 sigma / S (ug/mL)', fmt(r.loq, 4)),
          if (test != null && test > 0) ...[('LOD (% of test)', fmt(r.lod / test * 100, 4)), ('LOQ (% of test)', fmt(r.loq / test * 100, 4))],
        ]),
      ];
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.error, required this.result, required this.testConc, required this.rNlt, required this.basis, required this.hasInput});
  final String? error;
  final LodLoqResult? result;
  final double? testConc;
  final double? rNlt;
  final SigmaBasis basis;
  final bool hasInput;

  @override
  Widget build(BuildContext context) {
    final r = result;
    if (r == null) return Section(title: 'Result', child: InfoBanner(hasInput ? error! : 'Enter the calibration levels to see the regression and the limits.'));
    final rVerdict = rNlt != null && rNlt! > 0 ? (r.r >= rNlt! ? Verdict.pass : Verdict.fail) : null;
    final showPct = testConc != null && testConc! > 0;
    Widget tile(String l, String v, {String? unit, Verdict? verdict}) => SizedBox(width: 170, child: StatTile(label: l, value: v, unit: unit, verdict: verdict));
    return Section(title: 'Result', children: [
      Wrap(spacing: 10, runSpacing: 10, children: [
        tile('Slope (S)', fmt(r.slope, 4)),
        tile('Intercept', fmt(r.intercept, 4)),
        tile('r', fmt(r.r, 5), verdict: rVerdict),
        tile('r²', fmt(r.r2, 5)),
        tile('Residual SD (Sy/x)', fmt(r.syx, 4)),
        tile('Residual sum of squares', fmt(r.rss, 2)),
      ]),
      const SizedBox(height: 14),
      Text('Detection and quantitation limits (σ = ${basis == SigmaBasis.residualSd ? 'Sy/x' : 'SE of intercept'} = ${fmt(r.sigma, 4)})', style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Wrap(spacing: 10, runSpacing: 10, children: [
        tile('LOD (3.3 σ / S)', fmt(r.lod, 4), unit: 'µg/mL'),
        tile('LOQ (10 σ / S)', fmt(r.loq, 4), unit: 'µg/mL'),
        if (showPct) tile('LOD (% of test)', fmt(r.lod / testConc! * 100, 4), unit: '%'),
        if (showPct) tile('LOQ (% of test)', fmt(r.loq / testConc! * 100, 4), unit: '%'),
      ]),
      const SizedBox(height: 14),
      ResultTable(
        headers: const ['Conc.', 'Mean area', 'Fitted', 'Residual', 'Residual %'],
        rows: [for (final p in r.points) [fmt(p.conc, 3), fmt(p.response, 1), fmt(p.fitted, 1), fmt(p.residual, 2), fmt(p.residualPct, 3)]],
      ),
      const SizedBox(height: 14),
      XYChart(
        points: [for (final p in r.points) (p.conc, p.response)],
        line: [
          for (final x in [r.points.map((p) => p.conc).reduce((a, b) => a < b ? a : b), r.points.map((p) => p.conc).reduce((a, b) => a > b ? a : b)]) (x, r.slope * x + r.intercept),
        ],
        xLabel: 'Concentration (µg/mL)',
        yLabel: 'Mean peak area',
      ),
    ]);
  }
}
