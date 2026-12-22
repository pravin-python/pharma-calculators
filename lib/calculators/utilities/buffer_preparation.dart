/// Buffer Preparation: mass of buffer salt for a target concentration and volume (31-buffer catalogue) and the
/// step-by-step preparation text. Live results from `engines/buffers.dart`.
library;

import 'package:flutter/material.dart';

import '../../engines/buffers.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import 'detail_rows.dart';

const _units = ['M', 'mM'];

class BufferPreparationScreen extends StatefulWidget {
  const BufferPreparationScreen({super.key});
  @override
  State<BufferPreparationScreen> createState() => _BufferPreparationScreenState();
}

class _BufferPreparationScreenState extends State<BufferPreparationScreen> {
  String name = bufferSystems.first.name;
  String ph = '', conc = '', volume = '', unit = 'M';

  BufferSystem get _buffer => bufferByName(name) ?? bufferSystems.first;
  double get _mass => bufferMass(parseNum(conc), parseNum(volume), unit == 'mM', _buffer.mw);
  bool get _ready => _mass > 0 && (parseNum(volume) ?? 0) > 0;
  List<String> get _steps => _ready ? bufferProcedure(_buffer, _mass, parseNum(volume)!, ph) : const [];

  void _example() => setState(() {
        name = bufferSystems.first.name;
        conc = '0.05';
        unit = 'M';
        volume = '1000';
        ph = '6.8';
      });

  void _clear() => setState(() {
        name = bufferSystems.first.name;
        ph = conc = volume = '';
        unit = 'M';
      });

  void _export() {
    final b = _buffer;
    exportPdf(context, title: 'Buffer Preparation Report', sections: [
      PdfSection.keyValue('Buffer Details', [
        ('Buffer name', b.name),
        ('Target pH', ph.trim().isEmpty ? 'Not specified' : ph),
        ('Salt/acid used', b.salt),
        ('Molecular weight', '${b.mw} g/mol'),
        ('Desired concentration', '$conc $unit'),
        ('Desired volume', '$volume mL'),
        ('Calculated mass required', '${fmt(_mass, 4)} g'),
      ]),
      PdfSection.table('Preparation', ['Step', 'Instruction'], [for (var i = 0; i < _steps.length; i++) ['${i + 1}', _steps[i]]]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final b = _buffer;
    return CalcScaffold(
      title: 'Buffer Preparation',
      description: 'Buffer recipes, pH adjustment and quantities',
      onExample: _example,
      onClear: _clear,
      onExportPdf: _ready ? _export : null,
      body: Column(children: [
        Section(title: '1. Select buffer system', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DropdownField<String>(label: 'Buffer', value: name, items: [for (final s in bufferSystems) s.name], onChanged: (v) => setState(() => name = v ?? name)),
          const SizedBox(height: 12),
          DetailRows([('Primary salt/acid', b.salt), ('Molecular weight', '${b.mw} g/mol')]),
          const SizedBox(height: 8),
          Text(b.description),
        ])),
        const SizedBox(height: 16),
        Section(title: '2. Concentration & volume', child: Column(children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: NumField(label: 'Concentration', text: conc, hint: 'e.g. 0.05', onChanged: (v) => setState(() => conc = v))),
            const SizedBox(width: 16),
            Expanded(child: DropdownField<String>(
              label: 'Unit', value: unit, items: _units,
              itemLabel: (u) => u == 'M' ? 'M (mol/L)' : 'mM (mmol/L)', onChanged: (v) => setState(() => unit = v ?? unit))),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: NumField(label: 'Volume to prepare', unit: 'mL', text: volume, hint: 'e.g. 1000', onChanged: (v) => setState(() => volume = v))),
            const SizedBox(width: 16),
            Expanded(child: NumField(label: 'Target pH (optional)', text: ph, hint: 'e.g. 6.8', onChanged: (v) => setState(() => ph = v))),
          ]),
        ])),
      ]),
      result: Section(title: 'Preparation', child: _ready
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              StatTile(label: 'Weigh ${b.salt}', value: fmt(_mass, 4), unit: 'g'),
              const SizedBox(height: 12),
              for (var i = 0; i < _steps.length; i++) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('${i + 1}. ${_steps[i]}')),
            ])
          : const Text('Enter the concentration and the volume to prepare.')),
    );
  }
}
