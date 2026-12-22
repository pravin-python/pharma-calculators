import 'package:flutter/material.dart';

enum Verdict { pass, fail, warn }

/// Pass / Fail / Warn pill. Pass [label] to override the default text.
class VerdictChip extends StatelessWidget {
  const VerdictChip(this.verdict, {super.key, this.label});
  final Verdict verdict;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final (Color c, String t) = switch (verdict) {
      Verdict.pass => (const Color(0xFF2E7D32), 'Pass'),
      Verdict.fail => (const Color(0xFFC62828), 'Fail'),
      Verdict.warn => (const Color(0xFFE65100), 'Warning'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20), border: Border.all(color: c.withValues(alpha: 0.5))),
      child: Text(label ?? t, style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

/// Small tile with a label and a big value ("Mean area", "12 345"). Use '-' for "no result yet".
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.unit, this.verdict});
  final String label;
  final String value;
  final String? unit;
  final Verdict? verdict;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: cs.outlineVariant), borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.65))),
        const SizedBox(height: 4),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Flexible(child: Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
          if (unit != null) ...[const SizedBox(width: 4), Text(unit!, style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6)))],
          if (verdict != null) ...[const Spacer(), VerdictChip(verdict!)],
        ]),
      ]),
    );
  }
}

/// One line of a [KeyValueList].
class KV {
  const KV(this.label, this.value, {this.unit, this.verdict, this.bold = false});
  final String label;
  final String value;
  final String? unit;
  final Verdict? verdict;
  final bool bold;
}

/// Label on the left, value (+unit, +verdict chip) on the right; thin dividers between rows.
class KeyValueList extends StatelessWidget {
  const KeyValueList(this.items, {super.key});
  final List<KV> items;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) Divider(height: 1, color: cs.outlineVariant),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Expanded(child: Text(items[i].label, style: TextStyle(color: cs.onSurface.withValues(alpha: 0.75)))),
            if (items[i].verdict != null) ...[VerdictChip(items[i].verdict!), const SizedBox(width: 8)],
            Text('${items[i].value}${items[i].unit == null ? '' : ' ${items[i].unit}'}',
                style: TextStyle(fontWeight: items[i].bold ? FontWeight.w800 : FontWeight.w600)),
          ]),
        ),
      ],
    ]);
  }
}

/// Read-only table of strings. [rows] are lists of cell text; numeric-looking cells are right aligned.
/// Scrolls horizontally when wider than its space.
class ResultTable extends StatelessWidget {
  const ResultTable({super.key, required this.headers, required this.rows, this.boldLastRow = false});
  final List<String> headers;
  final List<List<String>> rows;
  final bool boldLastRow;

  static final _num = RegExp(r'^[\s+\-]?[\d.,]+(e[+-]?\d+)?\s*%?$', caseSensitive: false);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 300),
        child: DataTable(
          headingRowHeight: 38,
          dataRowMinHeight: 36,
          dataRowMaxHeight: 44,
          columnSpacing: 24,
          horizontalMargin: 12,
          dividerThickness: 0.6,
          headingTextStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: cs.onSurface),
          columns: [for (final h in headers) DataColumn(label: Text(h))],
          rows: [
            for (var r = 0; r < rows.length; r++)
              DataRow(cells: [
                for (final cell in rows[r])
                  DataCell(Align(
                    alignment: _num.hasMatch(cell) ? Alignment.centerRight : Alignment.centerLeft,
                    child: Text(cell, style: TextStyle(fontSize: 13, fontWeight: boldLastRow && r == rows.length - 1 ? FontWeight.w700 : FontWeight.w400)),
                  )),
              ]),
          ],
        ),
      ),
    );
  }
}
