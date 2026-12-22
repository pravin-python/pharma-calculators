/// Statistical Calculator: mean, SD, %RSD, range and a t-based confidence interval of the entered points, plus
/// each bracketing value evaluated together with all the points. Recalculates live via `engines/statistics.dart`.
library;

import 'package:flutter/material.dart';

import '../../engines/statistics.dart';
import '../../ui/ui.dart';
import 'shared_g1/format.dart';
import 'shared_g1/layout.dart';

const List<String> _examplePoints = ['99.1', '100.2', '98.7', '101.0', '99.8', '100.4'];
const List<String> _exampleBkt = ['100.0', '99.5'];
const int _defaultPoints = 5;

class StatisticalCalculatorScreen extends StatefulWidget {
  const StatisticalCalculatorScreen({super.key});

  @override
  State<StatisticalCalculatorScreen> createState() => _StatisticalCalculatorScreenState();
}

class _StatisticalCalculatorScreenState extends State<StatisticalCalculatorScreen> {
  List<String> points = blankCells(_defaultPoints);
  List<String> bkt = [];
  int confidence = defaultConfidence.toInt();

  StatisticsResult get _result =>
      statistics([for (final p in points) parseNum(p)], bkt: [for (final b in bkt) parseNum(b)], confidence: confidence.toDouble());

  void _example() => setState(() {
        points = List.of(_examplePoints);
        bkt = List.of(_exampleBkt);
        confidence = 95;
        showToast(context, 'Example data loaded and calculated.');
      });

  void _clear() => setState(() {
        points = blankCells(_defaultPoints);
        bkt = [];
        confidence = defaultConfidence.toInt();
      });

  String _pct(double? v) => v == null ? '-' : '${fmt(v, 2)} %';

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return CalcScaffold(
      title: 'Statistical Calculator',
      description: 'Mean, SD, %RSD, confidence intervals and outlier tests',
      onExample: _example,
      onClear: _clear,
      onExportPdf: r.ok ? () => exportPdf(context, title: 'Statistical Report', sections: _pdf(r)) : null,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(
          title: 'Data points',
          subtitle: 'Blank entries are ignored.',
          child: _ValueList(label: 'Point', values: points, addLabel: 'Add point', onChanged: (v) => setState(() => points = v)),
        ),
        cardGap,
        Section(
          title: 'Bracketing standards (BKT)',
          subtitle: 'Each BKT is evaluated together with all data points.',
          child: _ValueList(label: 'BKT', values: bkt, addLabel: 'Add bracketing standard', onChanged: (v) => setState(() => bkt = v)),
        ),
        cardGap,
        Section(
          title: 'Settings',
          child: SizedBox(
            width: 240,
            child: DropdownField<int>(
              label: 'Confidence level',
              value: confidence,
              items: supportedConfidence,
              itemLabel: (c) => '$c %',
              onChanged: (v) => setState(() => confidence = v ?? 95),
            ),
          ),
        ),
      ]),
      result: _ResultPanel(result: r, bkt: [for (final b in bkt) parseNum(b)].whereType<double>().toList(), confidence: confidence, pct: _pct),
    );
  }

  List<PdfSection> _pdf(StatisticsResult r) => [
        PdfSection.table('Input data', ['Entry', 'Value'], [
          for (final (i, p) in points.where((p) => parseNum(p) != null).indexed) ['Point ${i + 1}', p],
        ]),
        PdfSection.keyValue('Statistical results', [
          ('Readings (n)', '${r.n}'),
          ('Mean', fmt(r.mean, 4)),
          ('Standard Deviation (SD)', fmt(r.sd, 4)),
          ('% RSD', _pct(r.rsd)),
          ('Min', fmt(r.min, 4)),
          ('Max', fmt(r.max, 4)),
          ('Range', fmt(r.range, 4)),
          ('Confidence Level', '$confidence %'),
          ('Confidence Interval', '+/- ${fmt(r.ci, 4)}'),
          ('Lower Bound', fmt(r.lower, 4)),
          ('Upper Bound', fmt(r.upper, 4)),
        ]),
        if (r.bkt.isNotEmpty)
          PdfSection.table('Bracketing results', ['Bracketing', 'Mean', 'SD', '% RSD'], [
            for (final (i, b) in r.bkt.indexed) ['BKT ${i + 1} + all points', fmt(b.mean, 4), fmt(b.sd, 4), _pct(b.rsd)],
          ]),
      ];
}

/// A growable list of numeric inputs ("Point 1", "Point 2", ...) with a remove button per entry.
class _ValueList extends StatelessWidget {
  const _ValueList({required this.label, required this.values, required this.addLabel, required this.onChanged});
  final String label;
  final List<String> values;
  final String addLabel;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FieldGrid(children: [
          for (final (i, v) in values.indexed)
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: NumField(
                  key: ValueKey('$label-$i'),
                  label: '$label ${i + 1}',
                  text: v,
                  onChanged: (x) => onChanged([...values]..[i] = x),
                ),
              ),
              IconButton(
                tooltip: 'Remove $label ${i + 1}',
                icon: const Icon(Icons.close, size: 16),
                onPressed: () => onChanged([...values]..removeAt(i)),
              ),
            ]),
        ]),
        TextButton.icon(onPressed: () => onChanged([...values, '']), icon: const Icon(Icons.add, size: 16), label: Text(addLabel)),
      ]);
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.result, required this.bkt, required this.confidence, required this.pct});
  final StatisticsResult result;
  final List<double> bkt;
  final int confidence;
  final String Function(double?) pct;

  @override
  Widget build(BuildContext context) {
    final r = result;
    if (!r.ok) return Section(title: 'Results', child: InfoBanner(r.message ?? msgNoPoints));
    Widget tile(String l, String v) => SizedBox(width: 170, child: StatTile(label: l, value: v));
    return Section(title: 'Results', children: [
      Wrap(spacing: 10, runSpacing: 10, children: [
        tile('Mean (average)', fmt(r.mean, 4)),
        tile('Standard deviation (SD)', fmt(r.sd, 4)),
        tile('% RSD', pct(r.rsd)),
        tile('n', '${r.n}'),
        tile('Minimum', fmt(r.min, 4)),
        tile('Maximum', fmt(r.max, 4)),
        tile('Range', fmt(r.range, 4)),
        tile('Confidence interval (+/- $confidence %)', fmt(r.ci, 4)),
        tile('Lower bound', fmt(r.lower, 4)),
        tile('Upper bound', fmt(r.upper, 4)),
      ]),
      if (r.bkt.isNotEmpty) ...[
        const SizedBox(height: 16),
        const Text('Bracketing results', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        ResultTable(
          headers: const ['BKT', 'Value', 'Mean', 'SD', '% RSD'],
          rows: [
            for (final (i, b) in r.bkt.indexed) ['BKT ${i + 1}', fmt(i < bkt.length ? bkt[i] : null, 4), fmt(b.mean, 4), fmt(b.sd, 4), pct(b.rsd)],
          ],
        ),
      ],
    ]);
  }
}
