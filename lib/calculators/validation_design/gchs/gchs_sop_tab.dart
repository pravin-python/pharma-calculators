import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'gchs_model.dart';
import 'gchs_solutions_tab.dart';
import 'gchs_widgets.dart';

/// Printable bench sheet: stocks to weigh, then step-by-step preparation of every solution.
class GchsSopTab extends StatelessWidget {
  const GchsSopTab({super.key, required this.model});
  final GchsModel model;

  @override
  Widget build(BuildContext context) {
    final m = model;
    final r = m.result;
    if (r == null) return GchsEmpty(model: m);
    final sols = r.orderedSolutions().where((s) => gMatchesFilter(m.filter, s.group)).toList();
    Widget card(String code, String name, String head, List<String> steps, Color color) => Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(6)),
                    child: Text(code, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12))),
                const SizedBox(width: 8),
                Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700))),
                Text(head, style: const TextStyle(fontSize: 12)),
              ]),
              const SizedBox(height: 8),
              for (var i = 0; i < steps.length; i++) Padding(padding: const EdgeInsets.only(top: 3), child: Text('${i + 1}. ${steps[i]}')),
            ]),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Section(title: 'Stocks to Weigh', subtitle: '${r.rawStocks.length} stocks', children: [
        for (final k in r.rawStocks.values) card(k.code, k.name, '${gFmt(k.volumeMl)} mL flask', gchsStockSteps(m, k), gGroupColor['stock']!),
      ]),
      const SizedBox(height: 12),
      GchsFilterChips(model: m),
      const SizedBox(height: 6),
      LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth >= 900 ? (c.maxWidth - 12) / 2 : c.maxWidth;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final s in sols)
            SizedBox(
                width: w,
                child: card(s.code, s.name, '${gFmt(s.finalVolume)} mL ${s.inVial ? 'vial' : 'flask'}', gchsSteps(m, r, s), gGroupColor[s.group] ?? Colors.grey)),
        ]);
      }),
    ]);
  }
}
