/// Formulation components x selected catalog entries grid used by the ICH Q3C / Q3D ingredient-summation options.
library;

import 'package:flutter/material.dart';

import '../../ui/ui.dart';
import '../common/scroll_grid.dart';

/// One formulation component: a name, its weight (or mass) and the residual level per catalog entry (as typed).
class ComponentRow {
  ComponentRow({required this.name, this.weight = '', Map<String, String>? levels}) : levels = levels ?? {};
  String name;
  String weight;
  final Map<String, String> levels;
}

/// Editable matrix: Component | weight | one column per entry in [keys]. Adding a row names it "Component N".
class ComponentMatrix extends StatelessWidget {
  const ComponentMatrix({super.key, required this.rows, required this.keys, required this.weightTitle, required this.keyTitle, required this.onChanged});
  final List<ComponentRow> rows;
  final List<String> keys;
  final String weightTitle;
  final String Function(String key) keyTitle;
  final ValueChanged<List<ComponentRow>> onChanged;

  @override
  Widget build(BuildContext context) {
    return ScrollGrid(
      columns: [
        const GridColumn('Component', flex: 2, numeric: false),
        GridColumn(weightTitle),
        for (final k in keys) GridColumn(keyTitle(k)),
      ],
      rows: [
        for (final r in rows) [r.name, r.weight, for (final k in keys) r.levels[k] ?? ''],
      ],
      addLabel: 'Add component',
      maxRows: 40,
      onChanged: (grid) => onChanged([
        for (var i = 0; i < grid.length; i++)
          ComponentRow(
            name: i >= rows.length && grid[i][0].isEmpty ? 'Component ${i + 1}' : grid[i][0],
            weight: grid[i][1],
            levels: {for (var j = 0; j < keys.length; j++) keys[j]: grid[i][j + 2]},
          ),
      ]),
    );
  }
}
