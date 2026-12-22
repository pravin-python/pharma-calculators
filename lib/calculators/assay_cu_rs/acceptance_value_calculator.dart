/// Acceptance Value Calculator: AV directly from unit assay values; opens on the Direct AV tab.
/// See [UniformityScreen].
library;

import 'package:flutter/widgets.dart';

import 'uniformity_screen.dart';

class AcceptanceValueCalculator extends StatelessWidget {
  const AcceptanceValueCalculator({super.key});

  @override
  Widget build(BuildContext context) => const UniformityScreen(
        title: 'Acceptance Value Calculator',
        description: 'AV directly from unit assay values',
        initial: UniformityTab.direct,
      );
}
