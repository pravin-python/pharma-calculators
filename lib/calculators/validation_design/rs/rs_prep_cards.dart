import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'rs_model.dart';
import 'rs_text.dart';
import 'rs_widgets.dart';

/// Dilution chain editor: base row (weight -> flask) then editable steps with computed factor / concentration.
class _DilutionTable extends StatelessWidget {
  const _DilutionTable({required this.baseLabel, required this.baseText, required this.baseConc, required this.dils, required this.start, required this.model, required this.onChanged, required this.keyPrefix});
  final String baseLabel, baseText, keyPrefix;
  final double baseConc, start;
  final List<List<String>> dils;
  final RsModel model;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    Widget cell(Widget w, {double? width, int flex = 0}) => flex > 0 ? Expanded(flex: flex, child: w) : SizedBox(width: width, child: w);
    Widget hdr(String t, {double? width, int flex = 0}) => cell(Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5))), width: width, flex: flex);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [hdr('Step', width: 70), hdr('Aliquot / weight', flex: 2), hdr('Into flask (mL)', flex: 2), hdr('Dilution', flex: 2), hdr('Conc. (ug/mL)', flex: 2), const SizedBox(width: 40)]),
      const Divider(height: 8),
      Row(children: [
        cell(Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(baseLabel)), width: 70),
        cell(Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(baseText)), flex: 2),
        cell(const Text('-'), flex: 2),
        cell(const Text('-'), flex: 2),
        cell(Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(f4(baseConc), style: const TextStyle(fontWeight: FontWeight.w600))), flex: 2),
        const SizedBox(width: 40),
      ]),
      for (var k = 0; k < dils.length; k++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            cell(Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text('Step ${k + 1}')), width: 70),
            cell(Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: GridTextCell(key: ValueKey('$keyPrefix-a$k'), value: dils[k][0], onChanged: (v) => model.mutate(() => dils[k][0] = v))), flex: 2),
            cell(Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: GridTextCell(key: ValueKey('$keyPrefix-v$k'), value: dils[k][1], onChanged: (v) => model.mutate(() => dils[k][1] = v))), flex: 2),
            cell(Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(_factor(dils[k]))), flex: 2),
            cell(Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(f4(model.stepConc(dils, start, k)), style: const TextStyle(fontWeight: FontWeight.w600))), flex: 2),
            SizedBox(width: 40, child: IconButton(tooltip: 'Remove step', icon: const Icon(Icons.close, size: 16), onPressed: () => model.mutate(() => dils.removeAt(k)))),
          ]),
        ),
      TextButton.icon(onPressed: () => model.mutate(() => dils.add(['1', '10'])), icon: const Icon(Icons.add, size: 16), label: const Text('Add dilution step')),
    ]);
  }

  String _factor(List<String> d) {
    final a = parseNum(d[0]), v = parseNum(d[1]);
    return a != null && v != null && a > 0 ? '1 : ${nm(double.parse((v / a).toStringAsFixed(3)))}' : '-';
  }
}

/// Product + Test preparation + Standard preparation cards.
class RsPrepCards extends StatelessWidget {
  const RsPrepCards(this.m, {super.key});
  final RsModel m;

  @override
  Widget build(BuildContext context) {
    final ct = m.testConcUgMl, sw = m.stdWorkUgMl;
    final pct = ct > 0 ? sw / ct * 100 : double.nan;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Section(
        title: 'Product',
        subtitle: 'Drug substance and finished product',
        child: RsGrid(width: 320, children: [
          LabeledField(label: 'Active ingredient (API) name', value: m.f['apiName']!, onChanged: (v) => m.setF('apiName', v)),
          LabeledField(label: 'Product / study name', value: m.f['productName']!, onChanged: (v) => m.setF('productName', v)),
        ]),
      ),
      const SizedBox(height: 12),
      Section(
        title: 'Test preparation',
        trailing: Text('Test solution ${f3(m.testConcUgMl)} ug/mL', style: const TextStyle(fontWeight: FontWeight.w600)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          RsGrid(children: [
            NumField(label: 'Sample equivalent to API', unit: 'mg', text: m.f['testEquivMg']!, onChanged: (v) => m.setF('testEquivMg', v)),
            NumField(label: 'Primary flask', unit: 'mL', text: m.f['testFlaskMl']!, onChanged: (v) => m.setF('testFlaskMl', v)),
          ]),
          const SizedBox(height: 12),
          _DilutionTable(
              baseLabel: 'Sample', baseText: '${m.f['testEquivMg']} mg', baseConc: (parseNum(m.f['testEquivMg']) ?? 0) * 1000 / ((parseNum(m.f['testFlaskMl']) ?? 0) == 0 ? double.nan : parseNum(m.f['testFlaskMl'])!),
              dils: m.testDil, start: (parseNum(m.f['testEquivMg']) ?? 0) * 1000 / ((parseNum(m.f['testFlaskMl']) ?? 0) == 0 ? double.nan : parseNum(m.f['testFlaskMl'])!), model: m, onChanged: () {}, keyPrefix: 'tdil'),
        ]),
      ),
      const SizedBox(height: 12),
      Section(
        title: 'Standard preparation',
        trailing: Text('Working standard ${f4(sw)} ug/mL (${f3(pct)} % of test)', style: const TextStyle(fontWeight: FontWeight.w600)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          RsGrid(children: [
            NumField(label: 'Standard weight', unit: 'mg', text: m.f['stdWeightMg']!, onChanged: (v) => m.setF('stdWeightMg', v)),
            NumField(label: 'Stock flask', unit: 'mL', text: m.f['stdFlaskMl']!, onChanged: (v) => m.setF('stdFlaskMl', v)),
            NumField(label: 'Standard potency', unit: '%', text: m.f['stdPotencyPct']!, onChanged: (v) => m.setF('stdPotencyPct', v)),
            NumField(label: 'Conversion factor (salt)', text: m.f['stdConvFactor']!, onChanged: (v) => m.setF('stdConvFactor', v)),
          ]),
          const SizedBox(height: 12),
          _DilutionTable(baseLabel: 'Stock', baseText: '${m.f['stdWeightMg']} mg', baseConc: m.stdStockUgMl, dils: m.stdDil, start: m.stdStockUgMl, model: m, onChanged: () {}, keyPrefix: 'sdil'),
        ]),
      ),
    ]);
  }
}

/// Impurities card: unknown-impurity row + editable table.
class RsImpuritiesCard extends StatelessWidget {
  const RsImpuritiesCard(this.m, {super.key});
  final RsModel m;

  @override
  Widget build(BuildContext context) {
    final ct = m.testConcUgMl;
    String atLimit(String limit) {
      final l = parseNum(limit);
      return l == null ? '-' : f3(l / 100 * ct);
    }

    Widget c(Widget w, int flex) => Expanded(flex: flex, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: w));
    Widget h(String t, int flex) => c(Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)), flex);
    Widget cell(String v, ValueChanged<String> on, String key, {bool numeric = true}) => GridTextCell(key: ValueKey(key), value: v, numeric: numeric, onChanged: on);
    return Section(
      title: 'Impurities',
      subtitle: 'Limits in % of test | blank LOQ / LOD = automatic',
      trailing: Text('${m.imps.length} impurities | unknown limit = standard level', style: const TextStyle(fontSize: 12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [h('Name', 4), h('Limit %', 2), h('LOQ %', 2), h('LOD %', 2), h('Purity %', 2), h('Factor', 2), h('At limit ug/mL', 2), const SizedBox(width: 40)]),
        const Divider(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            c(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Unknown impurity (any individual)', style: TextStyle(fontWeight: FontWeight.w600)),
              Text(m.sw['useSeparateApiStock']! ? 'Designed with the API-1 stock' : 'Designed with the ${m.f['apiName']} working standard', style: const TextStyle(fontSize: 12)),
            ]), 4),
            c(cell(m.f['designSpecPct']!, (v) => m.setF('designSpecPct', v), 'unk-limit'), 2),
            c(cell(m.f['loqPct']!, (v) => m.setF('loqPct', v), 'unk-loq'), 2),
            c(cell(m.f['unknownLodPct']!, (v) => m.setF('unknownLodPct', v), 'unk-lod'), 2),
            c(const Text('-'), 2),
            c(const Text('-'), 2),
            c(Text(atLimit(m.f['designSpecPct']!)), 2),
            const SizedBox(width: 40),
          ]),
        ),
        SwitchField(label: 'Separate API stock for unknown impurities (API-1)', value: m.sw['useSeparateApiStock']!, onChanged: (v) => m.setSw('useSeparateApiStock', v)),
        const Divider(height: 8),
        for (var i = 0; i < m.imps.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              c(cell(m.imps[i].name, (v) => m.mutate(() => m.imps[i].name = v), 'imp-$i-name', numeric: false), 4),
              c(cell(m.imps[i].limit, (v) => m.mutate(() => m.imps[i].limit = v), 'imp-$i-limit'), 2),
              c(cell(m.imps[i].loq, (v) => m.mutate(() => m.imps[i].loq = v), 'imp-$i-loq'), 2),
              c(cell(m.imps[i].lod, (v) => m.mutate(() => m.imps[i].lod = v), 'imp-$i-lod'), 2),
              c(cell(m.imps[i].purity, (v) => m.mutate(() => m.imps[i].purity = v), 'imp-$i-pur'), 2),
              c(cell(m.imps[i].factor, (v) => m.mutate(() => m.imps[i].factor = v), 'imp-$i-fac'), 2),
              c(Text(atLimit(m.imps[i].limit)), 2),
              SizedBox(width: 40, child: IconButton(tooltip: 'Remove impurity', icon: const Icon(Icons.close, size: 16), onPressed: () => m.removeImpurity(i))),
            ]),
          ),
        TextButton.icon(key: const ValueKey('add-impurity'), onPressed: m.addImpurity, icon: const Icon(Icons.add, size: 16), label: const Text('Add impurity')),
      ]),
    );
  }
}
