/// Filter Compatibility - Assay: three filters x two discard volumes against a centrifuged reference. Each
/// filtered sample's mean area is compared with the centrifuged mean (% difference) and judged against the limit;
/// the conclusion names the filters (and discard volumes) that are suitable.
library;

import 'package:flutter/material.dart';

import '../../engines/filter_compat.dart';
import '../../ui/ui.dart';
import 'shared_g1/format.dart';
import 'shared_g1/layout.dart';
import 'shared_g1/std_prep_form.dart';

/// The captured LabQuants example, as the engine request.
const Map<String, dynamic> filterCompatAssayExample = {
  'avgWt': '100',
  'labelClaim': '2.5',
  'potency': '99.6',
  'mwBase': '1',
  'mwSalt': '1',
  'stdWt': '25.12',
  'stdDil1': '50',
  'stdMl2': '5',
  'stdDil2': '50',
  'stdAreas': ['1252552', '1254751', '1258010', '1255681', '1252995', '1251106'],
  'bktAreas': ['1254268', '1248638'],
  'sampleWt': '1018.6',
  'sampleDil1': '250',
  'sampleMl2': '5',
  'sampleDil2': '10',
  'centArea1': '1272184',
  'centArea2': '1270631',
  'filters': [
    {
      'name': 'PVDF 0.45 µm',
      'discards': [
        {'discardMl': '2', 'area1': '1265647', 'area2': '1265458'},
        {'discardMl': '5', 'area1': '1269782', 'area2': '1269457'},
      ],
    },
    {
      'name': 'Nylon 0.45 µm',
      'discards': [
        {'discardMl': '2', 'area1': '1237685', 'area2': '1237393'},
        {'discardMl': '5', 'area1': '1256290', 'area2': '1256286'},
      ],
    },
    {
      'name': 'PTFE 0.45 µm',
      'discards': [
        {'discardMl': '2', 'area1': '1266647', 'area2': '1267289'},
        {'discardMl': '5', 'area1': '1273546', 'area2': '1272950'},
      ],
    },
  ],
  'diffLimit': '2.0',
  'dpDiff': '2',
};

const int _discardCols = 3; // discard volume, area 1, area 2
const int _filterCount = 3;

class _FilterForm {
  _FilterForm() : discards = [for (var i = 0; i < 2; i++) blankCells(_discardCols)];
  String name = '';
  List<List<String>> discards;
}

class FilterCompatibilityAssayScreen extends StatefulWidget {
  const FilterCompatibilityAssayScreen({super.key});

  @override
  State<FilterCompatibilityAssayScreen> createState() => _FilterCompatibilityAssayScreenState();
}

class _FilterCompatibilityAssayScreenState extends State<FilterCompatibilityAssayScreen> {
  final StdPrepForm std = StdPrepForm();
  String avgWt = '', labelClaim = '', sampleWt = '', sampleDil1 = '', sampleMl2 = '', sampleDil2 = '';
  String centArea1 = '', centArea2 = '', diffLimit = '', dpDiff = '2';
  List<_FilterForm> filters = [for (var i = 0; i < _filterCount; i++) _FilterForm()];

  void _clear() {
    std.load({});
    avgWt = labelClaim = sampleWt = sampleDil1 = sampleMl2 = sampleDil2 = centArea1 = centArea2 = diffLimit = '';
    dpDiff = '2';
    filters = [for (var i = 0; i < _filterCount; i++) _FilterForm()];
  }

  void _load(Map<String, dynamic> m) {
    _clear();
    std.load(m);
    String s(String k) => '${m[k] ?? ''}';
    avgWt = s('avgWt');
    labelClaim = s('labelClaim');
    sampleWt = s('sampleWt');
    sampleDil1 = s('sampleDil1');
    sampleMl2 = s('sampleMl2');
    sampleDil2 = s('sampleDil2');
    centArea1 = s('centArea1');
    centArea2 = s('centArea2');
    diffLimit = s('diffLimit');
    dpDiff = s('dpDiff');
    filters = [
      for (final f in m['filters'] as List)
        _FilterForm()
          ..name = '${(f as Map)['name']}'
          ..discards = [for (final d in f['discards'] as List) ['${(d as Map)['discardMl']}', '${d['area1']}', '${d['area2']}']],
    ];
  }

  Map<String, dynamic> _request() => {
        ...std.toMap(),
        'avgWt': avgWt,
        'labelClaim': labelClaim,
        'sampleWt': sampleWt,
        'sampleDil1': sampleDil1,
        'sampleMl2': sampleMl2,
        'sampleDil2': sampleDil2,
        'centArea1': centArea1,
        'centArea2': centArea2,
        'diffLimit': diffLimit,
        'dpDiff': dpDiff,
        'filters': [
          for (final f in filters)
            {
              'name': f.name,
              'discards': [for (final d in f.discards) {'discardMl': d[0], 'area1': d[1], 'area2': d[2]}],
            },
        ],
      };

  Widget _num(String label, String text, ValueChanged<String> set, {String? unit}) =>
      NumField(label: label, text: text, unit: unit, onChanged: (v) => setState(() => set(v)));

  @override
  Widget build(BuildContext context) {
    final r = computeFilterAssay(_request());
    final filterRes = [for (final f in r['filters'] as List) (f as Map).cast<String, dynamic>()];
    return CalcScaffold(
      title: 'Filter Compatibility — Assay',
      description: 'Three filters × two discard volumes vs centrifuged reference',
      onExample: () {
        setState(() => _load(filterCompatAssayExample));
        showToast(context, 'Example data loaded and calculated.');
      },
      onClear: () => setState(_clear),
      onExportPdf: r['overallStatus'] == null ? null : () => exportPdf(context, title: 'Filter Compatibility - Assay Report', sections: _pdf(r, filterRes)),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(
          title: 'Product',
          child: FieldGrid(columns: 4, children: [
            _num('Average weight', avgWt, (v) => avgWt = v, unit: 'mg'),
            _num('Label claim', labelClaim, (v) => labelClaim = v, unit: 'mg'),
            _num('Difference limit', diffLimit, (v) => diffLimit = v, unit: '%'),
            _num('Decimals - difference', dpDiff, (v) => dpDiff = v),
          ]),
        ),
        cardGap,
        StdPrepSection(form: std, result: r, onChanged: () => setState(() {}), title: 'Standard preparation', weightLabel: 'Weight'),
        cardGap,
        Section(
          title: 'Sample preparation',
          subtitle: 'Sample weight made up to dilution-1, then an optional dilution.',
          child: FieldGrid(columns: 4, children: [
            _num('Sample weight', sampleWt, (v) => sampleWt = v, unit: 'mg'),
            _num('Made up to', sampleDil1, (v) => sampleDil1 = v, unit: 'mL'),
            _num('Dilution - taken', sampleMl2, (v) => sampleMl2 = v, unit: 'mL'),
            _num('Dilution - to', sampleDil2, (v) => sampleDil2 = v, unit: 'mL'),
          ]),
        ),
        cardGap,
        Section(
          title: 'Centrifuged reference',
          subtitle: 'Peak areas of the centrifuged sample.',
          child: FieldGrid(columns: 2, children: [
            _num('Area 1', centArea1, (v) => centArea1 = v),
            _num('Area 2', centArea2, (v) => centArea2 = v),
          ]),
        ),
        for (final (i, f) in filters.indexed) ...[
          cardGap,
          _filterCard(i, f, i < filterRes.length ? filterRes[i] : null),
        ],
      ]),
      result: _resultPanel(r, filterRes),
    );
  }

  Widget _filterCard(int i, _FilterForm f, Map<String, dynamic>? res) {
    final computed = [for (final d in (res?['discards'] as List? ?? const [])) (d as Map).cast<String, dynamic>()];
    return Section(
      title: 'Filter ${i + 1}',
      children: [
        SizedBox(width: 280, child: LabeledField(label: 'Name', value: f.name, onChanged: (v) => setState(() => f.name = v))),
        const SizedBox(height: 12),
        WideScroll(
          minWidth: 640,
          child: DataGrid(
            indexTitle: 'Set',
            columns: const [
              GridColumn('Discard', unit: 'mL'),
              GridColumn('Area 1'),
              GridColumn('Area 2'),
              GridColumn('Mean area', readOnly: true),
              GridColumn('Assay %', readOnly: true),
              GridColumn('Diff %', readOnly: true),
            ],
            rows: [
              for (final (k, d) in f.discards.indexed)
                [
                  ...d,
                  fmt(dbl(k < computed.length ? computed[k]['meanArea'] : null), 1),
                  fmt(dbl(k < computed.length ? computed[k]['assayPct'] : null), 2),
                  k < computed.length ? orDash(computed[k]['reportedDiff'] as String?) : '-',
                ],
            ],
            minRows: 1,
            addLabel: 'Add discard volume',
            onChanged: (rows) => setState(() => f.discards = inputColumns(rows, _discardCols)),
          ),
        ),
      ],
    );
  }

  static const _comparisonHeaders = ['Filter', 'Discard (mL)', 'Mean area', 'Assay %', 'Diff %', 'Status'];

  /// One row per filter / discard volume of the comparison table (screen and PDF).
  static List<List<String>> _comparisonRows(List<Map<String, dynamic>> filterRes) => [
        for (final f in filterRes)
          for (final d in (f['discards'] as List).cast<Map>())
            [orDash('${f['name'] ?? ''}'), orDash('${d['discardMl'] ?? ''}'), fmt(dbl(d['meanArea']), 1), fmt(dbl(d['assayPct']), 2), orDash(d['reportedDiff'] as String?), orDash(d['status'] as String?)],
      ];

  Widget _resultPanel(Map<String, dynamic> r, List<Map<String, dynamic>> filterRes) {
    final rows = _comparisonRows(filterRes);
    final overall = r['overallStatus'] as String?;
    return Section(title: 'Filter comparison', subtitle: 'Difference is the filtered area as % above or below the centrifuged area.', children: [
      Wrap(spacing: 10, runSpacing: 10, children: [
        SizedBox(width: 170, child: StatTile(label: 'Sample conc.', value: fmt(dbl(r['sampleConc']), 4), unit: 'mg/mL')),
        SizedBox(width: 170, child: StatTile(label: 'Centrifuged mean area', value: fmt(dbl(r['centMeanArea']), 1))),
        SizedBox(width: 170, child: StatTile(label: 'Centrifuged assay %', value: fmt(dbl(r['centAssayPct']), 2))),
      ]),
      const SizedBox(height: 14),
      ResultTable(headers: _comparisonHeaders, rows: rows),
      const SizedBox(height: 14),
      if (overall == null)
        const InfoBanner('Enter the limit and the areas to see the conclusion.')
      else
        InfoBanner('${r['conclusion']}', kind: overall == 'Complies' ? BannerKind.success : BannerKind.error),
    ]);
  }

  List<PdfSection> _pdf(Map<String, dynamic> r, List<Map<String, dynamic>> filterRes) => [
        ...std.pdfSections(r),
        PdfSection.keyValue('Centrifuged reference', [('Mean area', fmt(dbl(r['centMeanArea']), 1)), ('Assay %', fmt(dbl(r['centAssayPct']), 2))]),
        PdfSection.table('Filters', _comparisonHeaders, _comparisonRows(filterRes)),
        PdfSection.keyValue('Conclusion', [('Overall', orDash(r['overallStatus'] as String?)), ('Conclusion', orDash(r['conclusion'] as String?))]),
      ];
}
