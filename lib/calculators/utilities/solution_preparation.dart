/// Solution Preparation: what to weigh or measure for a volumetric solution (59-solution catalogue), the
/// primary standard to standardise it against, and the standardisation result from three titration sets.
/// Live results from `engines/solutions.dart`.
library;

import 'package:flutter/material.dart';

import '../../engines/solutions.dart';
import '../../ui/ui.dart';
import 'detail_rows.dart';

const _stdFormula = 'Molarity = (mass x purity) / ((V - blank) x factor)';
const _defaultPurity = '100.0';

class SolutionPreparationScreen extends StatefulWidget {
  const SolutionPreparationScreen({super.key});
  @override
  State<SolutionPreparationScreen> createState() => _SolutionPreparationScreenState();
}

class _SolutionPreparationScreenState extends State<SolutionPreparationScreen> {
  String name = volumetricSolutions.first.name;
  String molarity = '', volume = '', purity = _defaultPurity, blank = '';

  // Molecular weight and factor follow the chosen solution until the analyst types one.
  String? mwInput, factorInput;
  List<List<String>> sets = _blankSets();

  static List<List<String>> _blankSets() => [for (var i = 0; i < standardizationSets; i++) ['', '']];

  VolumetricSolution? get _solution => solutionByName(name);
  String get _mw => mwInput ?? _solution?.mw ?? '';
  String get _factor => factorInput ?? _solution?.primaryFactor ?? '';

  SolutionPreparation get _prep => prepareSolution(name, parseNum(molarity), parseNum(_mw), parseNum(volume));
  Standardization get _std => standardizeSolution(
        purity: parseNum(purity),
        blank: parseNum(blank),
        factor: parseNum(_factor),
        mass: [for (final s in sets) parseNum(s[0])],
        vol: [for (final s in sets) parseNum(s[1])],
      );

  void _pick(String n) => setState(() {
        name = n;
        mwInput = null;
        factorInput = null;
      });

  void _example() => setState(() {
        name = 'Sodium Hydroxide';
        molarity = '0.1';
        volume = '1000';
        mwInput = factorInput = null;
        purity = '99.95';
        blank = '0.05';
        sets = [['204.3', '10.02'], ['203.8', '9.99'], ['204.9', '10.05']];
      });

  void _clear() => setState(() {
        name = volumetricSolutions.first.name;
        molarity = volume = blank = '';
        purity = _defaultPurity;
        mwInput = factorInput = null;
        sets = _blankSets();
      });

  void _export() {
    final prep = _prep;
    if (prep.suggestion == null) {
      showToast(context, 'Enter the molarity and volume to export.');
      return;
    }
    final std = _std;
    exportPdf(context, title: 'Solution Preparation Report', sections: [
      PdfSection.keyValue('Solution Preparation', [
        ('Solution name', name),
        ('Molarity', '$molarity M'),
        ('Volume', '$volume mL'),
        ('Molecular weight', '$_mw g/mol'),
        ('Required amount', prep.suggestion!),
      ]),
      PdfSection.keyValue('Primary Standard Reference', [
        ('Name', _solution?.primaryName ?? '-'),
        ('Factor (MW)', _factor.isEmpty ? '-' : _factor),
        ('Est. weight for ${standardizationAliquotMl.toInt()} mL', prep.primaryWt == null ? '-' : '${prep.primaryWt} mg'),
      ]),
      if (std.avg.isNotEmpty) ...[
        PdfSection.table('Standardization', ['Set', 'Weight (mg)', 'Volume (mL)', 'Molarity (M)'],
            [for (var i = 0; i < sets.length; i++) ['${i + 1}', sets[i][0], sets[i][1], std.molarities[i]]]),
        PdfSection.keyValue('Standardization result', [
          ('Theoretical molarity', '$molarity M'),
          ('Purity of standard', '${purity.isEmpty ? '100' : purity} %'),
          ('Blank volume', '${blank.isEmpty ? '0' : blank} mL'),
          ('Standardized molarity (average)', '${std.avg} M'),
          ('% RSD', '${std.rsd} %'),
        ]),
      ],
      PdfSection.text('Formula', _stdFormula),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final prep = _prep;
    return CalcScaffold(
      title: 'Solution Preparation',
      description: 'Weights and volumes for molar, normal and % solutions',
      onExample: _example,
      onClear: _clear,
      onExportPdf: _export,
      body: Column(children: [
        _selection(prep),
        const SizedBox(height: 16),
        _standardization(),
      ]),
      result: _results(prep, _std),
    );
  }

  Widget _selection(SolutionPreparation prep) => Section(title: '1. Solution selection & parameters', child: Column(children: [
        DropdownField<String>(
          label: 'Volumetric solution', value: name, items: [for (final s in volumetricSolutions) s.name], onChanged: (v) => _pick(v ?? name)),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: NumField(label: 'Target molarity', unit: 'M', text: molarity, hint: 'e.g. 0.1', onChanged: (v) => setState(() => molarity = v))),
          const SizedBox(width: 16),
          Expanded(child: NumField(label: 'Target volume', unit: 'mL', text: volume, hint: 'e.g. 1000', onChanged: (v) => setState(() => volume = v))),
          const SizedBox(width: 16),
          Expanded(child: NumField(label: 'Molecular weight', unit: 'g/mol', text: _mw, onChanged: (v) => setState(() => mwInput = v))),
        ]),
      ]));

  Widget _standardization() => Section(title: '3. Standardization procedure', subtitle: _stdFormula, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: NumField(label: 'Purity (default 100 %)', unit: '%', text: purity, onChanged: (v) => setState(() => purity = v))),
          const SizedBox(width: 16),
          Expanded(child: NumField(label: 'Blank volume', unit: 'mL', text: blank, onChanged: (v) => setState(() => blank = v))),
          const SizedBox(width: 16),
          Expanded(child: NumField(label: 'Factor', unit: 'mg per mmol', text: _factor, onChanged: (v) => setState(() => factorInput = v))),
        ]),
        const SizedBox(height: 16),
        const Text('Titration sets (standard weight and titrant volume)', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        DataGrid(
          columns: [
            const GridColumn('Weight', unit: 'mg'),
            const GridColumn('Volume', unit: 'mL'),
            GridColumn('Molarity (M)', readOnly: true),
          ],
          rows: [for (var i = 0; i < sets.length; i++) [...sets[i], _std.molarities[i]]],
          canEditRows: false,
          onChanged: (r) => setState(() => sets = [for (final x in r) [x[0], x[1]]]),
        ),
      ]));

  Widget _results(SolutionPreparation prep, Standardization std) {
    final liquid = _solution?.liquid != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Section(title: 'Required amount', child: prep.wt == null
          ? const Text('Enter the molarity, volume and molecular weight.')
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              StatTile(label: liquid ? 'Required volume (mL of concentrated reagent)' : 'Required weight (g)', value: prep.wt!, unit: liquid ? 'mL' : 'g'),
              const SizedBox(height: 8),
              Text(prep.suggestion ?? ''),
            ])),
      const SizedBox(height: 12),
      Section(title: '2. Primary standard reference', child: DetailRows([
        ('Standard name', _solution?.primaryName ?? '--'),
        ('Factor (MW)', _factor.isEmpty ? '--' : _factor),
        ('Est. weight for ${standardizationAliquotMl.toInt()} mL', prep.primaryWt == null ? '--' : '${prep.primaryWt} mg'),
      ])),
      if (std.avg.isNotEmpty) ...[
        const SizedBox(height: 12),
        Section(title: 'Standardization result', child: Row(children: [
          Expanded(child: StatTile(label: 'Standardized molarity', value: std.avg, unit: 'M')),
          const SizedBox(width: 8),
          Expanded(child: StatTile(label: '% RSD', value: std.rsd, unit: '%')),
        ])),
      ],
    ]);
  }
}
