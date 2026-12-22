/// Filter Compatibility - Dissolution: six dissolution vessels read centrifuged and through three filters; each
/// filter passes when the difference of the means (and, when set, every vessel's difference) is within the limit.
/// Engine: computeFilterDissolution.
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

class FilterCompatibilityDissolution extends StatefulWidget {
  const FilterCompatibilityDissolution({super.key});

  @override
  State<FilterCompatibilityDissolution> createState() => _State();
}

class _State extends State<FilterCompatibilityDissolution> {
  final Wire wire = Wire(filterDissolutionExample(), keep: const {'name', 'mwBase', 'mwSalt', 'diffMode', 'meanDiffLimit', 'indDiffLimit', 'dpDiff'});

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

  static const _filterHeads = ['Filter', 'Discard (mL)', 'Mean %', '%RSD', 'Diff of means', 'Max |ind diff|', 'Status'];

  List<String> _filterRow(Map<String, dynamic> f) =>
      [sx(f['name']), sx(f['discardMl']), fx(f.dbl('meanDissolved'), 2), fx(f.dbl('rsd'), 2), sx(f['reportedDiff']), fx(f.dbl('maxAbsIndDiff'), 2), sx(f['status'])];

  Future<void> _export(Map<String, dynamic> r) => exportPdf(context, title: 'Filter Compatibility - Dissolution Report', sections: [
        ...StdSummary(r).pdf(),
        PdfSection.keyValue('Centrifuged reference', [('Mean dissolved %', fx(r.dbl('centMeanDissolved'), 2)), ('%RSD', fx(r.dbl('centRsd'), 2))]),
        PdfSection.table('Filters', _filterHeads, [for (final f in r.rows('filters')) _filterRow(f)]),
        PdfSection.keyValue('Conclusion', [('Overall', sx(r['overallStatus'])), ('Conclusion', sx(r['conclusion']))]),
      ]);

  @override
  Widget build(BuildContext context) {
    final r = computeFilterDissolution(wire.data);
    final nFilters = wire.list('filters').length;
    return CalcScaffold(
      title: 'Filter Compatibility - Dissolution',
      description: 'Six dissolution samples across centrifuged reference & 3 filters',
      onExample: _example,
      onClear: wire.clear,
      onExportPdf: () => _export(r),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(title: 'Test conditions', children: [
          FieldWrap([
            WField(wire, 'labelClaim', 'Label claim', unit: 'mg'),
            WField(wire, 'mediaVol', 'Media volume', unit: 'mL'),
            WField(wire, 'sampleMl2', 'Sample - taken', unit: 'mL'),
            WField(wire, 'sampleDil2', 'Sample - to', unit: 'mL'),
            WChoice(wire, 'diffMode', 'Difference mode', const ['relative', 'absolute'], labels: const {'relative': 'Relative (% of centrifuged)', 'absolute': 'Absolute (% points)'}),
            WField(wire, 'meanDiffLimit', 'Mean difference limit', unit: '%'),
            WField(wire, 'indDiffLimit', 'Individual limit (optional)', unit: '%'),
            WField(wire, 'dpDiff', 'Decimals - difference'),
          ], width: 200),
        ]),
        gap,
        StdPrepSection(wire),
        gap,
        Section(title: 'Filters', subtitle: 'Name and the volume discarded for each filter.', children: [
          WTable(wire, 'filters', const [WColumn('name', 'Name', width: 170, numeric: false), WColumn('discardMl', 'Discard (mL)')]),
        ]),
        gap,
        Section(title: 'Dissolution samples', subtitle: 'Peak area of each vessel: centrifuged, then each filter in the order above.', children: [
          WTable(wire, 'samples', [
            const WColumn('centArea', 'Centrifuged'),
            for (var j = 0; j < nFilters; j++) WColumn('filterAreas.$j', _filterName(j), width: 120),
          ], growable: true, addLabel: 'Add vessel'),
        ]),
      ]),
      result: _results(r, nFilters),
    );
  }

  Widget _results(Map<String, dynamic> r, int nFilters) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(title: 'Standard', child: StdSummary(r)),
        gap,
        Section(
          title: 'Dissolved %',
          subtitle: 'Dilution factor ${fx(r.dbl('dilFactor'), 3)}. Brackets: difference from the centrifuged vessel.',
          child: ResultTable(
            headers: ['Vessel', 'Centrifuged', for (var j = 0; j < nFilters; j++) _filterName(j)],
            rows: [
              for (final (i, s) in r.rows('samples').indexed)
                ['${i + 1}', fx(s.dbl('centDissolved'), 2), for (final (j, d) in s.nums('filterDissolved').indexed) '${fx(d, 2)} (${fx(s.nums('filterDiff')[j], 2)})'],
            ],
          ),
        ),
        gap,
        Section(title: 'Filter comparison', children: [
          ResultTable(headers: _filterHeads, rows: [for (final f in r.rows('filters')) _filterRow(f)]),
          const SizedBox(height: 8),
          Text('Centrifuged mean ${fx(r.dbl('centMeanDissolved'), 2)} % (RSD ${fx(r.dbl('centRsd'), 2)})'),
          const SizedBox(height: 12),
          ConclusionView(r),
        ]),
      ]);
}
