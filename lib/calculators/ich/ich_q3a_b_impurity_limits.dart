/// ICH Q3A/B Impurity Limits: reporting, identification and qualification thresholds for the drug substance
/// (ICH Q3A) and drug product (ICH Q3B R2) from the maximum daily dose, with the worksheet header fields
/// (product, free-form detail fields, prepared by / sheet no. / effective date). Logic: `q3ab_limits.dart`.
library;

import 'package:flutter/material.dart';

import '../../ui/ui.dart';
import '../common/format.dart';
import 'q3ab_limits.dart';

const String defaultDailyDose = '1000';

class _Detail {
  _Detail(this.label, this.value);
  String label, value;
}

List<_Detail> _defaultDetails() => [for (final l in ['Instrument ID', 'LNB Ref No', 'Balance ID', 'Protocol Number']) _Detail(l, '')];

class IchQ3abScreen extends StatefulWidget {
  const IchQ3abScreen({super.key});
  @override
  State<IchQ3abScreen> createState() => _State();
}

class _State extends State<IchQ3abScreen> {
  String drug = '', dose = defaultDailyDose, preparedBy = '', sheetNo = '', effectiveDate = '';
  List<_Detail> details = _defaultDetails();

  Q3abLimits? get limits => q3abLimits(parseNum(dose));

  void _example() => setState(() {
        drug = 'Paracetamol Tablets 500 mg';
        dose = '500';
        preparedBy = 'Analyst A';
        sheetNo = 'SHT-001';
        effectiveDate = '2026-01-01';
        details = _defaultDetails()
          ..[0].value = 'HPLC-07'
          ..[3].value = 'PRT-2026-014';
      });

  void _clear() => setState(() {
        drug = preparedBy = sheetNo = effectiveDate = '';
        dose = defaultDailyDose;
        details = _defaultDetails();
      });

  String _p(Q3abThreshold t) => '${sig(t.value)} %';

  void _export() {
    final l = limits;
    if (l == null) {
      showToast(context, 'Enter a daily dose greater than zero to export.');
      return;
    }
    exportPdf(context, title: 'Impurity Specification Limit Calculation Sheet (ICH Q3A & Q3B R2)', sections: [
      PdfSection.keyValue('Product and Analysis Details', [
        ('Drug name', drug.isEmpty ? 'N/A' : drug),
        ('Maximum daily dose (MDD)', '$dose mg'),
        ('Dose category', l.doseCategory),
        for (final d in details) if (d.value.isNotEmpty) (d.label, d.value),
      ]),
      PdfSection.table('Impurity Thresholds', ['Threshold type', 'Drug Substance (ICH Q3A)', 'Drug Product (ICH Q3B R2)'], [
        ['Reporting', _p(l.substance.reporting), _p(l.product.reporting)],
        ['Identification', _p(l.substance.identification), _p(l.product.identification)],
        ['Qualification', _p(l.substance.qualification), _p(l.product.qualification)],
      ]),
      PdfSection.table('Calculation basis', ['Item', 'Formula'], [
        ['Substance identification', l.substance.identification.formula],
        ['Substance qualification', l.substance.qualification.formula],
        ['Product identification', l.product.identification.formula],
        ['Product qualification', l.product.qualification.formula],
      ]),
      PdfSection.keyValue('Document control', [('Prepared by', preparedBy), ('Sheet No.', sheetNo), ('Effective date', effectiveDate)]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = limits;
    return CalcScaffold(
      title: 'ICH Q3A/B Impurity Limits',
      description: 'Reporting, identification and qualification thresholds',
      onExample: _example,
      onClear: _clear,
      clearLabel: 'Reset Worksheet',
      onExportPdf: _export,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _details(),
        const SizedBox(height: 16),
        _thresholds(l),
        const SizedBox(height: 16),
        _basis(l),
        const SizedBox(height: 16),
        _control(),
      ]),
    );
  }

  Widget _details() => Section(
        title: 'Product and Analysis Details',
        trailing: TextButton.icon(onPressed: () => setState(() => details.add(_Detail('New Field', ''))), icon: const Icon(Icons.add, size: 16), label: const Text('Add Field')),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 16, runSpacing: 14, children: [
            SizedBox(width: 300, child: LabeledField(label: 'Drug name', value: drug, onChanged: (v) => setState(() => drug = v))),
            SizedBox(width: 220, child: NumField(label: 'Maximum daily dose (MDD)', unit: 'mg', text: dose, onChanged: (v) => setState(() => dose = v))),
          ]),
          const SizedBox(height: 14),
          for (var i = 0; i < details.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                SizedBox(width: 220, child: LabeledField(label: 'Field label', value: details[i].label, onChanged: (v) => details[i].label = v)),
                const SizedBox(width: 12),
                SizedBox(width: 300, child: LabeledField(label: details[i].label.isEmpty ? 'Value' : details[i].label, value: details[i].value, onChanged: (v) => details[i].value = v)),
                IconButton(tooltip: 'Remove field', onPressed: () => setState(() => details.removeAt(i)), icon: const Icon(Icons.close, size: 16)),
              ]),
            ),
        ]),
      );

  Widget _thresholds(Q3abLimits? l) => Section(
        title: 'Impurity Thresholds',
        subtitle: l == null ? null : 'Maximum daily dose ${dose.trim()} mg (${l.doseCategory})',
        child: l == null
            ? const Text('Enter a maximum daily dose greater than zero.')
            : ResultTable(headers: const ['Threshold type', 'Drug Substance (ICH Q3A)', 'Drug Product (ICH Q3B R2)'], rows: [
                ['Reporting Threshold', _p(l.substance.reporting), _p(l.product.reporting)],
                ['Identification Threshold', _p(l.substance.identification), _p(l.product.identification)],
                ['Qualification Threshold', _p(l.substance.qualification), _p(l.product.qualification)],
              ]),
      );

  Widget _basis(Q3abLimits? l) => Section(
        title: 'Calculation basis',
        child: l == null
            ? const Text('-')
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Drug Substance (Q3A)', style: TextStyle(fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
                _formula('Identification', l.substance.identification.formula),
                _formula('Qualification', l.substance.qualification.formula),
                const SizedBox(height: 12),
                Text('Drug Product (Q3B R2)', style: TextStyle(fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
                _formula('Identification', l.product.identification.formula),
                _formula('Qualification', l.product.qualification.formula),
              ]),
      );

  Widget _formula(String label, String f) => Padding(padding: const EdgeInsets.only(top: 6), child: Text('$label: $f', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5)));

  Widget _control() => Section(title: 'Document control', child: Wrap(spacing: 16, runSpacing: 14, children: [
        SizedBox(width: 240, child: LabeledField(label: 'Prepared by', value: preparedBy, onChanged: (v) => setState(() => preparedBy = v))),
        SizedBox(width: 160, child: LabeledField(label: 'Sheet No.', value: sheetNo, onChanged: (v) => setState(() => sheetNo = v))),
        SizedBox(width: 180, child: LabeledField(label: 'Effective date', value: effectiveDate, hint: 'YYYY-MM-DD', onChanged: (v) => setState(() => effectiveDate = v))),
      ]));
}
