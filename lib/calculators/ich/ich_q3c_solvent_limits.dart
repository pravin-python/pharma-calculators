/// ICH Q3C Solvent Limits: PDE based concentration limits for residual solvents. Tabs pick the approach
/// (Option 1 fixed table, Option 2a product dose, Option 2b ingredient summation with pass / fail per solvent).
/// Engine: `engines/ich_q3c.dart`; the 63-solvent catalog is searchable by name and class.
library;

import 'package:flutter/material.dart';

import '../../engines/ich_q3c.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import '../common/keyed_dropdown.dart';
import 'catalog_picker.dart';
import 'component_matrix.dart';

const q3cOptions = ['option1', 'option2a', 'option2b'];
const q3cTabs = ['Option 1 - fixed limits', 'Option 2a - product limits', 'Option 2b - ingredient summation'];
const _optionHint = [
  'Fixed table limits in ppm (assumes a 10 g daily intake).',
  'Adjusts the ppm limit to the actual daily dose: limit = PDE / dose x 1000.',
  'Totals the solvent each formulation component brings into the daily dose and compares it with the PDE.',
];
const _optionName = ['Option 1 (Fixed Limit)', 'Option 2a (Product Limit)', 'Option 2b (Ingredient Summation)'];

/// Example: paracetamol tablets assessed by ingredient summation.
const q3cExampleSolvents = ['Methanol', 'Acetonitrile', 'Ethanol', 'Benzene'];
const q3cExampleDose = '2';

List<ComponentRow> q3cExampleComponents() => [
      ComponentRow(name: 'Drug substance', weight: '0.5', levels: {'Methanol': '1500', 'Acetonitrile': '200', 'Ethanol': '800', 'Benzene': '0.2'}),
      ComponentRow(name: 'Excipient blend', weight: '1.5', levels: {'Methanol': '100', 'Acetonitrile': '0', 'Ethanol': '2500', 'Benzene': ''}),
    ];

class IchQ3cScreen extends StatefulWidget {
  const IchQ3cScreen({super.key});
  @override
  State<IchQ3cScreen> createState() => _State();
}

class _State extends State<IchQ3cScreen> {
  String product = '', dose = '', unit = 'g';
  int option = 1;
  List<String> solvents = [];
  List<ComponentRow> comps = [ComponentRow(name: 'Component 1')];

  bool get summation => option == 2;
  String get effDose => option == 0 ? '10' : dose;

  Q3cResult get result => calcQ3c(Q3cInput(
        dose: effDose,
        option: q3cOptions[option],
        unit: unit,
        solvents: solvents,
        components: summation ? [for (final c in comps) Q3cComponentInput(name: c.name, raw: c.weight, concs: c.levels)] : null,
      ));

  void _example() => setState(() {
        product = 'Paracetamol Tablets 500 mg';
        option = 2;
        unit = 'g';
        dose = q3cExampleDose;
        solvents = List.of(q3cExampleSolvents);
        comps = q3cExampleComponents();
      });

  void _clear() => setState(() {
        product = dose = '';
        option = 1;
        unit = 'g';
        solvents = [];
        comps = [ComponentRow(name: 'Component 1')];
      });

  List<List<String>> _limitRows(Q3cResult r) => [
        for (final x in r.results)
          [
            x.solvent.name,
            '${x.solvent.cls}',
            x.pde == null ? 'N/A (Class 1)' : sig(x.pde),
            sig(x.limit),
            if (summation) ...[sig(x.actual), sig(x.intake), x.pass ? 'Pass' : 'Fail'],
          ],
      ];

  List<String> get _limitHeads => ['Solvent', 'Class', 'PDE (mg/day)', 'Limit (ppm)', if (summation) ...['Actual (ppm)', 'Intake (mg/day)', 'Status']];

  void _export() {
    final r = result;
    if (!r.ok || solvents.isEmpty) {
      showToast(context, r.ok ? 'Select at least one solvent to export.' : r.error!);
      return;
    }
    exportPdf(context, title: 'ICH Q3C Solvent Limit Assessment', sections: [
      PdfSection.keyValue('Assessment Summary', [
        ('Product name', product.isEmpty ? 'N/A' : product),
        ('Daily dose', '$effDose ${summation ? unit : 'g'}/day'),
        ('Assessment approach', _optionName[option]),
        if (summation) ('Overall status', r.failed == 0 ? 'PASS' : 'FAIL'),
      ]),
      PdfSection.table('Solvent Limits', _limitHeads, _limitRows(r)),
      if (summation)
        for (final x in r.results)
          if (x.contributions.isNotEmpty)
            PdfSection.table('Intake breakdown - ${x.solvent.name}', ['Component', 'Intake (mg/day)'], [for (final e in x.contributions.entries) [e.key, sig(e.value)]]),
      PdfSection.text('Note', 'Product ppm = (Total Intake mg x 1000) / Total Dose. Class 1 solvents keep their fixed table limit.'),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    return CalcScaffold(
      title: 'ICH Q3C Solvent Limits',
      description: 'PDE, concentration limits and Option 1 / Option 2',
      onExample: _example,
      onClear: _clear,
      onExportPdf: _export,
      tabs: TabsBar(tabs: q3cTabs, index: option, onChanged: (i) => setState(() => option = i)),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _approach(),
        const SizedBox(height: 16),
        Section(
          title: 'Select solvents',
          subtitle: '${solvents.length} selected of ${q3cSolvents.length}',
          child: CatalogPicker(
            searchHint: 'Search solvents',
            groups: const ['1', '2', '3'],
            selected: solvents,
            onChanged: (v) => setState(() => solvents = v),
            items: [
              for (final s in q3cSolvents)
                PickerItem(
                  id: s.name,
                  label: s.name,
                  group: '${s.cls}',
                  tooltip: 'Class ${s.cls} - PDE ${s.pde ?? 'N/A'} mg/day - ${sig(s.limit)} ppm${s.concern == null ? '' : ' - ${s.concern}'}',
                ),
            ],
            tagPrefix: 'C',
          ),
        ),
        if (summation) ...[const SizedBox(height: 16), _components()],
        const SizedBox(height: 16),
        _limits(r),
      ]),
    );
  }

  Widget _approach() => Section(title: 'Assessment approach', subtitle: _optionHint[option], child: Wrap(spacing: 16, runSpacing: 14, children: [
        SizedBox(width: 260, child: LabeledField(label: 'Product name (optional)', value: product, hint: 'e.g. Paracetamol Tablets 500 mg', onChanged: (v) => setState(() => product = v))),
        SizedBox(
          width: 200,
          child: option == 0
              ? LabeledField(label: 'Daily dose (g/day)', value: '10', enabled: false, onChanged: (_) {})
              : NumField(label: summation ? 'Maximum daily intake' : 'Daily dose', unit: summation ? unit : 'g/day', text: dose, hint: 'e.g. 2.5', onChanged: (v) => setState(() => dose = v)),
        ),
        if (summation)
          SizedBox(
            width: 300,
            child: KeyedDropdown<String>(
              label: 'Component weights entered as',
              value: unit,
              items: const ['g', 'mg'],
              itemLabel: (u) => u == 'g' ? 'Weight per unit (g), scaled to the dose' : 'Mass in the daily dose (mg)',
              onChanged: (v) => setState(() => unit = v ?? 'g'),
            ),
          ),
      ]));

  Widget _components() {
    final total = comps.fold<double>(0, (a, c) => a + (parseNum(c.weight) ?? 0));
    return Section(
      title: 'Formulation components',
      subtitle: 'Residual solvent of each component, in ppm. Blank counts as zero.',
      child: solvents.isEmpty
          ? const Text('Select solvents above first.')
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ComponentMatrix(
                rows: comps,
                keys: solvents,
                weightTitle: unit == 'g' ? 'Weight / unit (g)' : 'Mass (mg)',
                keyTitle: (s) => '$s (ppm)',
                onChanged: (v) => setState(() => comps = v),
              ),
              Padding(padding: const EdgeInsets.only(top: 8), child: Text('Total ${unit == 'g' ? 'unit weight' : 'mass'}: ${sig(total)} $unit')),
            ]),
    );
  }

  Widget _limits(Q3cResult r) => Section(
        title: 'Solvent limits',
        subtitle: 'Product ppm = (total intake mg x 1000) / daily dose',
        child: !r.ok
            ? Text(r.error!)
            : solvents.isEmpty
                ? const Text('Select at least one solvent.')
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 12, runSpacing: 12, children: [
                      SizedBox(width: 180, child: StatTile(label: 'Solvents assessed', value: '${r.results.length}')),
                      if (summation) SizedBox(width: 180, child: StatTile(label: 'Pass', value: '${r.passed}')),
                      if (summation) SizedBox(width: 180, child: StatTile(label: 'Fail', value: '${r.failed}', verdict: r.failed > 0 ? Verdict.fail : null)),
                    ]),
                    const SizedBox(height: 12),
                    ResultTable(headers: _limitHeads, rows: _limitRows(r)),
                    for (final x in r.results)
                      if (x.contributions.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('${x.solvent.name}: ${x.contributions.entries.map((e) => '${e.key} ${sig(e.value)} mg').join('  |  ')}', style: const TextStyle(fontSize: 12)),
                        ),
                  ]),
      );
}
