import 'package:flutter/material.dart';

import '../../../engines/design/js_compat.dart';
import '../../../engines/design/rs_design_solver.dart';
import '../../../ui/ui.dart';
import 'rs_model.dart';
import 'rs_text.dart';
import 'rs_widgets.dart';

/// Impurity stocks tab: weigh / flask / concentration of every raw stock; weights and flasks can be overridden.
class RsStocksTab extends StatelessWidget {
  const RsStocksTab(this.m, {super.key, required this.onCalculate});
  final RsModel m;
  final VoidCallback onCalculate;

  @override
  Widget build(BuildContext context) {
    final r = m.result;
    if (r == null) return RsEmpty(title: 'Impurity stocks', onCalculate: onCalculate);
    final v = RsView(m.solvedReq!, r);
    final rows = <_StockRow>[
      for (var i = 0; i < m.imps.length; i++)
        if (r.updatedImpurityStocks[m.imps[i].id] != null)
          _StockRow(m.imps[i].id, 'IMP-${i + 1}', m.imps[i].name, 'Limit ${m.imps[i].limit} %', r.updatedImpurityStocks[m.imps[i].id]!, rsRawId(m.imps[i].id)),
      if (m.sw['useSeparateApiStock']! && r.updatedApiStock != null) _StockRow('API', 'API-1', '${m.f['apiName']} (API-1)', 'Unknown impurity stock', r.updatedApiStock!, rsRawApiSep),
    ];
    final nManual = m.manual.length;
    final glass = m.flasks;
    Widget c(Widget w, int flex) => Expanded(flex: flex, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: w));
    Widget h(String t, int flex) => c(Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)), flex);
    return Section(
      title: 'Impurity stocks',
      trailing: Text('${rows.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(nManual == 0 ? 'All designed automatically (${m.approach[0].toUpperCase()}${m.approach.substring(1)} approach)' : '$nManual entered by you', style: const TextStyle(fontWeight: FontWeight.w600))),
          if (nManual > 0) OutlinedButton(key: const ValueKey('reset-stocks'), onPressed: m.resetStocksToAuto, child: const Text('Reset all to auto')),
          const SizedBox(width: 8),
          FilledButton(key: const ValueKey('apply-stocks'), onPressed: onCalculate, child: Text(m.stale ? 'Recalculate' : 'Calculate')),
        ]),
        const SizedBox(height: 6),
        const Text('Type a weight and press Recalculate to apply it (the row turns amber = manual). Picking a flask applies at once. Every solution made from the stock then updates.', style: TextStyle(fontSize: 12.5)),
        const SizedBox(height: 10),
        Row(children: [h('Code', 1), h('Stock', 4), h('Weigh (mg)', 2), h('Flask (mL)', 2), h('Conc. ug/mL', 2), h('Potency', 1), h('Factor', 1), h('Flasks', 1), h('Volume', 1), h('Mode', 1)]),
        const Divider(height: 8),
        for (final s in rows)
          Container(
            key: ValueKey('stock-${s.id}'),
            color: m.manual.containsKey(s.id) ? const Color(0xFFE65100).withValues(alpha: 0.08) : null,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              c(Align(alignment: Alignment.centerLeft, child: RsCode(s.code)), 1),
              c(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)), Text(s.sub, style: const TextStyle(fontSize: 11.5))]), 4),
              c(GridTextCell(key: ValueKey('stock-w-${s.id}'), value: m.manual[s.id]?[0] ?? jsNum(s.stock.weightMg), onChanged: (x) => m.setManual(s.id, weight: x)), 2),
              c(
                DropdownButtonFormField<double>(
                  key: ValueKey('stock-f-${s.id}-${m.manual[s.id]?[1] ?? s.stock.volumeMl}'),
                  initialValue: glass.contains(double.tryParse(m.manual[s.id]?[1] ?? '') ?? s.stock.volumeMl) ? (double.tryParse(m.manual[s.id]?[1] ?? '') ?? s.stock.volumeMl) : null,
                  isExpanded: true,
                  decoration: const InputDecoration(isDense: true),
                  items: [for (final g in glass) DropdownMenuItem(value: g, child: Text(jsNum(g)))],
                  onChanged: (g) {
                    if (g == null) return;
                    m.setManual(s.id, flask: jsNum(g));
                    onCalculate();
                  },
                ),
                2,
              ),
              c(Text(f3(r.resolvedConcentrations[s.raw]?[s.id == 'API' ? rsApiAnalyte : s.id])), 2),
              c(Text(nm(s.stock.potencyPct)), 1),
              c(Text(nm(s.stock.convFactor)), 1),
              c(Text('x${nm(s.stock.makeTimes ?? 1)}', style: TextStyle(color: (s.stock.makeTimes ?? 1) > 1 ? const Color(0xFFE65100) : null, fontWeight: FontWeight.w600)), 1),
              c(Align(alignment: Alignment.centerLeft, child: _volumeChip(r, s.raw)), 1),
              c(Align(alignment: Alignment.centerLeft, child: RsStatus(m.manual.containsKey(s.id) ? 'Manual' : 'Auto', amber: m.manual.containsKey(s.id))), 1),
            ]),
          ),
        if (v.res.warnings.isNotEmpty) ...[const SizedBox(height: 8), for (final w in v.res.warnings.where((x) => x.contains('stock weight'))) InfoBanner(w, kind: BannerKind.warning)],
      ]),
    );
  }

  Widget _volumeChip(RsResult r, String raw) {
    for (final mt in r.materialRequirements) {
      if (mt.id == raw) return RsStatus(mt.isShortfall ? 'Shortfall' : 'OK', ok: !mt.isShortfall);
    }
    return const RsStatus('OK');
  }
}

class _StockRow {
  _StockRow(this.id, this.code, this.name, this.sub, this.stock, this.raw);
  final String id, code, name, sub, raw;
  final RsStock stock;
}
