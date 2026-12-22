/// Solution Stability: % difference of a standard's and a sample's peak area against its initial area over time,
/// the continuous compliant duration ("stable up to") and the overall compliance. Elapsed hours come from the
/// date & time when given (YYYY-MM-DD HH:MM or DD/MM/YYYY HH:MM), otherwise from the typed hours.
library;

import 'package:flutter/material.dart';

import '../../engines/stability.dart';
import '../../ui/ui.dart';
import 'shared_g1/format.dart';
import 'shared_g1/layout.dart';

/// The example series LabQuants loads: six time points over two days for each solution.
const List<String> _exampleDates = ['2026-01-10 09:00', '2026-01-10 15:00', '2026-01-10 21:00', '2026-01-11 09:00', '2026-01-11 21:00', '2026-01-12 09:00'];
const List<String> _exampleElapsed = ['0', '6', '12', '24', '36', '48'];
const List<String> exampleStandardAreas = ['1254000', '1252500', '1250100', '1248200', '1247000', '1245100'];
const List<String> exampleSampleAreas = ['1249500', '1247100', '1243200', '1242000', '1239400', '1232100'];
const String exampleStorage = 'Autosampler, 25 °C';

const int _inputCols = 3; // date & time, elapsed hours, area

/// One solution's inputs as typed.
class _Side {
  _Side(this.label) {
    clear();
  }
  final String label;
  String name = '';
  String diffLimit = '2';
  String dp = '1';
  List<List<String>> rows = [];

  void clear() {
    name = label;
    diffLimit = '2';
    dp = '1';
    rows = [for (var i = 0; i < 4; i++) blankCells(_inputCols)];
  }

  void loadExample(List<String> areas) {
    clear();
    rows = [for (final (i, a) in areas.indexed) [_exampleDates[i], _exampleElapsed[i], a]];
  }

  StabilitySideInput toInput() => StabilitySideInput(
        label: name,
        diffLimit: diffLimit,
        dp: dp,
        rows: [for (final r in rows) StabilityRowInput(dateTime: r[0], elapsed: r[1], area: r[2])],
      );
}

class SolutionStabilityScreen extends StatefulWidget {
  const SolutionStabilityScreen({super.key});

  @override
  State<SolutionStabilityScreen> createState() => _SolutionStabilityScreenState();
}

class _SolutionStabilityScreenState extends State<SolutionStabilityScreen> {
  final _Side standard = _Side('Standard solution');
  final _Side sample = _Side('Sample solution');
  String storage = '';

  void _clear() {
    standard.clear();
    sample.clear();
    storage = '';
  }

  @override
  Widget build(BuildContext context) {
    final result = solutionStability(standard.toInput(), sample.toInput());
    return CalcScaffold(
      title: 'Solution Stability',
      description: 'Standard & sample % difference over time and stable-up-to duration',
      onExample: () {
        setState(() {
          standard.loadExample(exampleStandardAreas);
          sample.loadExample(exampleSampleAreas);
          storage = exampleStorage;
        });
        showToast(context, 'Example data loaded and calculated.');
      },
      onClear: () => setState(_clear),
      onExportPdf: result.ok ? () => exportPdf(context, title: 'Solution Stability Report', sections: _pdf(result)) : null,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const InfoBanner('Enter Date & Time (YYYY-MM-DD HH:MM or DD/MM/YYYY HH:MM) to compute the elapsed hours, or type the elapsed hours directly.'),
        cardGap,
        _SideCard(heading: 'Standard solution', side: standard, evaluated: result.standard, onChanged: () => setState(() {})),
        cardGap,
        _SideCard(heading: 'Sample solution', side: sample, evaluated: result.sample, onChanged: () => setState(() {})),
        cardGap,
        Section(
          title: 'Conditions & notes',
          child: SizedBox(
            width: 420,
            child: LabeledField(label: 'Storage condition (optional)', value: storage, hint: 'e.g. Autosampler, 25 °C', onChanged: (v) => setState(() => storage = v)),
          ),
        ),
        cardGap,
        _Summary(result: result),
      ]),
    );
  }

  List<PdfSection> _pdf(StabilityResult r) {
    final sides = [('Standard solution', r.standard!), ('Sample solution', r.sample!)];
    return [
      PdfSection.table('Summary & Reportable Stability', ['Solution', 'Diff NMT (+/- %)', 'Stable up to (h)', 'Reported (h)', 'Status'], [
        for (final (i, (_, s)) in sides.indexed)
          if (s.active) [s.label.isEmpty ? 'Solution' : s.label, orDash((i == 0 ? standard : sample).diffLimit), fmt(s.stableUpTo, 2), s.reportedStableUpTo ?? '-', s.status ?? 'No Limits Configured'],
      ]),
      for (final (name, s) in sides)
        if (s.active)
          PdfSection.table('$name${s.label.isEmpty ? '' : ' - ${s.label}'}', ['Time point', 'Elapsed (h)', 'hh:mm', 'Area', '% Diff', 'Status'], [
            for (final p in s.points) [p.timePoint, fmt(p.elapsedHours, 2), p.elapsedHhMm ?? '-', fmt(p.area, 1), p.index == 0 ? 'NA' : fmt(p.diffPct, 3), p.status ?? '-'],
          ]),
      PdfSection.keyValue('Overall', [('Storage condition', storage.isEmpty ? 'Not entered' : storage), ('Overall status', r.overallStatus ?? 'No Limits Configured')]),
    ];
  }
}

/// Inputs of one solution (label, limit, reportable decimals, time-point grid) with the computed columns beside them.
class _SideCard extends StatelessWidget {
  const _SideCard({required this.heading, required this.side, required this.evaluated, required this.onChanged});
  final String heading;
  final _Side side;
  final StabilitySide? evaluated;
  final VoidCallback onChanged;

  void _set(void Function() change) {
    change();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final points = evaluated?.points ?? const <StabilityPoint>[];
    return Section(title: heading, children: [
      FieldGrid(children: [
        LabeledField(label: 'Solution label', value: side.name, onChanged: (v) => _set(() => side.name = v)),
        NumField(label: 'Difference NMT (±)', unit: '%', text: side.diffLimit, onChanged: (v) => _set(() => side.diffLimit = v)),
        NumField(label: 'Reportable hours DP', text: side.dp, onChanged: (v) => _set(() => side.dp = v)),
      ]),
      const SizedBox(height: 14),
      WideScroll(
        minWidth: 760,
        child: DataGrid(
          indexTitle: 'Point',
          columns: const [
            GridColumn('Date & time', numeric: false, flex: 2),
            GridColumn('Elapsed', unit: 'h'),
            GridColumn('Area'),
            GridColumn('hh:mm', readOnly: true),
            GridColumn('% Diff', readOnly: true),
            GridColumn('Status', readOnly: true, numeric: false, flex: 2),
          ],
          rows: [
            for (final (i, r) in side.rows.indexed)
              [
                ...r,
                i < points.length ? points[i].elapsedHhMm ?? '-' : '-',
                i == 0 ? 'NA' : (i < points.length ? fmt(points[i].diffPct, 3) : '-'),
                i < points.length ? points[i].status ?? '-' : '-',
              ],
          ],
          minRows: 2,
          addLabel: 'Add time point',
          onChanged: (rows) => _set(() => side.rows = inputColumns(rows, _inputCols)),
        ),
      ),
    ]);
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.result});
  final StabilityResult result;

  @override
  Widget build(BuildContext context) {
    if (!result.ok) return Section(title: 'Summary & reportable stability', child: InfoBanner(result.error ?? msgNoData));
    final overall = result.overallStatus;
    final active = [result.standard!, result.sample!].where((s) => s.active);
    return Section(title: 'Summary & reportable stability', children: [
      Wrap(spacing: 10, runSpacing: 10, children: [
        SizedBox(width: 230, child: StatTile(label: 'Overall compliance', value: overall ?? 'No Limits Configured', verdict: verdictOf(overall))),
        for (final s in active)
          SizedBox(width: 230, child: StatTile(label: '${s.label.isEmpty ? 'Solution' : s.label} — stable up to', value: s.reportedStableUpTo ?? '-', unit: 'h', verdict: verdictOf(s.status))),
      ]),
      for (final s in [result.standard!, result.sample!])
        if (s.points.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            '${s.label.isEmpty ? 'Solution' : s.label}${s.active ? '' : '  (not evaluated: needs an initial area and a later area)'}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          ResultTable(
            headers: const ['Time point', 'Date & time', 'Elapsed (h)', 'hh:mm', 'Area', '% Diff', 'Status'],
            rows: [
              for (final p in s.points)
                [p.timePoint, orDash(p.dateTime), fmt(p.elapsedHours, 2), p.elapsedHhMm ?? '-', fmt(p.area, 1), p.index == 0 ? 'NA' : fmt(p.diffPct, 3), p.status ?? '-'],
            ],
          ),
        ],
    ]);
  }
}
