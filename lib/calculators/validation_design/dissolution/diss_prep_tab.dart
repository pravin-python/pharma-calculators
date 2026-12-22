// Dissolution design: "Preparations" tab.
import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import '../common/ad_widgets.dart';
import 'diss_model.dart';

const dissSections = ['product', 'actives', 'strengths', 'conditions', 'standard'];

class DissPrepTab extends StatelessWidget {
  const DissPrepTab(this.m, {super.key});
  final DissDesignModel m;

  bool _open(String id) => !m.closed.contains(id);
  Widget _sec(String id, String title, String sub, Widget child, {String? badge}) =>
      Padding(padding: const EdgeInsets.only(bottom: 12), child: Collapsible(title: title, subtitle: sub, badge: badge, open: _open(id), onToggle: () => m.toggleSection(id), child: child));
  Widget _t(String label, String k, {String? unit}) => NumField(label: label, unit: unit, text: sv(m.f, k), onChanged: (v) => m.edit(() => m.f[k] = v));

  double? _dilFactor(Map<String, dynamic> s) {
    final a = parseNum(s['dilA']), v = parseNum(s['dilV']);
    return (a != null && v != null && a > 0 && v > 0) ? a / v : 1;
  }

  @override
  Widget build(BuildContext context) {
    final actives = m.list('actives');
    final ss = m.list('strengths');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        TextButton(onPressed: () => m.setAllSections(dissSections, true), child: const Text('Expand all')),
        TextButton(onPressed: () => m.setAllSections(dissSections, false), child: const Text('Collapse all')),
      ]),
      _sec('product', 'Product & Protocol', 'Name and protocol reference', FieldGrid(children: [
        LabeledField(label: 'Product name', hint: 'e.g. Losartan Potassium Tablets', value: sv(m.f, 'product'), onChanged: (v) => m.edit(() => m.f['product'] = v)),
        LabeledField(label: 'Protocol / reference no. (optional)', hint: 'VAL-DISS-001', value: sv(m.f, 'protocolNo'), onChanged: (v) => m.edit(() => m.f['protocolNo'] = v)),
      ])),
      _sec('actives', 'Active Ingredients & Working Standards', 'Potency (% as is) and salt / base conversion factor', Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < actives.length; i++)
          Padding(
            key: ValueKey('act-${actives[i]['id']}'),
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                CodeChip('API-${i + 1}'),
                const SizedBox(width: 10),
                Expanded(child: LabeledField(label: 'Active name', hint: 'Active name', value: sv(actives[i], 'name'), onChanged: (v) => m.edit(() => actives[i]['name'] = v))),
                if (actives.length > 1) IconButton(tooltip: 'Remove', onPressed: () => m.removeActive(i), icon: const Icon(Icons.delete_outline, color: Color(0xFFC62828))),
              ]),
              const SizedBox(height: 10),
              FieldGrid(children: [
                NumField(label: 'Potency (% as is)', text: sv(actives[i], 'potency'), onChanged: (v) => m.edit(() => actives[i]['potency'] = v)),
                NumField(label: 'Conversion factor', text: sv(actives[i], 'conv'), onChanged: (v) => m.edit(() => actives[i]['conv'] = v)),
              ]),
            ]),
          ),
        OutlinedButton.icon(onPressed: m.addActive, icon: const Icon(Icons.add, size: 16), label: const Text('Add active')),
      ]), badge: '${actives.length} active${actives.length == 1 ? '' : 's'}'),
      _sec('strengths', 'Dosage Strengths', 'Label claim, placebo and sample dilution after withdrawal', Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < ss.length; i++) _strength(ss, i, actives),
        OutlinedButton.icon(onPressed: m.addStrength, icon: const Icon(Icons.add, size: 16), label: const Text('Add strength')),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => m.setTab(DissTab.params), child: const Text('Next: select parameters →')),
      ]), badge: '${ss.length} strength${ss.length == 1 ? '' : 's'}'),
      _sec('conditions', 'Dissolution Conditions (method)', 'Medium, apparatus, sampling', _conditions(actives, ss)),
      _sec('standard', 'Standard Preparation (method)', 'Weight of each active in the standard, flask and dilutions', _standard(actives, ss)),
    ]);
  }

  Widget _strength(List<Map<String, dynamic>> ss, int i, List<Map<String, dynamic>> actives) {
    final s = ss[i];
    final isVal = m.f['valId'] == s['id'];
    final f = _dilFactor(s);
    final hasDil = (parseNum(s['dilA']) ?? 0) > 0 && (parseNum(s['dilV']) ?? 0) > 0;
    return Container(
      key: ValueKey('str-${s['id']}'),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: isVal ? Colors.black54 : const Color(0x33000000), width: isVal ? 1.5 : 1), borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: LabeledField(label: 'Strength', hint: 'Strength (e.g. 100/25 mg)', value: sv(s, 'name'), onChanged: (v) => m.edit(() => s['name'] = v))),
          const SizedBox(width: 8),
          FilterChip(avatar: Icon(isVal ? Icons.check : Icons.flag_outlined, size: 16), label: const Text('Validation'), selected: isVal, onSelected: (_) => m.edit(() => m.f['valId'] = s['id'])),
          if (ss.length > 1) IconButton(tooltip: 'Remove', onPressed: () => m.removeStrength(i), icon: const Icon(Icons.delete_outline, color: Color(0xFFC62828))),
        ]),
        const SizedBox(height: 10),
        FieldGrid(children: [
          NumField(label: 'Avg. unit weight (mg)', hint: 'mg', text: sv(s, 'avgWt'), onChanged: (v) => m.edit(() => s['avgWt'] = v)),
          NumField(label: 'Placebo / unit (mg)', hint: 'auto ${_placebo(s)}', text: sv(s, 'placebo'), onChanged: (v) => m.edit(() => s['placebo'] = v)),
        ]),
        const SizedBox(height: 10),
        const Text('Label claim (mg / unit)', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        FieldGrid(children: [
          for (final a in actives)
            NumField(key: ValueKey('claim-${s['id']}-${a['id']}'), label: sv(a, 'name').isEmpty ? 'Active' : sv(a, 'name'), hint: 'mg', text: ((s['claims'] as Map)[a['id']] ?? '').toString(), onChanged: (v) => m.edit(() => (s['claims'] as Map)[a['id']] = v)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          const Expanded(child: Text('Sample dilution after withdrawal', style: TextStyle(fontWeight: FontWeight.w600))),
          Text(hasDil ? '× ${fmt(f, 3)}' : 'none', style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 6),
        FieldGrid(children: [
          NumField(label: 'Take (mL)', hint: 'blank = none', text: sv(s, 'dilA'), onChanged: (v) => m.edit(() => s['dilA'] = v)),
          NumField(label: 'Dilute to (mL)', hint: 'blank = none', text: sv(s, 'dilV'), onChanged: (v) => m.edit(() => s['dilV'] = v)),
        ]),
      ]),
    );
  }

  String _placebo(Map<String, dynamic> s) {
    final w = parseNum(s['avgWt']);
    if (w == null) return '0';
    var t = 0.0;
    for (final v in (s['claims'] as Map).values) {
      t += parseNum(v) ?? 0;
    }
    return fmt(w - t, 2);
  }

  Widget _conditions(List<Map<String, dynamic>> actives, List<Map<String, dynamic>> ss) {
    final med = parseNum(m.f['mediumVol']);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      FieldGrid(children: [
        LabeledField(label: 'Medium', value: sv(m.f, 'medium'), onChanged: (v) => m.edit(() => m.f['medium'] = v)),
        _t('Medium volume (mL)', 'mediumVol'),
        LabeledField(label: 'Apparatus', value: sv(m.f, 'apparatus'), onChanged: (v) => m.edit(() => m.f['apparatus'] = v)),
        _t('Vessels per bath', 'vessels'),
        _t('Speed (rpm)', 'rpm'),
        _t('Sampling time (min)', 'timeMin'),
        _t('Q (%)', 'q'),
        _t('Withdrawal (mL)', 'withdraw'),
      ]),
      const SizedBox(height: 14),
      const Text('Target at 100% release', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      if (med != null && med > 0)
        for (final s in ss)
          Container(
            key: ValueKey('tgt-${s['id']}'),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(border: Border.all(color: m.f['valId'] == s['id'] ? Colors.black54 : const Color(0x33000000)), borderRadius: BorderRadius.circular(10)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(sv(s, 'name').isEmpty ? 'Strength' : sv(s, 'name'), style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('Unit ${fmt(parseNum(s['avgWt']), 2)} mg · placebo ${sv(s, 'placebo').isEmpty ? _placebo(s) : sv(s, 'placebo')} mg / unit', style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 6),
              for (final a in actives)
                Builder(builder: (_) {
                  final claim = parseNum((s['claims'] as Map)[a['id']]) ?? 0;
                  final inV = claim / med * 1000;
                  final f = _dilFactor(s)!;
                  final hasDil = (parseNum(s['dilA']) ?? 0) > 0 && (parseNum(s['dilV']) ?? 0) > 0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(sv(a, 'name').isEmpty ? 'Active' : sv(a, 'name')),
                          Text('In vessel ${fmt(inV, 2)} µg/mL · ${hasDil ? 'injected after ${sv(s, 'dilA')} → ${sv(s, 'dilV')} mL' : 'injected as is'}', style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                        ]),
                      ),
                      Text('${fmt(inV * f, 2)} µg/mL', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ]),
                  );
                }),
            ]),
          ),
    ]);
  }

  Widget _standard(List<Map<String, dynamic>> actives, List<Map<String, dynamic>> ss) {
    final fl = parseNum(m.f['stdFlask']);
    var f = 1.0;
    for (final d in m.list('stdDil')) {
      final a = parseNum(d['aliquot']), t = parseNum(d['to']);
      if (a != null && t != null && a > 0 && t > 0) f *= a / t;
    }
    final apply = m.g['applyPotency'] == true;
    final med = parseNum(m.f['mediumVol']) ?? 0;
    final val = ss.firstWhere((s) => s['id'] == m.f['valId'], orElse: () => ss.first);
    final vf = _dilFactor(val)!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final a in actives)
        Builder(builder: (_) {
          final w = parseNum((m.f['stdW'] as Map)[a['id']]);
          final pot = (apply ? (parseNum(a['potency']) ?? 100) / 100 : 1) * (parseNum(a['conv']) ?? 1);
          final conc = (w != null && fl != null && fl > 0) ? w * pot * 1000 / fl * f : null;
          final target = med > 0 ? (parseNum((val['claims'] as Map)[a['id']]) ?? 0) / med * 1000 * vf : 0;
          return Padding(
            key: ValueKey('std-${a['id']}'),
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: NumField(label: 'Weight in standard (mg) — ${sv(a, 'name')}', unit: 'mg', text: ((m.f['stdW'] as Map)[a['id']] ?? '').toString(), onChanged: (v) => m.edit(() => (m.f['stdW'] as Map)[a['id']] = v))),
              const SizedBox(width: 14),
              SizedBox(
                width: 190,
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(conc == null ? '-' : '${fmt(conc, 2)} µg/mL', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  Text(conc == null || target == 0 ? '' : '${fmt(conc / target * 100, 1)}% of target', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ]),
              ),
            ]),
          );
        }),
      _t('Primary flask (mL)', 'stdFlask'),
      const SizedBox(height: 12),
      const Text('Standard dilution steps', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      DilutionStepsEditor(steps: m.list('stdDil'), onChanged: (s, k, v) => m.edit(() => s[k] = v), onAdd: m.addStep, onRemove: (i) => m.edit(() => m.list('stdDil').removeAt(i))),
    ]);
  }
}
