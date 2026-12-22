/// HPLC Gradient Calculator: composition and flow at a time point, and the mobile-phase volumes a run sequence
/// needs. Live results from `engines/gradient.dart`.
library;

import 'package:flutter/material.dart';

import '../../engines/gradient.dart';
import '../../ui/ui.dart';
import '../common/format.dart';

/// One editable row of the gradient program (all text, curve as enum).
class GradientRowInput {
  GradientRowInput({this.t = '', this.f = '', this.a = '', this.b = '', this.curve = GradientCurve.na});
  String t, f, a, b;
  GradientCurve curve;

  GradientRow toEngine() => GradientRow(t: parseNum(t), f: parseNum(f), a: parseNum(a), b: parseNum(b), curve: curve);
}

GradientRowInput _row(num t, num f, num a, num b, GradientCurve c) =>
    GradientRowInput(t: txt(t), f: txt(f), a: txt(a), b: txt(b), curve: c);

List<GradientRowInput> exampleGradientRows() => [
      _row(0, 1, 95, 5, GradientCurve.na),
      _row(2, 1, 95, 5, GradientCurve.linear),
      _row(8, 1, 50, 50, GradientCurve.linear),
      _row(12, 1, 10, 90, GradientCurve.linear),
      _row(14, 1, 10, 90, GradientCurve.linear),
      _row(16, 1, 95, 5, GradientCurve.linear),
      _row(20, 1, 95, 5, GradientCurve.linear),
    ];

List<GradientRowInput> _blankRows() => [GradientRowInput(), GradientRowInput(curve: GradientCurve.linear)];

/// The other side of A + B = 100, as typed text.
String _complement(String v) {
  final n = parseNum(v);
  return n == null ? '' : txt(double.parse((100 - n.clamp(0, 100)).toStringAsFixed(4)));
}

String _curveName(GradientCurve c) => switch (c) { GradientCurve.na => 'NA', GradientCurve.linear => 'Linear', GradientCurve.isocratic => 'Isocratic' };

class HplcGradientScreen extends StatefulWidget {
  const HplcGradientScreen({super.key});
  @override
  State<HplcGradientScreen> createState() => _HplcGradientScreenState();
}

class _HplcGradientScreenState extends State<HplcGradientScreen> {
  String nameA = '', nameB = '', queryTime = '', runTime = '', runs = '';
  List<GradientRowInput> rows = _blankRows();

  String get _a => nameA.trim().isEmpty ? 'A' : nameA.trim();
  String get _b => nameB.trim().isEmpty ? 'B' : nameB.trim();
  List<GradientRow> get _engineRows => [for (final r in rows) r.toEngine()];

  Object? get _at => queryTime.trim().isEmpty ? null : gradientAt(_engineRows, parseNum(queryTime));
  Object? get _plan => runTime.trim().isEmpty && runs.trim().isEmpty ? null : gradientVolumes(_engineRows, parseNum(runTime), parseNum(runs));

  void _example() => setState(() {
        rows = exampleGradientRows();
        queryTime = '8';
        runTime = '20';
        runs = '15';
      });

  void _clear() => setState(() {
        nameA = nameB = queryTime = runTime = runs = '';
        rows = _blankRows();
      });

  void _export() {
    final plan = _plan;
    if (plan is! VolumeResult) {
      showToast(context, 'Enter a run time and number of runs to export.');
      return;
    }
    final at = _at;
    exportPdf(context, title: 'HPLC Gradient Report', sections: [
      PdfSection.table('Gradient program', ['Time (min)', 'Flow (mL/min)', '% $_a', '% $_b', 'Curve'],
          [for (final r in rows) [r.t, r.f, r.a, r.b, _curveName(r.curve)]]),
      if (at is RatioResult)
        PdfSection.keyValue('Composition at $queryTime min', [('% $_a', fmt(at.a)), ('% $_b', fmt(at.b)), ('Flow (mL/min)', fmt(at.flow, 3))]),
      PdfSection.table('Volume analysis ($runs runs)', ['', 'Per run (mL)', 'Total (mL)'], [
        ['Mobile phase $_a', fmt(plan.volA), fmt(plan.totalA)],
        ['Mobile phase $_b', fmt(plan.volB), fmt(plan.totalB)],
        ['Grand total', fmt(plan.total), fmt(plan.grandTotal)],
      ]),
      PdfSection.keyValue('Planning', [
        ('Average flow (mL/min)', fmt(plan.avgFlow, 3)),
        ('Runs from 1 L of $_a', '${plan.runsWith1LA}'),
        ('$_b needed for those runs (mL)', fmt(plan.volBFor1LA, 1)),
        ('Total run time (min)', '${plan.totalRunMins}'),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return CalcScaffold(
      title: 'HPLC Gradient Calculator',
      description: 'Mobile phase volumes needed for a gradient run sequence',
      onExample: _example,
      onClear: _clear,
      onExportPdf: _export,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(title: 'Mobile phases', child: Row(children: [
          Expanded(child: LabeledField(label: 'Mobile phase A', value: nameA, hint: 'A', onChanged: (v) => setState(() => nameA = v))),
          const SizedBox(width: 16),
          Expanded(child: LabeledField(label: 'Mobile phase B', value: nameB, hint: 'B', onChanged: (v) => setState(() => nameB = v))),
        ])),
        const SizedBox(height: 16),
        Section(
          title: 'Gradient program',
          subtitle: '%A + %B = 100 - rows are used in time order',
          child: _ProgramTable(
            rows: rows, nameA: _a, nameB: _b,
            onChanged: (r) => setState(() => rows = r),
          ),
        ),
        const SizedBox(height: 16),
        Section(title: 'Composition at a time point', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 200, child: NumField(label: 'Time', unit: 'min', text: queryTime, onChanged: (v) => setState(() => queryTime = v))),
          const SizedBox(height: 12),
          _atResult(),
        ])),
        const SizedBox(height: 16),
        Section(title: 'Run plan', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: NumField(label: 'Run time per injection', unit: 'min', text: runTime, onChanged: (v) => setState(() => runTime = v))),
            const SizedBox(width: 16),
            Expanded(child: NumField(label: 'Number of runs', text: runs, onChanged: (v) => setState(() => runs = v))),
          ]),
          if (_plan case final GradientFailure f) Padding(padding: const EdgeInsets.only(top: 12), child: InfoBanner(f.message, kind: BannerKind.error)),
        ])),
      ]),
      result: _planResult(),
    );
  }

  Widget _atResult() => switch (_at) {
        final RatioResult r => Row(children: [
            Expanded(child: StatTile(label: '% $_a', value: fmt(r.a), unit: '%')),
            const SizedBox(width: 8),
            Expanded(child: StatTile(label: '% $_b', value: fmt(r.b), unit: '%')),
            const SizedBox(width: 8),
            Expanded(child: StatTile(label: 'Flow', value: fmt(r.flow, 3), unit: 'mL/min')),
          ]),
        final GradientFailure f => InfoBanner(f.message, kind: BannerKind.error),
        _ => const SizedBox.shrink(),
      };

  Widget? _planResult() {
    final plan = _plan;
    if (plan is! VolumeResult) return null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Section(title: 'Mobile phase required ($runs run${runs.trim() == '1' ? '' : 's'})', padding: EdgeInsets.zero, child: ResultTable(
        headers: const ['', 'Per run', 'Total'],
        boldLastRow: true,
        rows: [
          ['Mobile phase $_a', '${fmt(plan.volA)} mL', '${fmt(plan.totalA)} mL'],
          ['Mobile phase $_b', '${fmt(plan.volB)} mL', '${fmt(plan.totalB)} mL'],
          ['Grand total', '${fmt(plan.total)} mL', '${fmt(plan.grandTotal)} mL'],
        ],
      )),
      const SizedBox(height: 12),
      Section(title: 'Planning', child: KeyValueList([
        KV('Average flow', fmt(plan.avgFlow, 3), unit: 'mL/min'),
        KV('Runs from 1 L of $_a', '${plan.runsWith1LA}'),
        KV('$_b needed for those runs', fmt(plan.volBFor1LA, 1), unit: 'mL'),
        KV('Total run time', fmt(plan.totalRunMins / 60, 1), unit: 'h'),
      ])),
    ]);
  }
}

/// Editable gradient program: time, flow, %A, %B (kept complementary) and curve per row.
class _ProgramTable extends StatelessWidget {
  const _ProgramTable({required this.rows, required this.nameA, required this.nameB, required this.onChanged});
  final List<GradientRowInput> rows;
  final String nameA, nameB;
  final ValueChanged<List<GradientRowInput>> onChanged;

  void _edit(int i, void Function(GradientRowInput) f) {
    f(rows[i]);
    onChanged(List.of(rows));
  }

  void _add() {
    final last = rows.isEmpty ? null : rows.last;
    final t = last == null ? 0 : (parseNum(last.t) ?? 0) + 1;
    onChanged([...rows, GradientRowInput(t: txt(t), f: last?.f ?? '1', a: last?.a ?? '50', b: last?.b ?? '50', curve: GradientCurve.linear)]);
  }

  void _sort() {
    final s = List.of(rows)..sort((x, y) => (parseNum(x.t) ?? 0).compareTo(parseNum(y.t) ?? 0));
    onChanged(s);
  }

  @override
  Widget build(BuildContext context) {
    Widget head(String t, {int flex = 1}) => Expanded(flex: flex, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5))));
    Widget cell(int i, String v, ValueChanged<String> on, String key) =>
        Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: GridTextCell(key: ValueKey('g-$i-$key'), value: v, onChanged: on)));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        head('Time (min)'), head('Flow (mL/min)'), head('% $nameA'), head('% $nameB'), head('Curve', flex: 2), const SizedBox(width: 40),
      ]),
      for (var i = 0; i < rows.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            cell(i, rows[i].t, (v) => _edit(i, (r) => r.t = v), 't'),
            cell(i, rows[i].f, (v) => _edit(i, (r) => r.f = v), 'f'),
            cell(i, rows[i].a, (v) => _edit(i, (r) {
                  r.a = v;
                  r.b = _complement(v);
                }), 'a'),
            cell(i, rows[i].b, (v) => _edit(i, (r) {
                  r.b = v;
                  r.a = _complement(v);
                }), 'b'),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: DropdownButtonFormField<GradientCurve>(
                  key: ValueKey('g-$i-curve-${rows[i].curve.name}'),
                  initialValue: rows[i].curve,
                  isExpanded: true,
                  items: [for (final c in GradientCurve.values) DropdownMenuItem(value: c, child: Text(_curveName(c)))],
                  onChanged: (c) => _edit(i, (r) => r.curve = c ?? r.curve),
                ),
              ),
            ),
            SizedBox(width: 40, child: IconButton(tooltip: 'Remove row', icon: const Icon(Icons.close, size: 16), onPressed: rows.length <= 2 ? null : () => onChanged(List.of(rows)..removeAt(i)))),
          ]),
        ),
      Row(children: [
        TextButton.icon(onPressed: _add, icon: const Icon(Icons.add, size: 16), label: const Text('Add row')),
        TextButton.icon(onPressed: _sort, icon: const Icon(Icons.swap_vert, size: 16), label: const Text('Sort by time')),
      ]),
    ]);
  }
}
