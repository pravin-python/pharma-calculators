// Assay design: "Preparations" tab (product, actives, strengths, test / standard preparation, impurities).
import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import '../common/ad_widgets.dart';
import 'assay_model.dart';

const assaySections = ['product', 'actives', 'strengths', 'test', 'standard', 'impurities'];

class AssayPrepTab extends StatelessWidget {
  const AssayPrepTab(this.m, {super.key});
  final AssayDesignModel m;

  bool _open(String id) => !m.closed.contains(id);

  Widget _sec(String id, String title, String sub, Widget child, {String? badge}) =>
      Padding(padding: const EdgeInsets.only(bottom: 12), child: Collapsible(title: title, subtitle: sub, badge: badge, open: _open(id), onToggle: () => m.toggleSection(id), child: child));

  double? _dilFactor(String key) {
    var f = 1.0;
    for (final d in m.list(key)) {
      final a = parseNum(d['aliquot']), t = parseNum(d['to']);
      if (a != null && t != null && a > 0 && t > 0) f *= a / t;
    }
    return f;
  }

  @override
  Widget build(BuildContext context) {
    final api = m.api;
    final actives = m.list('actives');
    final names = {for (final a in actives) a['id'] as String: (a['name'] as String).isEmpty ? 'Active' : a['name'] as String};
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        TextButton(onPressed: () => m.setAllSections(assaySections, true), child: const Text('Expand all')),
        TextButton(onPressed: () => m.setAllSections(assaySections, false), child: const Text('Collapse all')),
      ]),
      _sec('product', 'Product & Protocol', 'Method type (Formulation or API) and identification', Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'Formulation', label: Text('Formulation (Drug Product)')), ButtonSegment(value: 'API', label: Text('API (Drug Substance)'))],
          selected: {m.f['type'] as String},
          onSelectionChanged: (s) => m.setType(s.first),
        ),
        if (api)
          const Padding(padding: EdgeInsets.only(top: 8), child: Text('API mode: pure drug substance — no dosage strengths, no placebo blanks/spiking, and no content uniformity.', style: TextStyle(fontStyle: FontStyle.italic, fontSize: 12))),
        const SizedBox(height: 12),
        FieldGrid(children: [
          LabeledField(label: api ? 'API / substance name' : 'Product name', hint: api ? 'e.g. Paracetamol (API)' : 'e.g. Losartan Potassium + Hydrochlorothiazide Tablets 50/12.5 mg', value: sv(m.f, 'product'), onChanged: (v) => m.edit(() => m.f['product'] = v)),
          LabeledField(label: 'Protocol / reference no. (optional)', hint: 'e.g. VAL-ASSAY-2026-001', value: sv(m.f, 'protocolNo'), onChanged: (v) => m.edit(() => m.f['protocolNo'] = v)),
        ]),
      ])),
      _sec('actives', 'Active Ingredients', 'Working standard potency and salt conversion factor (from CoA)', Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < actives.length; i++)
          Padding(
            key: ValueKey('act-${actives[i]['id']}'),
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                CircleAvatar(radius: 13, child: Text('${i + 1}', style: const TextStyle(fontSize: 12))),
                const SizedBox(width: 10),
                Expanded(child: LabeledField(label: 'Active name', value: sv(actives[i], 'name'), onChanged: (v) => m.edit(() => actives[i]['name'] = v))),
                if (actives.length > 1) IconButton(tooltip: 'Remove', onPressed: () => m.removeActive(i), icon: const Icon(Icons.delete_outline, color: Color(0xFFC62828))),
              ]),
              const SizedBox(height: 10),
              FieldGrid(children: [
                NumField(label: 'Potency (%)', text: sv(actives[i], 'potency'), onChanged: (v) => m.edit(() => actives[i]['potency'] = v)),
                NumField(label: 'Conversion factor', text: sv(actives[i], 'conv'), onChanged: (v) => m.edit(() => actives[i]['conv'] = v)),
              ]),
            ]),
          ),
        OutlinedButton.icon(onPressed: m.addActive, icon: const Icon(Icons.add, size: 16), label: const Text('Add active ingredient')),
      ]), badge: '${actives.length} active${actives.length == 1 ? '' : 's'}'),
      if (!api) _sec('strengths', 'Dosage Strengths & Validation Target', 'Label claims per unit; the target strength is used for linearity, accuracy and range', _strengths(actives), badge: '${m.list('strengths').length} strengths'),
      _sec('test', api ? 'Test Preparation (API sample)' : 'Test Preparation (as in method)', api ? 'Weigh API sample into a flask, then dilute' : 'Sample powder equivalent to the active into a flask, then dilute', _test(actives, names)),
      _sec('standard', 'Standard Preparation (working standard)', 'Working standard weight of each active, flask and dilution', _standard(actives, names)),
      _sec('impurities', 'Impurities for Specificity (optional)', 'Known impurities / degradants spiked into the sample', _impurities(actives, names), badge: '${m.list('imps').length} impurities'),
      Align(alignment: Alignment.centerLeft, child: FilledButton(onPressed: () => m.setTab(AssayTab.params), child: const Text('Next: select parameters →'))),
    ]);
  }

  Widget _strengths(List<Map<String, dynamic>> actives) {
    final ss = m.list('strengths');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < ss.length; i++)
        Container(
          key: ValueKey('str-${ss[i]['id']}'),
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(border: Border.all(color: const Color(0x33000000)), borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: LabeledField(label: 'Strength', hint: 'Strength (e.g. 50/12.5 mg)', value: sv(ss[i], 'name'), onChanged: (v) => m.edit(() => ss[i]['name'] = v))),
              const SizedBox(width: 8),
              FilterChip(
                avatar: Icon(m.f['valId'] == ss[i]['id'] ? Icons.check : Icons.flag_outlined, size: 16),
                label: const Text('Target'),
                selected: m.f['valId'] == ss[i]['id'],
                onSelected: (_) => m.edit(() => m.f['valId'] = ss[i]['id']),
              ),
              if (ss.length > 1) IconButton(tooltip: 'Remove', onPressed: () => m.removeStrength(i), icon: const Icon(Icons.delete_outline, color: Color(0xFFC62828))),
            ]),
            const SizedBox(height: 10),
            FieldGrid(children: [
              NumField(label: 'Avg unit weight (mg)', text: sv(ss[i], 'avgWt'), onChanged: (v) => m.edit(() => ss[i]['avgWt'] = v)),
              NumField(label: 'Placebo per unit (mg)', hint: _placeboHint(ss[i]), text: sv(ss[i], 'placebo'), onChanged: (v) => m.edit(() => ss[i]['placebo'] = v)),
            ]),
            const SizedBox(height: 10),
            const Text('Label claim per unit (mg)', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            FieldGrid(children: [
              for (final a in actives)
                NumField(key: ValueKey('claim-${ss[i]['id']}-${a['id']}'), label: sv(a, 'name').isEmpty ? 'Active' : sv(a, 'name'), unit: 'mg', text: ((ss[i]['claims'] as Map)[a['id']] ?? '').toString(), onChanged: (v) => m.edit(() => (ss[i]['claims'] as Map)[a['id']] = v)),
            ]),
          ]),
        ),
      OutlinedButton.icon(onPressed: m.addStrength, icon: const Icon(Icons.add, size: 16), label: const Text('Add dosage strength')),
    ]);
  }

  String _placeboHint(Map<String, dynamic> s) {
    final w = parseNum(s['avgWt']);
    if (w == null) return 'auto';
    var t = 0.0;
    for (final v in (s['claims'] as Map).values) {
      t += parseNum(v) ?? 0;
    }
    return fmt(w - t, 2);
  }

  Widget _test(List<Map<String, dynamic>> actives, Map<String, String> names) {
    final api = m.api;
    final f = _dilFactor('testDil')!;
    final eq = parseNum(m.f['testEquiv']), fl = parseNum(m.f['testFlask']);
    final lines = <KV>[];
    if (eq != null && fl != null && fl > 0) {
      if (api) {
        lines.add(KV(names[m.f['refId']] ?? 'API', fmt(eq / fl * 1000 * f, 2), unit: 'µg/mL'));
      } else {
        final ss = m.list('strengths');
        final val = ss.firstWhere((s) => s['id'] == m.f['valId'], orElse: () => ss.first);
        final ref = parseNum((val['claims'] as Map)[m.f['refId']]);
        if (ref != null && ref > 0) {
          for (final a in actives) {
            final c = parseNum((val['claims'] as Map)[a['id']]);
            if (c != null) lines.add(KV(names[a['id']]!, fmt(c / ref * eq / fl * 1000 * f, 2), unit: 'µg/mL'));
          }
        }
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      FieldGrid(children: [
        NumField(label: api ? 'API sample weight (mg)' : 'Powder equiv. to (mg)', text: sv(m.f, 'testEquiv'), onChanged: (v) => m.edit(() => m.f['testEquiv'] = v)),
        NumField(label: 'Into flask (mL)', text: sv(m.f, 'testFlask'), onChanged: (v) => m.edit(() => m.f['testFlask'] = v)),
        if (!api)
          DropdownField<String>(label: 'Equivalent of active', value: m.f['refId'] as String?, items: [for (final a in actives) a['id'] as String], itemLabel: (id) => names[id] ?? id, onChanged: (v) => m.edit(() => m.f['refId'] = v)),
      ]),
      const SizedBox(height: 12),
      const Text('Further dilution steps', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      DilutionStepsEditor(steps: m.list('testDil'), onChanged: (s, k, v) => m.edit(() => s[k] = v), onAdd: () => m.addStep('testDil'), onRemove: (i) => m.edit(() => m.list('testDil').removeAt(i))),
      if (lines.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(api ? 'Nominal test concentration (API)' : 'Nominal test concentration (${(m.list('strengths').firstWhere((s) => s['id'] == m.f['valId'], orElse: () => {'name': ''})['name'])})', style: const TextStyle(fontWeight: FontWeight.w600)),
        KeyValueList(lines),
      ],
    ]);
  }

  Widget _standard(List<Map<String, dynamic>> actives, Map<String, String> names) {
    final f = _dilFactor('stdDil')!;
    final fl = parseNum(m.f['stdFlask']);
    final apply = m.p['applyPotency'] == true;
    final lines = <KV>[];
    if (fl != null && fl > 0) {
      for (final a in actives) {
        final w = parseNum((m.f['stdW'] as Map)[a['id']]);
        if (w == null) continue;
        final pot = (apply ? (parseNum(a['potency']) ?? 100) / 100 : 1) * (parseNum(a['conv']) ?? 1);
        lines.add(KV(names[a['id']]!, fmt(w * pot / fl * 1000 * f, 2), unit: 'µg/mL'));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Weights into primary flask (mg)', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      FieldGrid(children: [
        for (final a in actives) NumField(key: ValueKey('stdw-${a['id']}'), label: names[a['id']]!, unit: 'mg', text: ((m.f['stdW'] as Map)[a['id']] ?? '').toString(), onChanged: (v) => m.edit(() => (m.f['stdW'] as Map)[a['id']] = v)),
        NumField(label: 'Into primary standard flask (mL)', text: sv(m.f, 'stdFlask'), onChanged: (v) => m.edit(() => m.f['stdFlask'] = v)),
      ]),
      const SizedBox(height: 12),
      const Text('Further dilution steps', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      DilutionStepsEditor(steps: m.list('stdDil'), onChanged: (s, k, v) => m.edit(() => s[k] = v), onAdd: () => m.addStep('stdDil'), onRemove: (i) => m.edit(() => m.list('stdDil').removeAt(i))),
      if (lines.isNotEmpty) ...[const SizedBox(height: 8), const Text('Working standard concentration', style: TextStyle(fontWeight: FontWeight.w600)), KeyValueList(lines)],
    ]);
  }

  Widget _impurities(List<Map<String, dynamic>> actives, Map<String, String> names) {
    final imps = m.list('imps');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < imps.length; i++)
        Container(
          key: ValueKey('imp-${imps[i]['id']}'),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(border: Border.all(color: const Color(0x33000000)), borderRadius: BorderRadius.circular(10)),
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: LabeledField(label: 'Impurity name', value: sv(imps[i], 'name'), onChanged: (v) => m.edit(() => imps[i]['name'] = v))),
              IconButton(tooltip: 'Remove', onPressed: () => m.edit(() => imps.removeAt(i)), icon: const Icon(Icons.delete_outline, color: Color(0xFFC62828))),
            ]),
            const SizedBox(height: 10),
            FieldGrid(cols: 3, minWidth: 160, children: [
              DropdownField<String>(label: 'Impurity of', value: imps[i]['of'] as String?, items: [for (final a in actives) a['id'] as String], itemLabel: (id) => names[id] ?? id, onChanged: (v) => m.edit(() => imps[i]['of'] = v)),
              NumField(label: 'Potency (%)', text: sv(imps[i], 'potency'), onChanged: (v) => m.edit(() => imps[i]['potency'] = v)),
              NumField(label: 'Conversion factor', text: sv(imps[i], 'conv'), onChanged: (v) => m.edit(() => imps[i]['conv'] = v)),
            ]),
          ]),
        ),
      OutlinedButton.icon(onPressed: m.addImpurity, icon: const Icon(Icons.add, size: 16), label: const Text('Add impurity')),
    ]);
  }
}
