import 'package:flutter/material.dart';

import '../../engines/rs_shared.dart' show StdPrep;
import '../../ui/ui.dart';
import 'common.dart';
import 'wire.dart';
import 'wire_widgets.dart';

/// Which map keys hold the working-standard fields (the assay screens and the multi-standard blocks name them differently).
class StdKeys {
  const StdKeys({this.wt = 'stdWt', this.dil1 = 'stdDil1', this.ml2 = 'stdMl2', this.dil2 = 'stdDil2', this.ml3 = 'stdMl3', this.dil3 = 'stdDil3', this.ml4 = 'stdMl4', this.dil4 = 'stdDil4', this.areas = 'stdAreas', this.bkt = 'bktAreas'});
  final String wt, dil1, ml2, dil2, ml3, dil3, ml4, dil4, areas, bkt;

  /// Keys as the multi-standard blocks name them.
  static const block = StdKeys(wt: 'wt', dil1: 'dil1', ml2: 'ml2', dil2: 'dil2', ml3: 'ml3', dil3: 'dil3', ml4: 'ml4', dil4: 'dil4', areas: 'areas');
}

/// Working-standard preparation (potency, salt factor, weighing and three dilutions) and the replicate / bracketing
/// injections, bound to the wire at [prefix] ('' for the root, 'apiStd.' for a block).
class StdPrepSection extends StatelessWidget {
  const StdPrepSection(this.wire, {super.key, this.prefix = '', this.keys = const StdKeys(), this.title = 'Standard preparation', this.name = false});
  final Wire wire;
  final String prefix;
  final StdKeys keys;
  final String title;

  /// Show a Name field (multi-standard blocks).
  final bool name;

  @override
  Widget build(BuildContext context) {
    String p(String k) => '$prefix$k';
    return Section(title: title, subtitle: 'Weight made up to dilution 1, then up to three dilutions (volume taken to made up to).', children: [
      FieldWrap([
        if (name) WField(wire, p('name'), 'Name', text: true),
        WField(wire, p('potency'), 'Potency', unit: '%'),
        WField(wire, p('mwBase'), 'MW-I (base)'),
        WField(wire, p('mwSalt'), 'MW-II (salt)'),
        WField(wire, p(keys.wt), 'Weight', unit: 'mg'),
        WField(wire, p(keys.dil1), 'Dilution 1 - made up to', unit: 'mL'),
        WField(wire, p(keys.ml2), 'Dilution 2 - taken', unit: 'mL'),
        WField(wire, p(keys.dil2), 'Dilution 2 - to', unit: 'mL'),
        WField(wire, p(keys.ml3), 'Dilution 3 - taken', unit: 'mL'),
        WField(wire, p(keys.dil3), 'Dilution 3 - to', unit: 'mL'),
        WField(wire, p(keys.ml4), 'Dilution 4 - taken', unit: 'mL'),
        WField(wire, p(keys.dil4), 'Dilution 4 - to', unit: 'mL'),
      ]),
      const SizedBox(height: 14),
      const Text('Standard injections (peak area)', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      WCells(wire, p(keys.areas), 'Std'),
      const SizedBox(height: 14),
      const Text('Bracketing standards (checked together with the injections)', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      WCells(wire, p(keys.bkt), 'Bkt'),
    ]);
  }
}

/// Stage concentrations, mean / SD / %RSD and the bracketing %RSDs of a resolved standard.
class StdSummary extends StatelessWidget {
  const StdSummary({super.key, required this.concs, required this.conc, required this.mean, required this.sd, required this.rsd, required this.bkt, this.concUnit = 'ug/mL'});
  final List<double?> concs;
  final double? conc, mean, sd, rsd;
  final List<double?> bkt;
  final String concUnit;

  /// From the shared standard front end.
  factory StdSummary.of(StdPrep sp, {String concUnit = 'ug/mL'}) =>
      StdSummary(concs: sp.stdStageConcs, conc: sp.stdConc, mean: sp.stdMean, sd: sp.stdSd, rsd: sp.stdRsd, bkt: sp.bktRsds, concUnit: concUnit);

  /// From a result map holding stdStageConcs / stdConc / stdMean / stdSd / stdRsd / bktRsds.
  factory StdSummary.fromMap(Map<String, dynamic> r, {String concUnit = 'mg/mL'}) => StdSummary(
        concs: [for (final c in (r['stdStageConcs'] as List? ?? const [])) (c as num?)?.toDouble()],
        conc: (r['stdConc'] as num?)?.toDouble(),
        mean: (r['stdMean'] as num?)?.toDouble(),
        sd: (r['stdSd'] as num?)?.toDouble(),
        rsd: (r['stdRsd'] as num?)?.toDouble(),
        bkt: [for (final c in (r['bktRsds'] as List? ?? const [])) (c as num?)?.toDouble()],
        concUnit: concUnit,
      );

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ResultTable(headers: ['Stage', 'Concentration ($concUnit)'], rows: [
          for (var i = 0; i < concs.length; i++) [i == 0 ? 'After weighing' : 'After dilution ${i + 1}', fx(concs[i], 6)],
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          SizedBox(width: 150, child: StatTile(label: 'Std conc.', value: fx(conc, 6))),
          SizedBox(width: 150, child: StatTile(label: 'Mean area', value: fx(mean, 2))),
          SizedBox(width: 150, child: StatTile(label: 'SD', value: fx(sd, 2))),
          SizedBox(width: 150, child: StatTile(label: '% RSD', value: fx(rsd, 2))),
        ]),
        if (bkt.any((b) => b != null)) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Bracketing % RSD: ${bkt.map((b) => fx(b, 2)).join(' / ')}')),
      ]);
}
