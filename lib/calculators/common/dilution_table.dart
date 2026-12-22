import 'package:flutter/material.dart';

import '../../ui/ui.dart';

/// One row of a [DilutionTable]: a stage name and its two typed values.
class DilutionStep {
  const DilutionStep(this.name, this.a, this.b, this.onA, this.onB);
  final String name, a, b;
  final ValueChanged<String> onA, onB;
}

/// Small table of dilution stages: stage | first value | second value (e.g. weight / made up to, taken / diluted to).
class DilutionTable extends StatelessWidget {
  const DilutionTable({super.key, required this.steps, required this.aTitle, required this.bTitle});
  final List<DilutionStep> steps;
  final String aTitle, bTitle;

  @override
  Widget build(BuildContext context) {
    Widget head(String t, int flex) => Expanded(flex: flex, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))));
    return Column(children: [
      Row(children: [head('Stage', 2), head(aTitle, 3), head(bTitle, 3)]),
      for (final s in steps)
        Row(children: [
          Expanded(flex: 2, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)))),
          Expanded(flex: 3, child: Padding(padding: const EdgeInsets.all(3), child: GridTextCell(value: s.a, onChanged: s.onA))),
          Expanded(flex: 3, child: Padding(padding: const EdgeInsets.all(3), child: GridTextCell(value: s.b, onChanged: s.onB))),
        ]),
    ]);
  }
}
