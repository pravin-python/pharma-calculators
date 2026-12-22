import 'package:flutter/material.dart';

import 'fields.dart';

/// Column definition for [DataGrid].
class GridColumn {
  const GridColumn(this.title, {this.flex = 1, this.numeric = true, this.readOnly = false, this.unit});
  final String title;
  final int flex;

  /// false = free text (e.g. sample names).
  final bool numeric;

  /// Computed columns: shown greyed, not editable (you fill their text in [DataGrid.rows]).
  final bool readOnly;
  final String? unit;
}

/// Editable table for replicate / injection data. State lives with you: [rows] is a list of rows, each a list of
/// cell strings (one per column); [onChanged] gets a fresh copy on every edit / add / remove.
///
///   DataGrid(columns: const [GridColumn('Area')], rows: rows, onChanged: (r) => setState(() => rows = r), minRows: 3)
///
/// The first column shows the 1-based row number (header [indexTitle]). [canEditRows] false hides add/remove.
class DataGrid extends StatelessWidget {
  const DataGrid({
    super.key,
    required this.columns,
    required this.rows,
    required this.onChanged,
    this.indexTitle = '#',
    this.minRows = 1,
    this.maxRows = 200,
    this.canEditRows = true,
    this.addLabel = 'Add row',
  });
  final List<GridColumn> columns;
  final List<List<String>> rows;
  final ValueChanged<List<List<String>>> onChanged;
  final String indexTitle;
  final int minRows;
  final int maxRows;
  final bool canEditRows;
  final String addLabel;

  List<List<String>> _copy() => [for (final r in rows) List<String>.of(r)];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget hdr(String t, {int flex = 1, Alignment a = Alignment.centerLeft}) =>
        Expanded(flex: flex, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Align(alignment: a, child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)))));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        height: 38,
        decoration: BoxDecoration(color: cs.onSurface.withValues(alpha: 0.04), border: Border(bottom: BorderSide(color: cs.outlineVariant))),
        child: Row(children: [
          SizedBox(width: 56, child: Center(child: Text(indexTitle, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)))),
          for (final c in columns) hdr(c.unit == null ? c.title : '${c.title} (${c.unit})', flex: c.flex, a: c.numeric ? Alignment.centerRight : Alignment.centerLeft),
          if (canEditRows) const SizedBox(width: 44),
        ]),
      ),
      for (var r = 0; r < rows.length; r++)
        Container(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)))),
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            SizedBox(width: 56, child: Center(child: Text('${r + 1}'))),
            for (var c = 0; c < columns.length; c++)
              Expanded(
                flex: columns[c].flex,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GridTextCell(
                    key: ValueKey('cell-$r-$c'),
                    value: c < rows[r].length ? rows[r][c] : '',
                    numeric: columns[c].numeric,
                    enabled: !columns[c].readOnly,
                    onChanged: (v) {
                      final n = _copy();
                      while (n[r].length < columns.length) {
                        n[r].add('');
                      }
                      n[r][c] = v;
                      onChanged(n);
                    },
                  ),
                ),
              ),
            if (canEditRows)
              SizedBox(
                width: 44,
                child: IconButton(
                  tooltip: 'Remove row',
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: rows.length <= minRows ? null : () => onChanged(_copy()..removeAt(r)),
                ),
              ),
          ]),
        ),
      if (canEditRows)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: TextButton.icon(
            onPressed: rows.length >= maxRows ? null : () => onChanged(_copy()..add(List.filled(columns.length, ''))),
            icon: const Icon(Icons.add, size: 16),
            label: Text(addLabel),
          ),
        ),
    ]);
  }
}
