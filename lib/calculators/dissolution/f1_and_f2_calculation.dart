/// f1 & f2 Calculation: difference (f1) and similarity (f2) factors between a reference and a test dissolution
/// profile (3-12 time points, 6 / 12 / 24 dosage units, US FDA / EMA / manual point selection), with the
/// compliance checks of the LabQuants f1f2 service, a profile chart, study details and document control fields.
/// Logic: `f1f2_calc.dart` over `engines/f1f2.dart`.
library;

import 'package:flutter/material.dart';

import '../../ui/ui.dart';
import '../common/format.dart';
import '../common/keyed_dropdown.dart';
import '../common/xy_chart.dart';
import 'f1f2_calc.dart';
import 'f1f2_data_table.dart';
import 'f1f2_sample_data.dart';

const timePointChoices = [3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
const unitChoices = [6, 12, 24];

class _Detail {
  _Detail(this.label, this.value);
  String label, value;
}

List<_Detail> _defaultDetails() => [for (final l in ['Instrument ID', 'LNB/Raw data Ref.No.', 'Balance Id', 'Protocol / STP Number']) _Detail(l, '')];

class F1F2Screen extends StatefulWidget {
  const F1F2Screen({super.key});
  @override
  State<F1F2Screen> createState() => _State();
}

class _State extends State<F1F2Screen> {
  String product = 'Sample Product', code = '', component = '', date = '', labelClaim = '100';
  String refBatch = 'REF-2026-001', testBatch = 'TEST-2026-001';
  String analysedBy = '', sheetNo = '', effectiveDate = '';
  String mode = 'fda';
  bool hours = false;
  List<_Detail> details = _defaultDetails();
  int units = 12;
  List<F1F2Row> rows = f1f2Blank(6, 12);

  F1F2Result get result => computeF1F2(rows: rows, mode: mode, hours: hours);

  void _example(int u) => setState(() {
        units = u;
        rows = f1f2Sample(u);
      });

  void _clear() => setState(() {
        product = 'Sample Product';
        code = component = date = analysedBy = sheetNo = effectiveDate = '';
        labelClaim = '100';
        refBatch = 'REF-2026-001';
        testBatch = 'TEST-2026-001';
        mode = 'fda';
        hours = false;
        details = _defaultDetails();
        units = 12;
        rows = f1f2Blank(6, 12);
      });

  void _setPoints(int n) => setState(() {
        rows = n > rows.length
            ? [...rows, for (var i = rows.length; i < n; i++) F1F2Row(time: defaultTime(i), ref: List.filled(units, ''), test: List.filled(units, ''))]
            : rows.sublist(0, n);
      });

  void _setUnits(int n) => setState(() {
        units = n;
        List<String> fit(List<String> v) => v.length >= n ? v.sublist(0, n) : [...v, ...List.filled(n - v.length, '')];
        for (final r in rows) {
          r.ref = fit(r.ref);
          r.test = fit(r.test);
        }
      });

  void _export() {
    final r = result;
    if (r.stats.every((s) => !s.$1.has && !s.$2.has)) {
      showToast(context, 'Enter data for the reference and test profiles to export.');
      return;
    }
    exportPdf(context, title: 'Dissolution Profile Comparison (f1 & f2)', sections: [
      PdfSection.keyValue('Study details', [
        ('Product', product),
        if (code.isNotEmpty) ('Product code', code),
        if (component.isNotEmpty) ('Component', component),
        ('Label claim', labelClaim),
        ('Reference batch', refBatch),
        ('Test batch', testBatch),
        ('Dosage units', '$units'),
        for (final d in details) if (d.value.isNotEmpty) (d.label, d.value),
      ]),
      PdfSection.table('Mean dissolution (%)', [hours ? 'Time (h)' : 'Time (min)', 'Used', 'Reference mean', 'Reference % RSD', 'Test mean', 'Test % RSD'], [
        for (var i = 0; i < rows.length; i++)
          [rows[i].time, r.included[i] ? 'Yes' : 'No', fmt(r.stats[i].$1.mean), fmt(r.stats[i].$1.rsd), fmt(r.stats[i].$2.mean), fmt(r.stats[i].$2.rsd)],
      ]),
      PdfSection.keyValue('Factors', [
        ('Time points compared', '${r.compared}'),
        ('Guideline', r.guideline),
        ('f1 (difference factor)', r.f1 == null ? '-' : '${fmt(r.f1!)}  (${r.f1Status}, limit 0-15)'),
        ('f2 (similarity factor)', r.f2 == null ? '-' : '${fmt(r.f2!)}  (${r.f2Status}, limit 50-100)'),
      ]),
      PdfSection.text('Compliance checks', [for (final c in r.checks) '${c.requirement}: ${c.details}'].join('\n')),
      PdfSection.keyValue('Document control', [('Analysed by', analysedBy), ('Sheet No.', sheetNo), ('Effective date', effectiveDate)]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    return CalcScaffold(
      title: 'f1 & f2 Calculation',
      description: 'Difference and similarity factors between two profiles',
      extraActions: [OutlinedButton.icon(onPressed: () => _example(6), icon: const Icon(Icons.auto_fix_high, size: 16), label: const Text('6-unit example'))],
      onExample: () => _example(12),
      onClear: _clear,
      clearLabel: 'Reset',
      onExportPdf: _export,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _study(),
        const SizedBox(height: 16),
        _config(),
        const SizedBox(height: 16),
        Section(
          title: 'Reference batch % dissolved',
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            TextButton(onPressed: () => setState(() { for (final x in rows) { x.selected = true; } }), child: const Text('Select all')),
            TextButton(onPressed: () => setState(() { for (final x in rows) { x.selected = false; } }), child: const Text('Deselect all')),
          ]),
          subtitle: 'Use the checkboxes to choose the time points in Manual mode; US FDA and EMA pick them automatically.',
          child: F1F2DataTable(rows: rows, units: units, reference: true, stats: [for (final s in r.stats) s.$1], hours: hours, onChanged: () => setState(() {})),
        ),
        const SizedBox(height: 16),
        Section(title: 'Test batch % dissolved', child: F1F2DataTable(rows: rows, units: units, reference: false, stats: [for (final s in r.stats) s.$2], hours: hours, onChanged: () => setState(() {}))),
        const SizedBox(height: 16),
        _factors(r),
        const SizedBox(height: 16),
        _chart(r),
        const SizedBox(height: 16),
        _control(),
      ]),
    );
  }

  Widget _study() => Section(
        title: 'Study details',
        trailing: TextButton.icon(onPressed: () => setState(() => details.add(_Detail('New Field', ''))), icon: const Icon(Icons.add, size: 16), label: const Text('Add field')),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 14, runSpacing: 14, children: [
            SizedBox(width: 240, child: LabeledField(label: 'Product name', value: product, onChanged: (v) => setState(() => product = v))),
            SizedBox(width: 180, child: LabeledField(label: 'Product code', value: code, onChanged: (v) => setState(() => code = v))),
            SizedBox(width: 200, child: LabeledField(label: 'Component name', value: component, onChanged: (v) => setState(() => component = v))),
            SizedBox(width: 170, child: LabeledField(label: 'Date of analysis', value: date, hint: 'YYYY-MM-DD', onChanged: (v) => setState(() => date = v))),
            SizedBox(width: 140, child: NumField(label: 'Label claim', unit: '%', text: labelClaim, onChanged: (v) => setState(() => labelClaim = v))),
            SizedBox(width: 200, child: LabeledField(label: 'Reference batch', value: refBatch, onChanged: (v) => setState(() => refBatch = v))),
            SizedBox(width: 200, child: LabeledField(label: 'Test batch', value: testBatch, onChanged: (v) => setState(() => testBatch = v))),
          ]),
          const SizedBox(height: 14),
          for (var i = 0; i < details.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                SizedBox(width: 220, child: LabeledField(label: 'Field label', value: details[i].label, onChanged: (v) => details[i].label = v)),
                const SizedBox(width: 12),
                SizedBox(width: 280, child: LabeledField(label: details[i].label.isEmpty ? 'Value' : details[i].label, value: details[i].value, onChanged: (v) => details[i].value = v)),
                IconButton(tooltip: 'Remove field', onPressed: () => setState(() => details.removeAt(i)), icon: const Icon(Icons.close, size: 16)),
              ]),
            ),
        ]),
      );

  Widget _config() => Section(title: 'Configuration', child: Wrap(spacing: 14, runSpacing: 14, children: [
        SizedBox(width: 170, child: KeyedDropdown<int>(label: 'Number of time points', value: rows.length, items: timePointChoices, onChanged: (v) => _setPoints(v ?? 6))),
        SizedBox(
          width: 300,
          child: KeyedDropdown<int>(
            label: 'Number of dosage units',
            value: units,
            items: unitChoices,
            itemLabel: (n) => switch (n) { 6 => '6 Units (Screening / Low Power)', 12 => '12 Units (Standard FDA Guideline)', _ => '24 Units (Extended Study)' },
            onChanged: (v) => _setUnits(v ?? 12),
          ),
        ),
        SizedBox(width: 260, child: KeyedDropdown<String>(label: 'Guideline', value: mode, items: f1f2Modes, itemLabel: f1f2ModeLabel, onChanged: (v) => setState(() => mode = v ?? 'fda'))),
        SizedBox(width: 160, child: KeyedDropdown<String>(label: 'Time unit', value: hours ? 'Hours' : 'Minutes', items: const ['Minutes', 'Hours'], onChanged: (v) => setState(() => hours = v == 'Hours'))),
      ]));

  Widget _factors(F1F2Result r) {
    Verdict? v(String? s) => s == 'Pass' ? Verdict.pass : (s == 'Fail' ? Verdict.fail : null);
    BannerKind kind(F1F2Check c) => switch (c.type) { 'error' => BannerKind.error, 'warning' => BannerKind.warning, 'success' => BannerKind.success, _ => BannerKind.info };
    return Section(
      title: 'Similarity factors',
      subtitle: 'f1 <= 15 and 50 <= f2 <= 100 indicate similar profiles.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 12, runSpacing: 12, children: [
          SizedBox(width: 260, child: StatTile(label: 'f2 (similarity factor)', value: r.f2 == null ? '-' : fmt(r.f2!), verdict: v(r.f2Status))),
          SizedBox(width: 260, child: StatTile(label: 'f1 (difference factor)', value: r.f1 == null ? '-' : fmt(r.f1!), verdict: v(r.f1Status))),
          SizedBox(width: 200, child: StatTile(label: 'Time points compared', value: '${r.compared}')),
        ]),
        const SizedBox(height: 12),
        for (final c in r.checks) Padding(padding: const EdgeInsets.only(bottom: 6), child: InfoBanner('${c.requirement}: ${c.details}', kind: kind(c))),
        for (var i = 0; i < rows.length; i++)
          if (r.reasons[i] != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: InfoBanner('Time point ${i + 1} (${rows[i].time} ${hours ? 'h' : 'min'}) left out: ${r.reasons[i]}', kind: BannerKind.warning)),
      ]),
    );
  }

  Widget _chart(F1F2Result r) {
    final ref = <(double, double)>[], test = <(double, double)>[];
    for (var i = 0; i < rows.length; i++) {
      final t = parseNum(rows[i].time);
      if (t == null || !r.included[i]) continue;
      if (r.stats[i].$1.has) ref.add((t, r.stats[i].$1.mean));
      if (r.stats[i].$2.has) test.add((t, r.stats[i].$2.mean));
    }
    return Section(
      title: 'Dissolution profiles',
      child: ref.isEmpty && test.isEmpty
          ? const Text('Enter dissolution data to see the profiles.')
          : XYChart(
              xLabel: hours ? 'Time (hours)' : 'Time (minutes)',
              yLabel: 'Drug dissolved (%)',
              hLine: (y: 85.0, label: 'Guidance 85 %'),
              series: [
                ChartSeries(name: 'Reference', color: const Color(0xFF0369A1), points: ref, line: ref),
                ChartSeries(name: 'Test', color: const Color(0xFFBE185D), points: test, line: test),
              ],
            ),
    );
  }

  Widget _control() => Section(title: 'Document control', child: Wrap(spacing: 14, runSpacing: 14, children: [
        SizedBox(width: 240, child: LabeledField(label: 'Analysed by', value: analysedBy, onChanged: (v) => setState(() => analysedBy = v))),
        SizedBox(width: 160, child: LabeledField(label: 'Sheet No.', value: sheetNo, onChanged: (v) => setState(() => sheetNo = v))),
        SizedBox(width: 180, child: LabeledField(label: 'Effective date', value: effectiveDate, hint: 'YYYY-MM-DD', onChanged: (v) => setState(() => effectiveDate = v))),
      ]));
}
