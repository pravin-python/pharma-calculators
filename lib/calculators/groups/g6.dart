import 'package:flutter/widgets.dart';

// Screens owned by build group 6. Add one import + one map line per screen (key = registry slug).
// ---- imports (one per line) ----
import '../utilities/buffer_preparation.dart';
import '../utilities/chromatographic_adjustments.dart';
import '../utilities/hplc_gradient_calculator.dart';
import '../utilities/karl_fischer_water_content.dart';
import '../utilities/loss_on_drying.dart';
import '../utilities/residue_on_ignition.dart';
import '../utilities/solution_preparation.dart';

final Map<String, WidgetBuilder> g6 = {
  // ---- screens (one per line) ----
  'buffer-preparation': (c) => const BufferPreparationScreen(),
  'chromatographic-adjustments-as-per-usp-and-ep': (c) => const ChromatographicAdjustmentsScreen(),
  'hplc-gradient-calculator': (c) => const HplcGradientScreen(),
  'karl-fischer-water-content': (c) => const KarlFischerScreen(),
  'loss-on-drying': (c) => const LossOnDryingScreen(),
  'residue-on-ignition': (c) => const ResidueOnIgnitionScreen(),
  'solution-preparation': (c) => const SolutionPreparationScreen(),
};
