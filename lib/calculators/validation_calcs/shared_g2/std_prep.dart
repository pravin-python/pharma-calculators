/// The working-standard block (input card + resolved summary) used by every validation screen of this folder.
library;

import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'format.dart';
import 'wire.dart';
import 'wire_widgets.dart';

/// Working-standard preparation (potency, salt factor, weighing and up to three dilutions), the replicate standard
/// injections and the bracketing standards, bound to the root of [wire] (stdWt, stdDil1 ... stdAreas, bktAreas).
class StdPrepSection extends StatelessWidget {
  const StdPrepSection(this.wire, {super.key, this.title = 'Standard preparation', this.subtitle = 'Weight made up to dilution 1, then up to three dilutions (volume taken to made up to).'});
  final Wire wire;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Section(title: title, subtitle: subtitle, children: [
        FieldWrap([
          WField(wire, 'potency', 'Potency', unit: '%'),
          WField(wire, 'mwBase', 'MW-I (base)'),
          WField(wire, 'mwSalt', 'MW-II (salt)'),
          WField(wire, 'stdWt', 'Weight', unit: 'mg'),
          WField(wire, 'stdDil1', 'Dilution 1 - made up to', unit: 'mL'),
          WField(wire, 'stdMl2', 'Dilution 2 - taken', unit: 'mL'),
          WField(wire, 'stdDil2', 'Dilution 2 - to', unit: 'mL'),
          WField(wire, 'stdMl3', 'Dilution 3 - taken', unit: 'mL'),
          WField(wire, 'stdDil3', 'Dilution 3 - to', unit: 'mL'),
          WField(wire, 'stdMl4', 'Dilution 4 - taken', unit: 'mL'),
          WField(wire, 'stdDil4', 'Dilution 4 - to', unit: 'mL'),
        ]),
        const SizedBox(height: 14),
        const Text('Standard injections (peak area)', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        WCells(wire, 'stdAreas', 'Std'),
        const SizedBox(height: 14),
        const Text('Bracketing standards (checked together with the injections)', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        WCells(wire, 'bktAreas', 'Bkt'),
      ]);
}

/// Stage concentrations, mean / SD / %RSD and the bracketing %RSDs of a resolved standard, read from an engine
/// result map (stdStageConcs, stdConc, stdMean, stdSd, stdRsd, bktRsds).
class StdSummary extends StatelessWidget {
  const StdSummary(this.result, {super.key, this.concUnit = 'mg/mL', this.concDigits = 6});
  final Map<String, dynamic> result;
  final String concUnit;
  final int concDigits;

  /// The report rows of the standard.
  List<PdfSection> pdf() => [
        PdfSection.table('Standard preparation', ['Stage', 'Concentration ($concUnit)'], _stageRows()),
        PdfSection.keyValue('Standard injections', [
          ('Standard concentration ($concUnit)', fx(result.dbl('stdConc'), concDigits)),
          ('Mean area', fx(result.dbl('stdMean'), 1)),
          ('SD', fx(result.dbl('stdSd'), 2)),
          ('% RSD', fx(result.dbl('stdRsd'), 2)),
          if (result.nums('bktRsds').any((b) => b != null)) ('Bracketing % RSD', result.nums('bktRsds').map((b) => fx(b, 2)).join(' / ')),
        ]),
      ];

  List<List<String>> _stageRows() {
    final concs = result.nums('stdStageConcs');
    return [for (var i = 0; i < concs.length; i++) [i == 0 ? 'After weighing' : 'After dilution ${i + 1}', fx(concs[i], concDigits)]];
  }

  @override
  Widget build(BuildContext context) {
    final bkt = result.nums('bktRsds');
    Widget tile(String label, String value) => SizedBox(width: 150, child: StatTile(label: label, value: value));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ResultTable(headers: ['Stage', 'Concentration ($concUnit)'], rows: _stageRows()),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 10, children: [
        tile('Std conc.', fx(result.dbl('stdConc'), concDigits)),
        tile('Mean area', fx(result.dbl('stdMean'), 2)),
        tile('SD', fx(result.dbl('stdSd'), 2)),
        tile('% RSD', fx(result.dbl('stdRsd'), 2)),
      ]),
      if (bkt.any((b) => b != null)) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Bracketing % RSD: ${bkt.map((b) => fx(b, 2)).join(' / ')}')),
    ]);
  }
}
