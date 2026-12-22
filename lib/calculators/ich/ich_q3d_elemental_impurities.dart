/// ICH Q3D Elemental Impurities: PDE based concentration limits per route (oral / parenteral / inhalation).
/// Tabs pick the approach: Option 1 (fixed 10 g dose), 2a (product dose), 2b (ingredient summation) and
/// 3 (finished-product measurement). Engine: `engines/ich_q3d.dart`; 24 elements, pre-selected by route.
library;

import 'package:flutter/material.dart';

import '../../engines/ich_q3d.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import '../common/keyed_dropdown.dart';
import 'catalog_picker.dart';
import 'component_matrix.dart';

const q3dRoutes = ['oral', 'parenteral', 'inhalation'];
const q3dOptions = ['option1', 'option2a', 'option2b', 'option3'];
const q3dTabs = ['Option 1', 'Option 2a', 'Option 2b', 'Option 3'];
const _optionHint = [
  'Standard limits based on a 10 g maximum daily dose (concentration limit = PDE / 10 g).',
  'Calculated limits based on the actual daily dose of the drug product (PDE / daily dose).',
  'Ingredient summation: component-by-component mass balance against the PDE.',
  'Finished product analysis: measured element concentrations against the PDE intake.',
];
const _optionName = ['Option 1 (Fixed Limit)', 'Option 2a (Product Limit)', 'Option 2b (Ingredient Summation)', 'Option 3 (Finished Product Analysis)'];

/// Elements required for each route (ICH Q3D risk assessment).
const Map<String, List<String>> q3dRequired = {
  'oral': ['Cd', 'Pb', 'As', 'Hg', 'Co', 'V', 'Ni'],
  'parenteral': ['Cd', 'Pb', 'As', 'Hg', 'Co', 'V', 'Ni', 'Li', 'Sb', 'Cu'],
  'inhalation': ['Cd', 'Pb', 'As', 'Hg', 'Co', 'V', 'Ni', 'Li', 'Sb', 'Ba', 'Mo', 'Cu', 'Sn', 'Cr'],
};

/// Example data for the active option (oral route, paracetamol tablets).
const q3dExampleDose = '2.5';
const q3dExampleMeasured = {'Pb': '0.8', 'Cd': '0.3', 'As': '1.2', 'Hg': '0.2', 'Co': '4', 'V': '20', 'Ni': '30'};

List<ComponentRow> q3dExampleComponents() => [
      ComponentRow(name: 'Drug substance', weight: '0.5', levels: {'Pb': '1', 'Cd': '0.2', 'As': '0.5', 'Hg': '0.1', 'Co': '2', 'V': '5', 'Ni': '10'}),
      ComponentRow(name: 'Excipient blend', weight: '2', levels: {'Pb': '0.5', 'Cd': '0.1', 'As': '0.3', 'Hg': '0.05', 'Co': '0.5', 'V': '1', 'Ni': '5'}),
    ];

class IchQ3dScreen extends StatefulWidget {
  const IchQ3dScreen({super.key});
  @override
  State<IchQ3dScreen> createState() => _State();
}

class _State extends State<IchQ3dScreen> {
  String product = '', dose = '', route = 'oral';
  int option = 1;
  List<String> elements = List.of(q3dRequired['oral']!);
  List<ComponentRow> comps = [ComponentRow(name: 'Component 1')];
  Map<String, String> measured = {};

  bool get summation => option == 2;
  bool get measuring => option == 3;
  bool get showPassFail => summation || measuring;
  String get effDose => option == 0 ? '10' : dose;

  Q3dResult get result => calcQ3d(Q3dInput(
        option: q3dOptions[option],
        route: route,
        dose: effDose,
        elements: elements,
        components: summation ? [for (final c in comps) Q3dComponentInput(name: c.name, wt: c.weight, concs: c.levels)] : null,
        measured: measuring ? measured : null,
      ));

  void _example() => setState(() {
        product = 'Paracetamol Tablets 500 mg';
        route = 'oral';
        elements = List.of(q3dRequired['oral']!);
        dose = option == 0 ? '' : q3dExampleDose;
        if (summation) comps = q3dExampleComponents();
        if (measuring) measured = Map.of(q3dExampleMeasured);
      });

  void _clear() => setState(() {
        product = dose = '';
        route = 'oral';
        option = 1;
        elements = List.of(q3dRequired['oral']!);
        comps = [ComponentRow(name: 'Component 1')];
        measured = {};
      });

  List<String> get _heads => ['Element', 'Class', 'PDE (ug/day)', 'Limit (ug/g)', if (showPassFail) ...['Actual (ug/g)', 'Intake (ug/day)', 'Status']];

  List<List<String>> _rows(Q3dResult r) => [
        for (final x in r.results)
          [
            x.element,
            findQ3dElement(x.element)?.cls ?? '',
            sig(x.pde),
            sig(x.limit),
            if (showPassFail) ...[sig(x.actual), sig(x.intake), x.pass ? 'Pass' : 'Fail'],
          ],
      ];

  void _export() {
    final r = result;
    if (!r.ok || elements.isEmpty) {
      showToast(context, r.ok ? 'Select at least one element to export.' : r.error!);
      return;
    }
    exportPdf(context, title: 'ICH Q3D Elemental Impurities Assessment', sections: [
      PdfSection.keyValue('Assessment Summary', [
        ('Product name', product.isEmpty ? 'N/A' : product),
        ('Route of administration', route),
        ('Assessment approach', _optionName[option]),
        (summation ? 'Maximum daily intake' : 'Daily dose', '$effDose g/day'),
        if (showPassFail) ('Overall status', r.failed == 0 ? 'PASS' : 'FAIL'),
      ]),
      PdfSection.table('Elemental Impurity Limits', _heads, _rows(r)),
      if (summation)
        for (final x in r.results)
          if (x.contributions.isNotEmpty)
            PdfSection.table('Intake breakdown - ${x.element}', ['Component', 'Intake (ug/day)'], [for (final e in x.contributions.entries) [e.key, sig(e.value)]]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    return CalcScaffold(
      title: 'ICH Q3D Elemental Impurities',
      description: 'PDE-based limits per route, J-value and control threshold',
      onExample: _example,
      onClear: _clear,
      onExportPdf: _export,
      tabs: TabsBar(tabs: q3dTabs, index: option, onChanged: (i) => setState(() => option = i)),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _approach(),
        const SizedBox(height: 16),
        _picker(),
        if (summation) ...[const SizedBox(height: 16), _components()],
        if (measuring) ...[const SizedBox(height: 16), _measured()],
        const SizedBox(height: 16),
        _limits(r),
      ]),
    );
  }

  Widget _approach() => Section(title: 'Route and assessment option', subtitle: _optionHint[option], child: Wrap(spacing: 16, runSpacing: 14, children: [
        SizedBox(
          width: 200,
          child: KeyedDropdown<String>(
            label: 'Route of administration',
            value: route,
            items: q3dRoutes,
            itemLabel: (r) => r[0].toUpperCase() + r.substring(1),
            onChanged: (v) => setState(() {
              route = v ?? 'oral';
              elements = List.of(q3dRequired[route]!);
            }),
          ),
        ),
        SizedBox(width: 260, child: LabeledField(label: 'Product name (optional)', value: product, hint: 'e.g. Paracetamol Tablets 500 mg', onChanged: (v) => setState(() => product = v))),
        SizedBox(
          width: 200,
          child: option == 0
              ? LabeledField(label: 'Daily dose (g/day)', value: '10', enabled: false, onChanged: (_) {})
              : NumField(label: summation ? 'Maximum daily intake' : 'Maximum daily dose', unit: 'g/day', text: dose, hint: 'e.g. 2.5', onChanged: (v) => setState(() => dose = v)),
        ),
      ]));

  Widget _picker() => Section(
        title: 'Select elements',
        subtitle: '${elements.length} / ${q3dElements.length} selected - pre-selected by route',
        child: CatalogPicker(
          searchHint: 'Search elements',
          groups: const ['1', '2A', '2B', '3'],
          selected: elements,
          onChanged: (v) => setState(() => elements = v),
          items: [
            for (final e in q3dElements)
              PickerItem(
                id: e.symbol,
                label: e.symbol,
                group: e.cls,
                search: e.name,
                tooltip: '${e.name} - class ${e.cls} - PDE ${sig(e.pde(route))} ug/day ($route)',
              ),
          ],
          quickActions: [
            ('Route required', (_) => List.of(q3dRequired[route]!)),
            ('Select all ${q3dElements.length}', (_) => [for (final e in q3dElements) e.symbol]),
            ('+ Class 2B catalysts', (cur) => {...cur, for (final e in q3dElements) if (e.cls == '2B') e.symbol}.toList()),
          ],
        ),
      );

  Widget _components() => Section(
        title: 'Components and concentrations',
        subtitle: 'Weight per unit (g) of each component and its element concentration in ug/g. Blank counts as zero.',
        child: elements.isEmpty
            ? const Text('Select elements above first.')
            : ComponentMatrix(rows: comps, keys: elements, weightTitle: 'Wt / unit (g)', keyTitle: (s) => '$s (ug/g)', onChanged: (v) => setState(() => comps = v)),
      );

  Widget _measured() => Section(
        title: 'Finished product analysis',
        subtitle: 'Measured concentration (ug/g) of each selected element in the finished product.',
        child: elements.isEmpty
            ? const Text('Select elements above first.')
            : Wrap(spacing: 14, runSpacing: 14, children: [
                for (final e in q3dElements.where((e) => elements.contains(e.symbol)))
                  SizedBox(width: 170, child: NumField(label: '${e.symbol} - ${e.name}', text: measured[e.symbol] ?? '', onChanged: (v) => setState(() => measured = {...measured, e.symbol: v}))),
              ]),
      );

  Widget _limits(Q3dResult r) => Section(
        title: 'Elemental impurity limits',
        child: !r.ok
            ? Text(r.error!)
            : elements.isEmpty
                ? const Text('Select at least one element.')
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 12, runSpacing: 12, children: [
                      SizedBox(width: 180, child: StatTile(label: 'Elements assessed', value: '${r.results.length}')),
                      if (showPassFail) SizedBox(width: 180, child: StatTile(label: 'Pass', value: '${r.passed}')),
                      if (showPassFail) SizedBox(width: 180, child: StatTile(label: 'Fail', value: '${r.failed}', verdict: r.failed > 0 ? Verdict.fail : null)),
                    ]),
                    const SizedBox(height: 12),
                    ResultTable(headers: _heads, rows: _rows(r)),
                  ]),
      );
}
