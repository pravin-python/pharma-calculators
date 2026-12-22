/// Nitrosamine AI Limits (ICH M7): limit in ppm / ppb from the acceptable intake and the maximum daily dose.
/// Tabs: single nitrosamine, multiple nitrosamines (three approaches), longer-term (interim) limit. Each AI can
/// be picked from the searchable FDA / EMA database. Engine: `engines/nitrosamine.dart`.
library;

import 'package:flutter/material.dart';

import '../../engines/nitrosamine.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import '../common/keyed_dropdown.dart';
import 'nitrosamine_multi.dart';
import 'nitrosamine_picker.dart';

const nitrosamineTabs = ['Single nitrosamine', 'Multiple nitrosamines', 'Longer-term limit'];
const _durations = [ltlUpTo12Months, ltlMoreThan12Months];
const _exceptions = [ltlExceptionNone, ltlExceptionNegativeEat];

/// Example values per tab.
const singleExample = (ai: '26.5', mdd: '400', name: 'NDEA');
const ltlExample = (ai: '18', mdd: '400');

List<NitroRow> multiExampleRows(int option) => [
      NitroRow(name: 'NDMA', fullName: 'N-nitroso-dimethylamine', ai: '96', extra: option == 1 ? '50' : '0.05'),
      NitroRow(name: 'NDEA', fullName: 'N-nitroso-diethylamine', ai: '26.5', extra: option == 1 ? '50' : '0.02'),
      NitroRow(name: 'NMBA', ai: '96', extra: option == 1 ? '' : '0.01'),
    ];

class NitrosamineScreen extends StatefulWidget {
  const NitrosamineScreen({super.key});
  @override
  State<NitrosamineScreen> createState() => _State();
}

class _State extends State<NitrosamineScreen> {
  int tab = 0;
  String sAi = '', sMdd = '', sName = '';
  int mOption = 0;
  String mMdd = '';
  List<NitroRow> mRows = [NitroRow(), NitroRow()];
  String lAi = '', lMdd = '', lDuration = ltlUpTo12Months, lException = ltlExceptionNone;

  SingleResult? get single => calcSingle(sAi, sMdd);
  MultiResult? get multi => calcMulti(mOption, mMdd, toEngineRows(mRows));
  LtlResult? get ltl => calcLtl(lAi, lMdd, lDuration, lException);

  void _example() => setState(() {
        switch (tab) {
          case 0:
            sAi = singleExample.ai;
            sMdd = singleExample.mdd;
            sName = singleExample.name;
          case 1:
            mMdd = '400';
            mRows = multiExampleRows(mOption);
          default:
            lAi = ltlExample.ai;
            lMdd = ltlExample.mdd;
            lDuration = ltlMoreThan12Months;
            lException = ltlExceptionNone;
        }
      });

  void _clear() => setState(() {
        sAi = sMdd = sName = mMdd = lAi = lMdd = '';
        mOption = 0;
        mRows = [NitroRow(), NitroRow()];
        lDuration = ltlUpTo12Months;
        lException = ltlExceptionNone;
      });

  List<PdfSection> _pdf() {
    switch (tab) {
      case 0:
        final s = single;
        if (s == null) return [];
        return [
          PdfSection.keyValue('Single nitrosamine', [
            if (sName.isNotEmpty) ('Nitrosamine', sName),
            ('Acceptable intake (AI)', '${sig(toNum(sAi))} ng/day'),
            ('Maximum daily dose (MDD)', '${sig(toNum(sMdd))} mg/day'),
            ('Limit', '${sig(s.ppm)} ppm'),
            ('Limit', '${sig(s.ppb)} ppb'),
          ]),
        ];
      case 1:
        final m = multi;
        return m == null ? [] : multiPdf(m, mOption, mMdd);
      default:
        final l = ltl;
        if (l == null) return [];
        return [
          PdfSection.keyValue('Longer-term limit', [
            ('Acceptable intake (AI)', '${sig(toNum(lAi))} ng/day'),
            ('Treatment duration', lDuration == ltlUpTo12Months ? 'Up to 12 months' : 'More than 12 months'),
            ('Negative GLP-compliant EAT', lException == ltlExceptionNegativeEat ? 'Yes (cap lifted)' : 'No'),
            ('Multiplier', '${sig(l.multiplier)}x'),
            ('AI x multiplier', '${sig(l.rawInterim)} ng/day'),
            ('Interim AI applied', '${sig(l.interimAi)} ng/day'),
            ('Note', l.capNote),
            if (l.limitPpm != null) ...[('MDD', '${sig(toNum(lMdd))} mg/day'), ('Limit', '${sig(l.limitPpm)} ppm (${sig(l.limitPpb)} ppb)')],
          ]),
        ];
    }
  }

  void _export() {
    final s = _pdf();
    if (s.isEmpty) {
      showToast(context, 'Nothing to export yet - complete the inputs first.');
      return;
    }
    exportPdf(context, title: 'Nitrosamine AI Limits Report', sections: [
      ...s,
      PdfSection.text('Note', 'Limit (ppm) = AI (ng/day) / MDD (mg/day). Longer-term limits follow the EMA interim approach (13.3x / 6.7x, capped at 1.5 ug/day).'),
    ]);
  }

  Future<void> _pickInto(void Function(NitrosamineEntry) apply) async {
    final e = await showNitrosaminePicker(context);
    if (e != null) setState(() => apply(e));
  }

  Widget _pickButton(void Function(NitrosamineEntry) apply) =>
      OutlinedButton.icon(onPressed: () => _pickInto(apply), icon: const Icon(Icons.search, size: 16), label: const Text('Pick from FDA database'));

  @override
  Widget build(BuildContext context) => CalcScaffold(
        title: 'Nitrosamine AI Limits (ICH M7)',
        description: 'AI, LTL and multiple-nitrosamine limits',
        onExample: _example,
        onClear: _clear,
        onExportPdf: _export,
        tabs: TabsBar(tabs: nitrosamineTabs, index: tab, onChanged: (i) => setState(() => tab = i)),
        body: switch (tab) { 0 => _singleTab(), 1 => _multiTab(), _ => _ltlTab() },
      );

  Widget _singleTab() {
    final s = single;
    return Section(
      title: 'Single nitrosamine',
      subtitle: 'Limit (ppm) = acceptable intake (ng/day) / maximum daily dose (mg/day).',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _pickButton((e) { sAi = sig(e.ai); sName = nitrosamineShortName(e); }),
        if (sName.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Nitrosamine: $sName', style: const TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 12),
        Wrap(spacing: 16, runSpacing: 14, children: [
          SizedBox(width: 240, child: NumField(label: 'Acceptable intake (AI)', unit: 'ng/day', text: sAi, onChanged: (v) => setState(() { sAi = v; sName = ''; }))),
          SizedBox(width: 240, child: NumField(label: 'Maximum daily dose (MDD)', unit: 'mg/day', text: sMdd, onChanged: (v) => setState(() => sMdd = v))),
        ]),
        const SizedBox(height: 16),
        if (s == null) const Text('Enter an AI and an MDD greater than zero.') else Wrap(spacing: 12, runSpacing: 12, children: [
          SizedBox(width: 240, child: StatTile(label: 'Limit (ppm)', value: sig(s.ppm))),
          SizedBox(width: 240, child: StatTile(label: 'Limit (ppb)', value: sig(s.ppb))),
        ]),
      ]),
    );
  }

  Widget _multiTab() {
    final m = multi;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Section(
        title: 'Multiple nitrosamines',
        subtitle: 'Two or more nitrosamines in the same product. Choose how the limits are combined.',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 16, runSpacing: 14, children: [
            SizedBox(
              width: 340,
              child: KeyedDropdown<int>(label: 'Approach', value: mOption, items: const [0, 1, 2], itemLabel: (i) => multiOptionLabels[i], onChanged: (v) => setState(() => mOption = v ?? 0)),
            ),
            SizedBox(width: 220, child: NumField(label: 'Maximum daily dose (MDD)', unit: 'mg/day', text: mMdd, onChanged: (v) => setState(() => mMdd = v))),
          ]),
          const SizedBox(height: 14),
          NitrosamineRowsEditor(rows: mRows, option: mOption, onChanged: () => setState(() {})),
        ]),
      ),
      const SizedBox(height: 16),
      Section(title: 'Result', child: m == null ? const Text('Enter an MDD and at least two nitrosamines with an AI greater than zero.') : MultiOutput(m)),
    ]);
  }

  Widget _ltlTab() {
    final l = ltl;
    return Section(
      title: 'Longer-term limit',
      subtitle: 'Interim AI = AI x 13.3 (up to 12 months) or x 6.7 (over 12 months), capped at 1.5 ug/day unless a negative GLP-compliant EAT result lifts the cap.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _pickButton((e) => lAi = sig(e.ai)),
        const SizedBox(height: 12),
        Wrap(spacing: 16, runSpacing: 14, children: [
          SizedBox(width: 240, child: NumField(label: 'Acceptable intake (AI)', unit: 'ng/day', text: lAi, onChanged: (v) => setState(() => lAi = v))),
          SizedBox(width: 240, child: NumField(label: 'Maximum daily dose (MDD) - optional', unit: 'mg/day', text: lMdd, onChanged: (v) => setState(() => lMdd = v))),
          SizedBox(
            width: 280,
            child: KeyedDropdown<String>(
              label: 'Treatment duration',
              value: lDuration,
              items: _durations,
              itemLabel: (d) => d == ltlUpTo12Months ? 'Up to 12 months (13.3x)' : 'More than 12 months (6.7x)',
              onChanged: (v) => setState(() => lDuration = v ?? ltlUpTo12Months),
            ),
          ),
          SizedBox(
            width: 320,
            child: KeyedDropdown<String>(
              label: 'Exception',
              value: lException,
              items: _exceptions,
              itemLabel: (d) => d == ltlExceptionNone ? 'None - cap at 1.5 ug/day' : 'Negative GLP-compliant EAT (cap lifted)',
              onChanged: (v) => setState(() => lException = v ?? ltlExceptionNone),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        if (l == null) const Text('Enter an AI greater than zero.') else Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 12, runSpacing: 12, children: [
            SizedBox(width: 200, child: StatTile(label: 'Multiplier', value: '${sig(l.multiplier)}x')),
            SizedBox(width: 240, child: StatTile(label: 'AI x multiplier (ng/day)', value: sig(l.rawInterim))),
            SizedBox(width: 240, child: StatTile(label: 'Interim AI applied (ng/day)', value: sig(l.interimAi), verdict: l.wasCapped ? Verdict.warn : null)),
            SizedBox(width: 280, child: StatTile(label: 'Limit (ppm / ppb)', value: l.limitPpm == null ? 'Enter MDD' : '${sig(l.limitPpm)} / ${sig(l.limitPpb)}')),
          ]),
          const SizedBox(height: 10),
          Text(l.capNote, style: const TextStyle(fontSize: 12)),
        ]),
      ]),
    );
  }
}
