/// Loss on Drying: LOD % from the empty crucible, crucible + sample and crucible + dried sample weights.
library;

import 'package:flutter/widgets.dart';

import '../../engines/weighing.dart';
import 'crucible_weighing.dart';

final lossOnDryingKind = CrucibleKind(
  name: 'Loss on Drying',
  description: 'LOD % with replicate weighings',
  w3Label: 'Crucible + dried sample',
  formula: 'LOD (%) = [(W2 - W3) / (W2 - W1)] x 100',
  example: ('24.5120', '25.5120', '25.4820'),
  compute: lossOnDrying,
  derivedRows: (r) => [
    ('Initial sample weight (W2 - W1)', r.initial),
    ('Dried sample weight (W3 - W1)', r.finalWeight),
    ('Weight loss (moisture)', r.loss),
  ],
);

class LossOnDryingScreen extends StatelessWidget {
  const LossOnDryingScreen({super.key});
  @override
  Widget build(BuildContext context) => CrucibleWeighingScreen(lossOnDryingKind);
}
