/// Recovery - Dissolution (Liquid Spike): three-level liquid-spike dissolution recovery with common or level stocks.
/// Thin entry point; the screen is shared with the solid-spike variant in dissolution_recovery_screen.dart.
library;

import 'package:flutter/widgets.dart';

import 'dissolution_recovery_screen.dart';

class RecoveryDissolutionLiquidSpike extends StatelessWidget {
  const RecoveryDissolutionLiquidSpike({super.key});

  @override
  Widget build(BuildContext context) => const DissolutionRecoveryScreen(liquid: true);
}
