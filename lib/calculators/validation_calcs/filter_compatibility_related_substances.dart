/// Filter Compatibility - Related Substances: impurity % of a centrifuged sample against the same sample through
/// three filters. A filter passes when no impurity differs by more than the limit, the total differs by no more than
/// the total limit and no new peak appears. Engine: computeFilterRs.
library;

import 'package:flutter/material.dart';

import '../../engines/filter_compat.dart';
import '../../ui/ui.dart';
import 'shared_g2/examples.dart';
import 'shared_g2/format.dart';
import 'shared_g2/result_widgets.dart';
import 'shared_g2/std_prep.dart';
import 'shared_g2/wire.dart';
import 'shared_g2/wire_widgets.dart';

class FilterCompatibilityRelatedSubstances extends StatefulWidget {
  const FilterCompatibilityRelatedSubstances({super.key});

  @override
  State<FilterCompatibilityRelatedSubstances> createState() => _State();
}

class _State extends State<FilterCompatibilityRelatedSubstances> {
  final Wire wire = Wire(filterRsExample(),
      keep: const {'name', 'rrt', 'rf', 'loqPct', 'mwBase', 'mwSalt', 'productType', 'factorType', 'impDiffLimit', 'totalDiffLimit', 'dpDiff'});

  static const _filterHeads = ['Filter', 'Discard (mL)', 'Total %', 'Total diff', 'Max imp diff', 'New peaks', 'Status'];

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

  String _filterName(int j) {
    final n = wire.text('filters.$j.name');
    return n.isEmpty ? 'Filter ${j + 1}' : n;
  }

  void _example() {
    wire.loadExample();
    showToast(context, 'Example data loaded and calculated.');
  }

  /// BQL / ND tags or the value.
  String _cell(String? tag, double? v) => tag == 'VAL' && v != null ? v.toStringAsFixed(4) : (tag == null || tag.isEmpty ? '-' : tag);

  List<String> _filterRow(Map<String, dynamic> f) =>
      [sx(f['name']), sx(f['discardMl']), fx(f.dbl('totalImp'), 3), fx(f.dbl('totalDiff'), 3), sx(f['reportedMaxDiff']), '${f['newPeaks']}', sx(f['status'])];

  List<List<String>> _impurityRows(Map<String, dynamic> r, {required bool withDiff}) => [
        for (final row in r.rows('rows'))
          [
            sx(row['name']),
            _cell(row.str('centTag'), row.dbl('centPct')),
            for (final f in row.rows('filters'))
              '${_cell(f.str('tag'), f.dbl('pct'))}${withDiff ? (f['diffTag'] == 'VAL' ? ' (${fx(f.dbl('absDiff'), 3)})' : (f['diffTag'] == 'New peak' ? ' - new peak' : '')) : ''}',
          ],
      ];

  Future<void> _export(Map<String, dynamic> r) {
    final heads = ['Impurity', 'Centrifuged', for (var j = 0; j < wire.list('filters').length; j++) _filterName(j)];
    return exportPdf(context, title: 'Filter Compatibility - Related Substances Report', sections: [
      ...StdSummary(r, concUnit: 'ug/mL').pdf(),
      PdfSection.keyValue('Sample', [('Sample concentration (ug/mL)', fx(r.dbl('sampleConc'), 2)), ('Centrifuged total %', fx(r.dbl('centTotal'), 3))]),
      PdfSection.table('Impurities (% w/w)', heads, _impurityRows(r, withDiff: false)),
      PdfSection.table('Filters', _filterHeads, [for (final f in r.rows('filters')) _filterRow(f)]),
      PdfSection.keyValue('Conclusion', [('Overall', sx(r['overallStatus'])), ('Conclusion', sx(r['conclusion']))]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final r = computeFilterRs(wire.data);
    final nFilters = wire.list('filters').length;
    final formulation = wire.text('productType') == 'Formulation';
    final cfLabel = wire.text('factorType') == 'CF' ? 'CF' : 'RRF';
    return CalcScaffold(
      title: 'Filter Compatibility - Related Substances',
      description: 'Impurity % diff, total diff and new-peak detection across filters',
      onExample: _example,
      onClear: wire.clear,
      onExportPdf: () => _export(r),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(title: 'Product and limits', children: [
          FieldWrap([
            WChoice(wire, 'productType', 'Product', const ['API', 'Formulation']),
            WChoice(wire, 'factorType', 'Factor', const ['RRF', 'CF'], labels: const {'RRF': 'RRF (divide)', 'CF': 'CF (multiply)'}),
            WField(wire, 'impDiffLimit', 'Impurity diff limit', unit: '% w/w'),
            WField(wire, 'totalDiffLimit', 'Total diff limit (optional)', unit: '% w/w'),
            WField(wire, 'dpDiff', 'Decimals - difference'),
            if (formulation) ...[
              WField(wire, 'avgWt', 'Average weight', unit: 'mg'),
              WField(wire, 'labelClaim', 'Label claim', unit: 'mg'),
            ],
          ], width: 200),
        ]),
        gap,
        StdPrepSection(wire),
        gap,
        Section(title: 'Sample preparation', subtitle: 'Sample weight made up to dilution 1, then an optional dilution.', children: [
          FieldWrap([
            WField(wire, 'sampleWt', 'Sample weight', unit: 'mg'),
            WField(wire, 'sampleDil1', 'Made up to', unit: 'mL'),
            WField(wire, 'sampleMl2', 'Dilution - taken', unit: 'mL'),
            WField(wire, 'sampleDil2', 'Dilution - to', unit: 'mL'),
          ]),
        ]),
        gap,
        Section(title: 'Filters', children: [
          WTable(wire, 'filters', const [WColumn('name', 'Name', width: 170, numeric: false), WColumn('discardMl', 'Discard (mL)')]),
        ]),
        gap,
        Section(title: 'Impurity peak areas', subtitle: 'Centrifuged sample, then each filter in the order above. Leave blank when the peak is not seen.', children: [
          WTable(wire, 'impurities', [
            const WColumn('name', 'Name', width: 140, numeric: false),
            const WColumn('rrt', 'RRT', width: 80),
            WColumn('rf', cfLabel, width: 80),
            const WColumn('loqPct', 'LOQ %', width: 90),
            const WColumn('centArea', 'Centrifuged'),
            for (var j = 0; j < nFilters; j++) WColumn('filterAreas.$j', _filterName(j), width: 120),
          ], growable: true, addLabel: 'Add impurity', keepKeys: const {'rf', 'loqPct'}),
        ]),
      ]),
      result: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(title: 'Standard', child: StdSummary(r, concUnit: 'ug/mL')),
        gap,
        Section(
          title: 'Impurities',
          subtitle: 'Sample concentration ${fx(r.dbl('sampleConc'), 2)} ug/mL. BQL: below LOQ; ND: not detected. Brackets: |difference| from centrifuged.',
          child: ResultTable(headers: ['Impurity', 'Centrifuged', for (var j = 0; j < nFilters; j++) _filterName(j)], rows: _impurityRows(r, withDiff: true)),
        ),
        gap,
        Section(title: 'Filter comparison', children: [
          ResultTable(headers: _filterHeads, rows: [for (final f in r.rows('filters')) _filterRow(f)]),
          const SizedBox(height: 8),
          Text('Centrifuged total ${fx(r.dbl('centTotal'), 3)} %'),
          const SizedBox(height: 12),
          ConclusionView(r),
        ]),
      ]),
    );
  }
}
