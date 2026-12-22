/// The working-standard block shared by the assay-type screens: potency, salt factor, weight and up to three
/// dilutions, the replicate standard injections and the bracketing standards.
library;

import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'format.dart';
import 'layout.dart';

/// Standard preparation as typed (all text). Request keys are the ones the Dart engines read.
class StdPrepForm {
  StdPrepForm({int injections = 6, int bracketing = 2})
      : stdAreas = blankCells(injections),
        bktAreas = blankCells(bracketing);

  String potency = '';
  String mwBase = '1';
  String mwSalt = '1';
  String stdWt = '';
  String stdDil1 = '';
  String stdMl2 = '';
  String stdDil2 = '';
  String stdMl3 = '';
  String stdDil3 = '';
  String stdMl4 = '';
  String stdDil4 = '';
  List<String> stdAreas;
  List<String> bktAreas;

  /// Fills the form from a request map (missing keys keep their blank / default value).
  void load(Map<String, dynamic> m) {
    String s(String k, String d) => (m[k] ?? d).toString();
    potency = s('potency', '');
    mwBase = s('mwBase', '1');
    mwSalt = s('mwSalt', '1');
    stdWt = s('stdWt', '');
    stdDil1 = s('stdDil1', '');
    stdMl2 = s('stdMl2', '');
    stdDil2 = s('stdDil2', '');
    stdMl3 = s('stdMl3', '');
    stdDil3 = s('stdDil3', '');
    stdMl4 = s('stdMl4', '');
    stdDil4 = s('stdDil4', '');
    stdAreas = [for (final a in (m['stdAreas'] as List? ?? blankCells(stdAreas.length))) '$a'];
    bktAreas = [for (final a in (m['bktAreas'] as List? ?? blankCells(bktAreas.length))) '$a'];
  }

  Map<String, dynamic> toMap() => {
        'potency': potency,
        'mwBase': mwBase,
        'mwSalt': mwSalt,
        'stdWt': stdWt,
        'stdDil1': stdDil1,
        'stdMl2': stdMl2,
        'stdDil2': stdDil2,
        'stdMl3': stdMl3,
        'stdDil3': stdDil3,
        'stdMl4': stdMl4,
        'stdDil4': stdDil4,
        'stdAreas': List<String>.of(stdAreas),
        'bktAreas': List<String>.of(bktAreas),
      };

  /// PDF rows of the standard preparation and injections.
  List<PdfSection> pdfSections(Map<String, dynamic> result, {String concUnit = 'mg/mL'}) {
    final stages = (result['stdStageConcs'] as List?) ?? const [];
    final stageRows = <List<String>>[
      ['Stock', '$stdWt mg in $stdDil1 mL', fmt(dbl(stages.firstOrNull), 6)],
      for (final (i, (a, b)) in [(stdMl2, stdDil2), (stdMl3, stdDil3), (stdMl4, stdDil4)].indexed)
        if (a.trim().isNotEmpty || b.trim().isNotEmpty) ['Dilution ${i + 1}', '$a mL to $b mL', fmt(dbl(stages.elementAtOrNull(i + 1)), 6)],
    ];
    final bkt = (result['bktRsds'] as List?) ?? const [];
    return [
      PdfSection.keyValue('Working standard', [
        ('Potency (%)', orDash(potency)),
        ('Salt / base factor', fmt(dbl(result['mwFactor']), 4)),
        ('Standard concentration ($concUnit)', fmt(dbl(result['stdConc']), 6)),
      ]),
      PdfSection.table('Standard preparation', ['Stage', 'Taken / made up', 'Conc. ($concUnit)'], stageRows),
      PdfSection.keyValue('Standard injections', [
        for (final (i, a) in stdAreas.indexed)
          if (a.trim().isNotEmpty) ('Standard ${i + 1}', a),
        ('Mean area', fmt(dbl(result['stdMean']), 1)),
        ('SD', fmt(dbl(result['stdSd']), 2)),
        ('% RSD', fmt(dbl(result['stdRsd']), 2)),
        for (final (i, a) in bktAreas.indexed) ('Bracketing ${i + 1} (% RSD with standards)', a.trim().isEmpty ? '-' : '$a  (${fmt(dbl(bkt.elementAtOrNull(i)), 2)})'),
      ]),
    ];
  }
}

/// Inputs of a [StdPrepForm] plus the live stage concentrations / injection statistics from [result]
/// (the engine result map: `stdStageConcs`, `stdConc`, `stdMean`, `stdSd`, `stdRsd`, `bktRsds`).
class StdPrepSection extends StatelessWidget {
  const StdPrepSection({
    super.key,
    required this.form,
    required this.result,
    required this.onChanged,
    this.title = 'Working standard',
    this.weightLabel = 'Standard weight',
    this.concUnit = 'mg/mL',
  });

  final StdPrepForm form;
  final Map<String, dynamic>? result;
  final VoidCallback onChanged;
  final String title;
  final String weightLabel;
  final String concUnit;

  void _set(void Function() change) {
    change();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final stages = (result?['stdStageConcs'] as List?) ?? const [];
    final bkt = (result?['bktRsds'] as List?) ?? const [];
    final stdConc = dbl(result?['stdConc']);
    Widget num(String label, String text, ValueChanged<String> set, {String? unit}) =>
        NumField(label: label, text: text, unit: unit, onChanged: (v) => _set(() => set(v)));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Section(
        title: title,
        subtitle: stdConc != null ? 'Standard concentration ${fmt(stdConc, 6)} $concUnit' : 'Enter potency, weight and dilutions.',
        children: [
          FieldGrid(children: [
            num('Potency', form.potency, (v) => form.potency = v, unit: '%'),
            num('Mol. wt (base)', form.mwBase, (v) => form.mwBase = v),
            num('Mol. wt (salt)', form.mwSalt, (v) => form.mwSalt = v),
            num(weightLabel, form.stdWt, (v) => form.stdWt = v, unit: 'mg'),
            num('Made up to', form.stdDil1, (v) => form.stdDil1 = v, unit: 'mL'),
            const SizedBox.shrink(),
            num('Dilution 1 - taken', form.stdMl2, (v) => form.stdMl2 = v, unit: 'mL'),
            num('Dilution 1 - to', form.stdDil2, (v) => form.stdDil2 = v, unit: 'mL'),
            const SizedBox.shrink(),
            num('Dilution 2 - taken', form.stdMl3, (v) => form.stdMl3 = v, unit: 'mL'),
            num('Dilution 2 - to', form.stdDil3, (v) => form.stdDil3 = v, unit: 'mL'),
            const SizedBox.shrink(),
            num('Dilution 3 - taken', form.stdMl4, (v) => form.stdMl4 = v, unit: 'mL'),
            num('Dilution 3 - to', form.stdDil4, (v) => form.stdDil4 = v, unit: 'mL'),
          ]),
          const SizedBox(height: 12),
          KeyValueList([
            for (final (i, name) in ['Stock', 'Dilution 1', 'Dilution 2', 'Dilution 3'].indexed)
              KV('$name concentration', fmt(dbl(stages.elementAtOrNull(i)), 6), unit: concUnit),
          ]),
        ],
      ),
      cardGap,
      Section(
        title: 'Standard injections',
        subtitle: 'Replicate standard peak areas, then the bracketing standards.',
        children: [
          FieldGrid(columns: 3, children: [
            for (final (i, a) in form.stdAreas.indexed) num('Std ${i + 1}', a, (v) => form.stdAreas[i] = v),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 12, runSpacing: 8, children: [
            SizedBox(width: 150, child: StatTile(label: 'Mean area', value: fmt(dbl(result?['stdMean']), 1))),
            SizedBox(width: 150, child: StatTile(label: 'SD', value: fmt(dbl(result?['stdSd']), 2))),
            SizedBox(width: 150, child: StatTile(label: '% RSD', value: fmt(dbl(result?['stdRsd']), 2))),
          ]),
          const SizedBox(height: 12),
          FieldGrid(columns: 2, children: [
            for (final (i, a) in form.bktAreas.indexed)
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                num('Bracketing ${i + 1}', a, (v) => form.bktAreas[i] = v),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('% RSD with standards: ${fmt(dbl(bkt.elementAtOrNull(i)), 2)}', style: const TextStyle(fontSize: 11.5)),
                ),
              ]),
          ]),
        ],
      ),
    ]);
  }
}
