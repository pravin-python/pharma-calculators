/// Karl Fischer Water Content: standardise the KF reagent (factor from replicates, %RSD against a limit) and
/// compute the water content of a sample. Two tabs, live results from `engines/karl_fischer.dart`.
library;

import 'package:flutter/material.dart';

import '../../engines/karl_fischer.dart';
import '../../ui/ui.dart';
import '../common/format.dart';

const _standardLabels = {
  KfStandardType.pureWater: 'Pure water (100 %)',
  KfStandardType.sodiumTartrate: 'Sodium tartrate (15.66 %)',
  KfStandardType.custom: 'Custom standard',
};

class KarlFischerScreen extends StatefulWidget {
  const KarlFischerScreen({super.key});
  @override
  State<KarlFischerScreen> createState() => _KarlFischerScreenState();
}

class _KarlFischerScreenState extends State<KarlFischerScreen> {
  int tab = 0;

  // Standardization.
  KfStandardType type = KfStandardType.sodiumTartrate;
  String customPercent = '';
  String rsdLimit = txt(kfDefaultRsdLimit);
  List<List<String>> reps = _blankReps();

  // Water content. [factorInput] is what the analyst typed; until then a passing standardization's mean is used.
  KfSampleUnit unit = KfSampleUnit.mg;
  String sample = '', titrant = '', blank = '';
  String? factorInput;

  static List<List<String>> _blankReps() => [for (var i = 0; i < 3; i++) ['', '']];

  KfStandardizationResult get _std => kfStandardize(
        type, parseNum(customPercent), parseNum(rsdLimit), [for (final r in reps) KfPoint(parseNum(r[0]), parseNum(r[1]))]);

  String _copiedFactor(KfStandardizationResult s) => !s.empty && (s.pass ?? false) ? s.meanText ?? '' : '';

  KfWaterResult _water(String factor) => kfWaterContent(
      unit: unit, sample: parseNum(sample), titrant: parseNum(titrant), blank: parseNum(blank), factor: parseNum(factor));

  void _example() => setState(() {
        type = KfStandardType.sodiumTartrate;
        customPercent = '';
        rsdLimit = '2';
        reps = [['100.2', '6.31'], ['99.8', '6.28'], ['101.0', '6.36']];
        unit = KfSampleUnit.mg;
        sample = '500';
        titrant = '2.10';
        blank = '0.05';
        factorInput = null;
      });

  void _clear() => setState(() {
        type = KfStandardType.sodiumTartrate;
        customPercent = '';
        rsdLimit = txt(kfDefaultRsdLimit);
        reps = _blankReps();
        unit = KfSampleUnit.mg;
        sample = titrant = blank = '';
        factorInput = null;
      });

  void _export() {
    final s = _std;
    final factor = factorInput ?? _copiedFactor(s);
    final w = _water(factor);
    if (s.empty && !w.ok) {
      showToast(context, 'Enter some data to export.');
      return;
    }
    exportPdf(context, title: 'Karl Fischer Water Content Report', sections: [
      PdfSection.keyValue('Standard', [
        ('Water standard', _standardLabels[type]!),
        ('Water content of standard (%)', fmt(kfStandardPercent(type, parseNum(customPercent)), 2)),
        ('RSD limit (%)', fmt(parseNum(rsdLimit) ?? kfDefaultRsdLimit, 2)),
      ]),
      if (!s.empty) ...[
        PdfSection.table('Standardization replicates', ['#', 'Weight (mg)', 'Volume (mL)', 'Factor (mg/mL)'],
            [for (var i = 0; i < reps.length; i++) ['${i + 1}', reps[i][0], reps[i][1], fmt(s.factors[i], 4)]]),
        PdfSection.keyValue('Standardization result', [
          ('Mean factor (mg/mL)', s.meanText ?? '-'),
          ('SD', fmt(s.sd, 4)),
          ('% RSD', fmt(s.rsd)),
          ('Verdict', (s.pass ?? false) ? 'Pass' : 'Fail'),
        ]),
      ],
      if (w.ok)
        PdfSection.keyValue('Water content', [
          ('Sample weight', '$sample ${unit.name}'),
          ('Titrant volume (mL)', titrant),
          ('Blank volume (mL)', blank.isEmpty ? '0' : blank),
          ('KF factor (mg/mL)', factor),
          ('Net titrant volume (mL)', fmt(w.net, 3)),
          ('Water content (% w/w)', fmt(w.result, 3)),
        ]),
      PdfSection.text('Formula', 'Factor = water (mg) / volume (mL); Water (%) = (V - blank) x F / sample (mg) x 100'),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = _std;
    return CalcScaffold(
      title: 'Karl Fischer Water Content',
      description: 'KF factor and water % with replicates',
      onExample: _example,
      onClear: _clear,
      onExportPdf: _export,
      tabs: TabsBar(tabs: const ['Standardization', 'Water content'], index: tab, onChanged: (i) => setState(() => tab = i)),
      body: tab == 0 ? _standardizationInputs() : _waterInputs(s),
      result: tab == 0 ? _standardizationResult(s) : _waterResult(s),
    );
  }

  Widget _standardizationInputs() => Column(children: [
        Section(title: 'Standard', child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: DropdownField<KfStandardType>(
            label: 'Water standard', value: type, items: KfStandardType.values,
            itemLabel: (t) => _standardLabels[t]!, onChanged: (v) => setState(() => type = v ?? type))),
          if (type == KfStandardType.custom) ...[
            const SizedBox(width: 16),
            Expanded(child: NumField(label: 'Water content of standard', unit: '%', text: customPercent, onChanged: (v) => setState(() => customPercent = v))),
          ],
          const SizedBox(width: 16),
          Expanded(child: NumField(label: 'RSD limit', unit: '%', text: rsdLimit, onChanged: (v) => setState(() => rsdLimit = v))),
        ])),
        const SizedBox(height: 16),
        Section(
          title: 'Standardization replicates (${reps.length})',
          subtitle: 'Factor = water (mg) / volume (mL)',
          child: DataGrid(
            columns: const [GridColumn('Standard weight', unit: 'mg'), GridColumn('Titrant volume', unit: 'mL')],
            rows: reps, minRows: 1, addLabel: 'Add replicate',
            onChanged: (r) => setState(() => reps = r),
          ),
        ),
      ]);

  Widget _standardizationResult(KfStandardizationResult s) {
    if (s.empty) return const Section(title: 'Standardization result', child: Text('Enter at least one replicate (weight and a positive volume).'));
    final pass = s.pass ?? false;
    final limit = parseNum(rsdLimit) ?? kfDefaultRsdLimit;
    return Section(title: 'Standardization result', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: StatTile(label: 'Mean factor (mg/mL)', value: s.meanText ?? '-')),
        const SizedBox(width: 8),
        Expanded(child: StatTile(label: 'SD', value: fmt(s.sd, 4))),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: StatTile(label: '% RSD', value: fmt(s.rsd), unit: '%', verdict: pass ? Verdict.pass : Verdict.fail)),
        const SizedBox(width: 8),
        Expanded(child: StatTile(label: 'Limit', value: '<= ${txt(limit)}', unit: '%')),
      ]),
      const SizedBox(height: 12),
      Text('Factors (mg/mL): ${[for (var i = 0; i < s.factors.length; i++) '#${i + 1} ${fmt(s.factors[i], 4)}'].join('   ')}'),
      const SizedBox(height: 12),
      InfoBanner(pass ? 'The mean factor is used in the Water content tab.' : 'RSD is above the limit - repeat the standardization.',
          kind: pass ? BannerKind.success : BannerKind.error),
    ]));
  }

  Widget _waterInputs(KfStandardizationResult s) {
    final copied = _copiedFactor(s);
    return Section(title: 'Sample', subtitle: 'Water (%) = (V - blank) x F / sample (mg) x 100', child: Column(children: [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: NumField(label: 'Sample weight', text: sample, onChanged: (v) => setState(() => sample = v))),
        const SizedBox(width: 16),
        Expanded(child: DropdownField<KfSampleUnit>(label: 'Unit', value: unit, items: KfSampleUnit.values, itemLabel: (u) => u.name, onChanged: (v) => setState(() => unit = v ?? unit))),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: NumField(label: 'Titrant volume (V)', unit: 'mL', text: titrant, onChanged: (v) => setState(() => titrant = v))),
        const SizedBox(width: 16),
        Expanded(child: NumField(label: 'Blank volume (optional)', unit: 'mL', text: blank, onChanged: (v) => setState(() => blank = v))),
      ]),
      const SizedBox(height: 14),
      NumField(
        label: 'KF factor (F)', unit: 'mg/mL', text: factorInput ?? copied,
        hint: copied.isEmpty ? 'Standardize first or type it' : null,
        onChanged: (v) => setState(() => factorInput = v),
      ),
    ]));
  }

  Widget _waterResult(KfStandardizationResult s) {
    final w = _water(factorInput ?? _copiedFactor(s));
    return Section(title: 'Result', child: w.ok
        ? Row(children: [
            Expanded(child: StatTile(label: 'Net titrant volume', value: fmt(w.net, 3), unit: 'mL')),
            const SizedBox(width: 8),
            Expanded(child: StatTile(label: 'Water content (% w/w)', value: fmt(w.result, 3), unit: '%')),
          ])
        : const Text('Enter a sample weight above zero, the titrant volume and the KF factor to see the result.'));
  }
}
