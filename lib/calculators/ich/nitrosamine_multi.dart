/// "Multiple nitrosamines" tab of the nitrosamine calculator: the input rows and the three result views.
library;

import 'package:flutter/material.dart';

import '../../engines/nitrosamine.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import 'nitrosamine_picker.dart';

const multiOptionLabels = ['Option 1 - most potent AI governs all', 'Option 2 - fixed % split of the AI', 'Option 3 - flexible, sum of found levels'];
const _extraLabel = ['', 'AI split (%)', 'Found (ppm)'];

/// One typed row of the multiple-nitrosamine table.
class NitroRow {
  NitroRow({this.name = '', this.fullName = '', this.ai = '', this.extra = ''});
  String name, fullName, ai, extra;
}

List<MultiRowInput> toEngineRows(List<NitroRow> rows) =>
    [for (final r in rows) MultiRowInput(name: r.name, fullName: r.fullName, ai: toNum(r.ai) ?? 0, extra: r.extra)];

String rowName(String name, String fullName) => name.isNotEmpty ? name : (fullName.isNotEmpty ? fullName : '-');

class NitrosamineRowsEditor extends StatelessWidget {
  const NitrosamineRowsEditor({super.key, required this.rows, required this.option, required this.onChanged});
  final List<NitroRow> rows;
  final int option;
  final VoidCallback onChanged;

  Future<void> _pick(BuildContext context, NitroRow r) async {
    final e = await showNitrosaminePicker(context);
    if (e == null) return;
    r.name = nitrosamineShortName(e);
    r.fullName = e.name;
    r.ai = sig(e.ai);
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    Widget head(String t, int flex) => Expanded(flex: flex, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))));
    Widget cell(String v, ValueChanged<String> f, int flex, {bool numeric = true, bool enabled = true}) => Expanded(
          flex: flex,
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3), child: GridTextCell(value: v, numeric: numeric, enabled: enabled, onChanged: f)),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [head('Name', 2), head('Full name', 3), head('AI (ng/day)', 2), head(_extraLabel[option], 2), const SizedBox(width: 88)]),
      for (final r in rows)
        Row(children: [
          cell(r.name, (v) { r.name = v; onChanged(); }, 2, numeric: false),
          cell(r.fullName, (v) { r.fullName = v; onChanged(); }, 3, numeric: false),
          cell(r.ai, (v) { r.ai = v; onChanged(); }, 2),
          cell(option == 0 ? '' : r.extra, (v) { r.extra = v; onChanged(); }, 2, enabled: option != 0),
          IconButton(tooltip: 'Pick from FDA database', icon: const Icon(Icons.search, size: 18), onPressed: () => _pick(context, r)),
          IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.close, size: 16),
            onPressed: rows.length <= 2 ? null : () { rows.remove(r); onChanged(); },
          ),
        ]),
      TextButton.icon(onPressed: () { rows.add(NitroRow()); onChanged(); }, icon: const Icon(Icons.add, size: 16), label: const Text('Add nitrosamine')),
    ]);
  }
}

class MultiOutput extends StatelessWidget {
  const MultiOutput(this.res, {super.key});
  final MultiResult res;

  @override
  Widget build(BuildContext context) {
    final r = res;
    if (r is MultiPotentResult) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        KeyValueList([
          KV('Most potent', '${rowName(r.potentName, r.potentFullName)} (${sig(r.potentAi)} ng/day)'),
          KV('Limit for each (ppm)', sig(r.limitPpm), bold: true),
          KV('Limit for each (ppb)', sig(r.limitPpb)),
        ]),
        const SizedBox(height: 8),
        Text('The lowest AI among ${r.compoundNames.length} nitrosamines is applied to every one of them.', style: const TextStyle(fontSize: 12)),
      ]);
    }
    if (r is MultiSplitResult) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ResultTable(headers: const ['Nitrosamine', 'AI (ng/day)', 'Limit (ppm)', 'Split (%)', 'Spec (ppm)', 'Spec (ppb)'], rows: [
          for (final x in r.rows) [rowName(x.name, x.fullName), sig(x.ai), sig(x.limitPpm), sig(x.aiSplitPct), sig(x.specPpm), sig(x.specPpb)],
        ]),
        const SizedBox(height: 10),
        InfoBanner(
          r.splitsValid ? 'The splits add up to ${sig(r.totalSplitPct)} %.' : 'The splits add up to ${sig(r.totalSplitPct)} %; they must total 100 %.',
          kind: r.splitsValid ? BannerKind.success : BannerKind.error,
        ),
      ]);
    }
    final b = r as MultiBatchResult;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ResultTable(headers: const ['Nitrosamine', 'AI (ng/day)', 'Limit (ppm)', 'Found (ppm)', '% of limit', 'Status'], rows: [
        for (final x in b.rows) [rowName(x.name, x.fullName), sig(x.ai), sig(x.limitPpm), sig(x.foundPpm), fmt(x.pct), x.pass ? 'Within' : 'Exceeds'],
      ]),
      const SizedBox(height: 10),
      InfoBanner(
        'The sum of the found levels is ${fmt(b.total)} % of the limits (not more than 100 %${b.pass ? '' : ' allowed'}).',
        kind: b.pass ? BannerKind.success : BannerKind.error,
      ),
    ]);
  }
}

/// PDF sections for the multi-nitrosamine result.
List<PdfSection> multiPdf(MultiResult res, int option, String mdd) {
  final head = PdfSection.keyValue('Multiple nitrosamines', [('Approach', multiOptionLabels[option]), ('Maximum daily dose (MDD)', '${sig(toNum(mdd))} mg/day')]);
  final r = res;
  if (r is MultiPotentResult) {
    return [
      head,
      PdfSection.keyValue('Result', [
        ('Most potent', '${rowName(r.potentName, r.potentFullName)} (${sig(r.potentAi)} ng/day)'),
        ('Limit for each nitrosamine', '${sig(r.limitPpm)} ppm (${sig(r.limitPpb)} ppb)'),
      ]),
    ];
  }
  if (r is MultiSplitResult) {
    return [
      head,
      PdfSection.table('Fixed % split', ['Nitrosamine', 'AI (ng/day)', 'Limit (ppm)', 'Split (%)', 'Spec (ppm)', 'Spec (ppb)'],
          [for (final x in r.rows) [rowName(x.name, x.fullName), sig(x.ai), sig(x.limitPpm), sig(x.aiSplitPct), sig(x.specPpm), sig(x.specPpb)]]),
      PdfSection.keyValue('Check', [('Total split', '${sig(r.totalSplitPct)} %'), ('Splits total 100 %', r.splitsValid ? 'Yes' : 'No')]),
    ];
  }
  final b = r as MultiBatchResult;
  return [
    head,
    PdfSection.table('Flexible batch sum', ['Nitrosamine', 'AI (ng/day)', 'Limit (ppm)', 'Found (ppm)', '% of limit', 'Status'],
        [for (final x in b.rows) [rowName(x.name, x.fullName), sig(x.ai), sig(x.limitPpm), sig(x.foundPpm), fmt(x.pct), x.pass ? 'Within' : 'Exceeds']]),
    PdfSection.keyValue('Total', [('Sum of % of limit', '${fmt(b.total)} %'), ('Overall', b.pass ? 'Passes' : 'Fails')]),
  ];
}
