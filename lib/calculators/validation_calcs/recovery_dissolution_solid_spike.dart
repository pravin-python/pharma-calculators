/// Recovery - Dissolution (Solid Spike): three-level solid-spike dissolution recovery across vessels.
/// Thin entry point; the screen is shared with the liquid-spike variant in dissolution_recovery_screen.dart.
library;

import 'package:flutter/widgets.dart';

import 'dissolution_recovery_screen.dart';

class RecoveryDissolutionSolidSpike extends StatelessWidget {
  const RecoveryDissolutionSolidSpike({super.key});

  @override
  Widget build(BuildContext context) => const DissolutionRecoveryScreen(liquid: false);
}
