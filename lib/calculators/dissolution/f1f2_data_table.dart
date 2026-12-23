/// Per-unit % dissolved table of one batch (reference or test) of the f1 & f2 screen: a "use" checkbox, the time,
/// one cell per dosage unit, and the row mean / %RSD.
library;

import 'package:flutter/material.dart';

import '../../ui/ui.dart';
import '../common/format.dart';
import 'f1f2_calc.dart';

class F1F2DataTable extends StatelessWidget {
  const F1F2DataTable({super.key, required this.rows, required this.units, required this.reference, required this.stats, required this.onChanged, this.hours = false});
  final List<F1F2Row> rows;
  final int units;

  /// true: reference batch (its time cells are editable); false: test batch.
  final bool reference;
  final List<RowStat> stats;
  final VoidCallback onChanged;
  final bool hours;

  static const double _cell = 84;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget head(String t, double w, {Alignment a = Alignment.centerRight}) =>
        SizedBox(width: w, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8), child: Align(alignment: a, child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)))));
    final side = reference ? 'ref' : 'test';
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          color: cs.onSurface.withValues(alpha: 0.04),
          child: Row(children: [
            head('Use', 52, a: Alignment.center),
            head(hours ? 'Time (h)' : 'Time (min)', 84, a: Alignment.centerLeft),
            for (var u = 0; u < units; u++) head('U${u + 1}', _cell),
            head('Mean', 76),
            head('% RSD', 76),
          ]),
        ),
        for (var i = 0; i < rows.length; i++)
          Row(children: [
            SizedBox(
              width: 52,
              child: Checkbox(key: ValueKey('use-$side-$i'), value: rows[i].selected, onChanged: (v) { rows[i].selected = v ?? false; onChanged(); }),
            ),
            SizedBox(
              width: 84,
              child: reference
                  ? Padding(padding: const EdgeInsets.all(3), child: GridTextCell(key: ValueKey('time-$i'), value: rows[i].time, onChanged: (v) { rows[i].time = v; onChanged(); }))
                  : Padding(padding: const EdgeInsets.symmetric(horizontal: 9), child: Text(rows[i].time)),
            ),
            for (var u = 0; u < units; u++)
              SizedBox(
                width: _cell,
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: GridTextCell(
                    key: ValueKey('$side-$i-$u'),
                    value: (reference ? rows[i].ref : rows[i].test)[u],
                    onChanged: (v) { (reference ? rows[i].ref : rows[i].test)[u] = v; onChanged(); },
                  ),
                ),
              ),
            SizedBox(width: 76, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(stats[i].has ? fmt(stats[i].mean) : '-', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)))),
            SizedBox(width: 76, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(stats[i].has ? fmt(stats[i].rsd) : '-', textAlign: TextAlign.right))),
          ]),
      ]),
    );
  }
}
