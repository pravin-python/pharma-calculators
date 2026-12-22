/// Linearity - Assay & Dissolution: up to three stock solutions (potency / salt corrected, up to three dilution
/// stages), linearity levels taken from a stock and injected in replicate, and the least-squares regression of
/// peak area on concentration with r, r2, % Y-intercept, RSS, a range check and a plot.
library;

import 'package:flutter/material.dart';

import '../../engines/linearity_assay.dart';
import '../../ui/ui.dart';
import 'shared_g1/format.dart';
import 'shared_g1/layout.dart';
import 'shared_g1/xy_chart.dart';

/// The captured LabQuants example, as the engine request.
const Map<String, dynamic> linearityAssayExample = {
  'avgWt': '100',
  'labelClaim': '2.5',
  'sampleWt': '1000',
  'sampleDil1': '100',
  'sampleMl2': '5',
  'sampleDil2': '50',
  'potency': '99.5',
  'mwBase': '1',
  'mwSalt': '1',
  'stocks': [
    {'wt': '25.0', 'dil1': '100', 'ml2': '', 'dil2': '', 'ml3': '', 'dil3': ''},
    {'wt': '', 'dil1': '', 'ml2': '', 'dil2': '', 'ml3': '', 'dil3': ''},
    {'wt': '', 'dil1': '', 'ml2': '', 'dil2': '', 'ml3': '', 'dil3': ''},
  ],
  'levels': [
    {'stockNo': '1', 'mlTaken': '2.5', 'dilutionMl': '50', 'areas': ['425100', '424300']},
    {'stockNo': '1', 'mlTaken': '4', 'dilutionMl': '50', 'areas': ['679500', '682100']},
    {'stockNo': '1', 'mlTaken': '4.5', 'dilutionMl': '50', 'areas': ['763300', '763400']},
    {'stockNo': '1', 'mlTaken': '5', 'dilutionMl': '50', 'areas': ['850800', '849500']},
    {'stockNo': '1', 'mlTaken': '5.5', 'dilutionMl': '50', 'areas': ['935500', '934100']},
    {'stockNo': '1', 'mlTaken': '6', 'dilutionMl': '50', 'areas': ['1019000', '1021200']},
    {'stockNo': '1', 'mlTaken': '7.5', 'dilutionMl': '50', 'areas': ['1275500', '1277000']},
  ],
  'level100Index': '',
  'rNlt': '0.99',
  'r2Nlt': '',
  'yInterceptNmt': '2',
  'dpSlope': '2',
  'dpIntercept': '2',
  'dpR': '4',
  'dpR2': '4',
  'dpYInt': '2',
  'dpRss': '0',
};

const List<String> _stockKeys = ['wt', 'dil1', 'ml2', 'dil2', 'ml3', 'dil3'];
const int _levelInputs = 3; // stock no., mL taken, made up to

class LinearityAssayAndDissolutionScreen extends StatefulWidget {
  const LinearityAssayAndDissolutionScreen({super.key});

  @override
  State<LinearityAssayAndDissolutionScreen> createState() => _LinearityAssayAndDissolutionScreenState();
}

class _LinearityAssayAndDissolutionScreenState extends State<LinearityAssayAndDissolutionScreen> {
  // Sample (test concentration) and analyte.
  final Map<String, String> v = {};
  late List<List<String>> stocks;
  late List<List<String>> levels; // stock no., taken, to, then one cell per injection
  int injections = 2;

  static const _textKeys = [
    'avgWt', 'labelClaim', 'sampleWt', 'sampleDil1', 'sampleMl2', 'sampleDil2', 'potency', 'mwBase', 'mwSalt', 'level100Index',
    'rNlt', 'r2Nlt', 'yInterceptNmt', 'dpSlope', 'dpIntercept', 'dpR', 'dpR2', 'dpYInt', 'dpRss',
  ];

  @override
  void initState() {
    super.initState();
    _clear();
  }

  void _clear() {
    v
      ..clear()
      ..addAll({for (final k in _textKeys) k: ''})
      ..addAll({'mwBase': '1', 'mwSalt': '1', 'rNlt': '0.99', 'yInterceptNmt': '2', 'dpSlope': '2', 'dpIntercept': '2', 'dpR': '4', 'dpR2': '4', 'dpYInt': '2', 'dpRss': '0'});
    stocks = [for (var i = 0; i < 3; i++) blankCells(_stockKeys.length)];
    injections = 2;
    levels = [for (var i = 0; i < 7; i++) _blankLevel()];
  }

  List<String> _blankLevel() => ['1', ...blankCells(_levelInputs - 1 + injections)];

  void _load(Map<String, dynamic> m) {
    _clear();
    for (final k in _textKeys) {
      if (m.containsKey(k)) v[k] = '${m[k]}';
    }
    stocks = [for (final s in m['stocks'] as List) [for (final k in _stockKeys) '${(s as Map)[k] ?? ''}']];
    final lv = m['levels'] as List;
    injections = lv.map((l) => ((l as Map)['areas'] as List).length).reduce((a, b) => a > b ? a : b);
    levels = [
      for (final l in lv) ['${(l as Map)['stockNo']}', '${l['mlTaken']}', '${l['dilutionMl']}', for (final a in l['areas'] as List) '$a'],
    ];
  }

  Map<String, dynamic> _request() => {
        for (final k in _textKeys) k: v[k] ?? '',
        'stocks': [
          for (final s in stocks) {for (final (i, k) in _stockKeys.indexed) k: s[i]},
        ],
        'levels': [
          for (final l in levels) {'stockNo': l[0], 'mlTaken': l[1], 'dilutionMl': l[2], 'areas': l.sublist(_levelInputs)},
        ],
      };

  void _setReps(int n) => setState(() {
        injections = n;
        levels = [for (final l in levels) [...l.take(_levelInputs), ...resized(l.sublist(_levelInputs), n)]];
      });

  Widget _num(String key, String label, {String? unit}) =>
      NumField(label: label, text: v[key] ?? '', unit: unit, onChanged: (t) => setState(() => v[key] = t));

  @override
  Widget build(BuildContext context) {
    final r = linearityAssayDiss(_request());
    final failed = r['ok'] == false;
    final stockRes = failed ? const [] : r['stocks'] as List;
    final levelRes = failed ? const [] : r['levels'] as List;
    return CalcScaffold(
      title: 'Linearity — Assay & Dissolution',
      description: 'Multi-level calibration regression, r, R², % Y-intercept, RSS & plot',
      onExample: () {
        setState(() => _load(linearityAssayExample));
        showToast(context, 'Example data loaded and calculated.');
      },
      onClear: () => setState(_clear),
      onExportPdf: failed ? null : () => exportPdf(context, title: 'Linearity Report - Assay & Dissolution', sections: _pdf(r)),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(
          title: 'Test concentration',
          subtitle: !failed && r['testConc'] != null ? 'Test concentration ${fmt(dbl(r['testConc']), 4)} µg/mL' : 'The sample at 100 % of label claim.',
          child: FieldGrid(children: [
            _num('avgWt', 'Average weight', unit: 'mg'),
            _num('labelClaim', 'Label claim', unit: 'mg'),
            _num('sampleWt', 'Sample weight', unit: 'mg'),
            _num('sampleDil1', 'Made up to', unit: 'mL'),
            _num('sampleMl2', 'mL taken', unit: 'mL'),
            _num('sampleDil2', 'Dilution 2', unit: 'mL'),
          ]),
        ),
        cardGap,
        Section(
          title: 'Analyte',
          subtitle: 'Potency and salt factor apply to every stock.',
          child: FieldGrid(children: [_num('potency', 'Potency', unit: '%'), _num('mwBase', 'MW-I (base)'), _num('mwSalt', 'MW-II (salt)')]),
        ),
        cardGap,
        Section(
          title: 'Stock solutions',
          subtitle: 'Weight made up to, then up to two further dilutions (taken to made up to). Concentrations in µg/mL.',
          child: WideScroll(
            minWidth: 700,
            child: DataGrid(
              indexTitle: 'Stock',
              columns: const [
                GridColumn('Wt', unit: 'mg'),
                GridColumn('Dil 1'),
                GridColumn('mL 2'),
                GridColumn('Dil 2'),
                GridColumn('mL 3'),
                GridColumn('Dil 3'),
                GridColumn('Final', readOnly: true),
              ],
              rows: [
                for (final (i, s) in stocks.indexed) [...s, fmt(dbl(i < stockRes.length ? (stockRes[i] as Map)['finalConc'] : null), 2)],
              ],
              canEditRows: false,
              onChanged: (rows) => setState(() => stocks = inputColumns(rows, _stockKeys.length)),
            ),
          ),
        ),
        cardGap,
        Section(
          title: 'Limits and reporting',
          child: FieldGrid(children: [
            _num('rNlt', 'r NLT'),
            _num('r2Nlt', 'r² NLT'),
            _num('yInterceptNmt', 'Y-intercept NMT', unit: '%'),
            _num('level100Index', '100 % level (no.)'),
            _num('dpSlope', 'Decimals - slope'),
            _num('dpIntercept', 'Decimals - intercept'),
            _num('dpR', 'Decimals - r'),
            _num('dpR2', 'Decimals - r²'),
            _num('dpYInt', 'Decimals - Y-int'),
            _num('dpRss', 'Decimals - RSS'),
          ]),
        ),
        cardGap,
        Section(
          title: 'Linearity levels',
          subtitle: 'Volume of a stock taken and made up to a volume, injected in replicate.',
          trailing: SizedBox(
            width: 150,
            child: DropdownField<int>(label: 'Injections / level', value: injections, items: const [1, 2, 3, 4, 5, 6], onChanged: (n) => _setReps(n ?? 2)),
          ),
          child: WideScroll(
            minWidth: 640 + 90.0 * injections,
            child: DataGrid(
              indexTitle: 'Level',
              columns: [
                const GridColumn('Stock'),
                const GridColumn('Taken', unit: 'mL'),
                const GridColumn('To', unit: 'mL'),
                for (var i = 1; i <= injections; i++) GridColumn('Area $i'),
                const GridColumn('Conc.', readOnly: true, unit: 'µg/mL'),
                const GridColumn('% test', readOnly: true),
              ],
              rows: [
                for (final (i, l) in levels.indexed)
                  [
                    ...l,
                    fmt(dbl(i < levelRes.length ? (levelRes[i] as Map)['conc'] : null), 3),
                    fmt(dbl(i < levelRes.length ? (levelRes[i] as Map)['pctOfTestConc'] : null), 1),
                  ],
              ],
              minRows: 2,
              addLabel: 'Add level',
              onChanged: (rows) => setState(() => levels = inputColumns(rows, _levelInputs + injections)),
            ),
          ),
        ),
      ]),
      result: _ResultPanel(result: r),
    );
  }

  List<PdfSection> _pdf(Map<String, dynamic> r) {
    String s(String key) => r[key] == null ? '-' : '${r[key]}';
    String withStatus(String value, String statusKey) => '$value  ${r[statusKey] ?? ''}'.trim();
    return [
      PdfSection.keyValue('Test concentration', [
        ('Label claim (mg) / average weight (mg)', '${orDash(v['labelClaim'])} / ${orDash(v['avgWt'])}'),
        ('Sample weight (mg)', orDash(v['sampleWt'])),
        ('Test concentration (ug/mL)', fmt(dbl(r['testConc']), 4)),
        ('Potency (%) / salt factor', '${orDash(v['potency'])} / ${fmt(dbl(r['mwFactor']), 4)}'),
      ]),
      PdfSection.table('Stock solutions', ['Stock', 'Conc. 1 (ug/mL)', 'Conc. 2 (ug/mL)', 'Final (ug/mL)'], [
        for (final x in r['stocks'] as List) ['${(x as Map)['stockNo']}', fmt(dbl(x['conc1']), 3), fmt(dbl(x['conc2']), 3), fmt(dbl(x['finalConc']), 3)],
      ]),
      PdfSection.table('Linearity levels', ['Level', 'Stock', 'Conc. (ug/mL)', '% of test', 'Mean area', 'Fitted'], [
        for (final l in r['levels'] as List)
          ['${(l as Map)['levelNo']}', '${l['stockNo'].toInt()}', fmt(dbl(l['conc']), 3), fmt(dbl(l['pctOfTestConc']), 2), fmt(dbl(l['meanArea']), 1), fmt(dbl(l['fitted']), 1)],
      ]),
      PdfSection.keyValue('Regression', [
        ('Levels used', '${r['nLevels']}'),
        ('Slope', s('reportedSlope')),
        ('Intercept', s('reportedIntercept')),
        ('Correlation coefficient (r)', withStatus(s('reportedR'), 'rStatus')),
        ('Coefficient of determination (r2)', withStatus(s('reportedR2'), 'r2Status')),
        ('Y-intercept (% of 100 % response)', withStatus(s('reportedYIntPct'), 'yIntStatus')),
        ('Residual sum of squares', s('reportedRss')),
        ('Range (% of test concentration)', '${fmt(dbl(r['rangeMinPct']), 1)} - ${fmt(dbl(r['rangeMaxPct']), 1)}'),
        ('Overall', s('overallStatus')),
      ]),
    ];
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.result});
  final Map<String, dynamic> result;

  @override
  Widget build(BuildContext context) {
    final r = result;
    if (r['ok'] == false) return Section(title: 'Result', child: InfoBanner('${r['error']}', kind: BannerKind.warning));
    String rep(String k) => (r[k] as String?) ?? '-';
    Widget tile(String l, String v, [String? status]) => SizedBox(width: 170, child: StatTile(label: l, value: v, verdict: verdictOf(status)));
    final used = [
      for (final l in r['levels'] as List)
        if ((l as Map)['conc'] != null && l['meanArea'] != null) (dbl(l['conc'])!, dbl(l['meanArea'])!),
    ];
    final slope = dbl(r['slope'])!, icpt = dbl(r['intercept'])!;
    final xs = used.map((p) => p.$1);
    final x0 = xs.reduce((a, b) => a < b ? a : b), x1 = xs.reduce((a, b) => a > b ? a : b);
    return Section(title: 'Result', children: [
      Wrap(spacing: 10, runSpacing: 10, children: [
        tile('Slope', rep('reportedSlope')),
        tile('Intercept', rep('reportedIntercept')),
        tile('r', rep('reportedR'), r['rStatus'] as String?),
        tile('r²', rep('reportedR2'), r['r2Status'] as String?),
        tile('Y-intercept (% of 100 %)', rep('reportedYIntPct'), r['yIntStatus'] as String?),
        tile('Residual sum of squares', rep('reportedRss')),
      ]),
      const SizedBox(height: 10),
      Text(
        '${r['nLevels']} levels used - range ${fmt(dbl(r['rangeMinPct']), 1)} to ${fmt(dbl(r['rangeMaxPct']), 1)} % of the test concentration'
        ' - 100 % level: no. ${r['level100Used'] ?? '-'}${r['syx'] == null ? '' : ' - S(y/x) ${fmt(dbl(r['syx']), 1)}'}',
        style: const TextStyle(fontSize: 12),
      ),
      if (r['overallStatus'] != null) ...[
        const SizedBox(height: 12),
        InfoBanner(r['overallStatus'] == 'Complies' ? 'Complies' : 'Does not comply', kind: r['overallStatus'] == 'Complies' ? BannerKind.success : BannerKind.error),
      ],
      if (used.length > 1) ...[
        const SizedBox(height: 14),
        XYChart(points: used, line: [(x0, slope * x0 + icpt), (x1, slope * x1 + icpt)], xLabel: 'Concentration (µg/mL)', yLabel: 'Peak area'),
      ],
    ]);
  }
}
