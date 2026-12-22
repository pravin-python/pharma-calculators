import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../ui/ui.dart';

/// [DataGrid] for wide tables: scrolls horizontally once the columns need more than [cellWidth] each.
class ScrollGrid extends StatelessWidget {
  const ScrollGrid({
    super.key,
    required this.columns,
    required this.rows,
    required this.onChanged,
    this.indexTitle = '#',
    this.canEditRows = true,
    this.addLabel = 'Add row',
    this.maxRows = 200,
    this.cellWidth = 104,
  });
  final List<GridColumn> columns;
  final List<List<String>> rows;
  final ValueChanged<List<List<String>>> onChanged;
  final String indexTitle;
  final bool canEditRows;
  final String addLabel;
  final int maxRows;
  final double cellWidth;

  @override
  Widget build(BuildContext context) {
    final need = 56 + (canEditRows ? 44 : 0) + columns.fold<double>(0, (a, c) => a + cellWidth * c.flex);
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: math.max(need, c.maxWidth.isFinite ? c.maxWidth : need),
          child: DataGrid(columns: columns, rows: rows, onChanged: onChanged, indexTitle: indexTitle, canEditRows: canEditRows, addLabel: addLabel, maxRows: maxRows),
        ),
      ),
    );
  }
}
