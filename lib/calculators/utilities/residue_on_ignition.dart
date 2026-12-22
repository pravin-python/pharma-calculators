/// Residue on Ignition (sulphated ash): ROI % from the empty crucible, crucible + sample and crucible + residue weights.
library;

import 'package:flutter/widgets.dart';

import '../../engines/weighing.dart';
import 'crucible_weighing.dart';

final residueOnIgnitionKind = CrucibleKind(
  name: 'Residue on Ignition',
  description: 'Sulphated ash % from crucible weights',
  w3Label: 'Crucible + ignited residue',
  formula: 'ROI (%) = [(W3 - W1) / (W2 - W1)] x 100',
  example: ('24.5120', '25.5120', '24.5132'),
  compute: residueOnIgnition,
  derivedRows: (r) => [
    ('Initial sample weight (W2 - W1)', r.initial),
    ('Residue weight (W3 - W1)', r.residue),
  ],
);

class ResidueOnIgnitionScreen extends StatelessWidget {
  const ResidueOnIgnitionScreen({super.key});
  @override
  Widget build(BuildContext context) => CrucibleWeighingScreen(residueOnIgnitionKind);
}
