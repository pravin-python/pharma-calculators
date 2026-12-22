/// Acceptance Value by Weight Variation: AV from unit weights and the blend assay; opens on the Weight variation
/// tab. See [UniformityScreen].
library;

import 'package:flutter/widgets.dart';

import 'uniformity_screen.dart';

class AcceptanceValueByWeightVariation extends StatelessWidget {
  const AcceptanceValueByWeightVariation({super.key});

  @override
  Widget build(BuildContext context) => const UniformityScreen(
        title: 'Acceptance Value by Weight Variation',
        description: 'AV from unit weights and the blend assay',
        initial: UniformityTab.weight,
      );
}
