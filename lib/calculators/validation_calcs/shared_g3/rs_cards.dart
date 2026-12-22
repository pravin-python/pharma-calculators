/// Input cards shared by the related-substances validation screens.
library;

import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'rs_fields.dart';
import 'rs_wire.dart';

/// Product type (API / formulation with its average weight and label claim) and the RRF / CF switch.
class ProductCard extends StatelessWidget {
  const ProductCard({super.key});

  @override
  Widget build(BuildContext context) => const Section(title: 'Product', child: FieldGrid([
        WSelect('Product', 'productType', {'API': 'API', 'Formulation': 'Formulation'}),
        WNum('Average weight', 'avgWt', unit: 'mg'),
        WNum('Label claim', 'labelClaim', unit: 'mg'),
        WSelect('Factor', 'factorType', {'RRF': 'RRF (divide)', 'CF': 'CF (multiply)'}),
      ]));
}

/// The standard preparation: potency, MW factor, weighing and up to three dilutions, then replicate injections.
class StdPrepCard extends StatelessWidget {
  const StdPrepCard({super.key, this.title = 'Standard preparation', this.areas = true});
  final String title;
  final bool areas;

  @override
  Widget build(BuildContext context) => Section(
        title: title,
        subtitle: 'Weight made up to dilution-1, then up to three dilutions (volume taken to made up to).',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const FieldGrid([
            WNum('Potency', 'potency', unit: '%'),
            WNum('MW-I (base)', 'mwBase'),
            WNum('MW-II (salt)', 'mwSalt'),
            WNum('Weight', 'stdWt', unit: 'mg'),
            WNum('Dilution 1 - made up to', 'stdDil1', unit: 'mL'),
            WNum('Dilution 2 - taken', 'stdMl2', unit: 'mL'),
            WNum('Dilution 2 - to', 'stdDil2', unit: 'mL'),
            WNum('Dilution 3 - taken', 'stdMl3', unit: 'mL'),
            WNum('Dilution 3 - to', 'stdDil3', unit: 'mL'),
            WNum('Dilution 4 - taken', 'stdMl4', unit: 'mL'),
            WNum('Dilution 4 - to', 'stdDil4', unit: 'mL'),
          ]),
          if (areas) ...const [
            SizedBox(height: 16),
            WCells('Standard injections', 'stdAreas', hint: 'peak area'),
            SizedBox(height: 12),
            WCells('Bracketing standards', 'bktAreas', hint: 'peak area - each is checked with the injections'),
          ],
        ]),
      );
}

/// Sample weight made up to dilution-1 and an optional dilution (taken, to).
class SamplePrepCard extends StatelessWidget {
  const SamplePrepCard({super.key});

  @override
  Widget build(BuildContext context) => const Section(
        title: 'Sample preparation',
        subtitle: 'Weight made up to dilution-1, then an optional dilution (taken, to).',
        child: FieldGrid([
          WNum('Sample weight', 'sampleWt', unit: 'mg'),
          WNum('Made up to', 'sampleDil1', unit: 'mL'),
          WNum('Dilution - taken', 'sampleMl2', unit: 'mL'),
          WNum('Dilution - to', 'sampleDil2', unit: 'mL'),
        ]),
      );
}

/// Weight / dilution columns of a stock preparation table (recovery spiking, linearity stocks).
const List<RsCol> stockCols = [
  RsCol('wt', 'Wt (mg)'),
  RsCol('dil1', 'To (mL)'),
  RsCol('ml2', 'Taken 2'),
  RsCol('dil2', 'To 2'),
  RsCol('ml3', 'Taken 3'),
  RsCol('dil3', 'To 3'),
];

/// Peak-area columns `areas.0 ... areas.n-1`.
List<RsCol> areaCols(int n, String label, [double w = 72]) => [for (var i = 0; i < n; i++) RsCol('areas.$i', '$label ${i + 1}', w: w)];

/// Label for the factor column of an impurity table: RRF or CF, following the product setting.
String factorLabel(RsWire w) => w.text('factorType') == 'CF' ? 'CF' : 'RRF';
