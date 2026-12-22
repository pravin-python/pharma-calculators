import 'package:flutter/widgets.dart';

// Screens owned by build group 1. Add one import + one map line per screen (key = registry slug).
// ---- imports (one per line) ----
import '../validation_calcs/filter_compatibility_assay.dart';
import '../validation_calcs/linearity_and_lod_loq.dart';
import '../validation_calcs/linearity_assay_and_dissolution.dart';
import '../validation_calcs/method_precision_assay.dart';
import '../validation_calcs/method_precision_by_recovery_assay.dart';
import '../validation_calcs/recovery_assay_solid_spike.dart';
import '../validation_calcs/solution_stability.dart';
import '../validation_calcs/statistical_calculator.dart';

final Map<String, WidgetBuilder> g1 = {
  // ---- screens (one per line) ----
  'filter-compatibility-assay': (c) => const FilterCompatibilityAssayScreen(),
  'linearity-and-lod-loq': (c) => const LinearityAndLodLoqScreen(),
  'linearity-assay-and-dissolution': (c) => const LinearityAssayAndDissolutionScreen(),
  'method-precision-assay': (c) => const MethodPrecisionAssayScreen(),
  'method-precision-by-recovery-assay': (c) => const MethodPrecisionByRecoveryAssayScreen(),
  'recovery-assay-solid-spike': (c) => const RecoveryAssaySolidSpikeScreen(),
  'solution-stability': (c) => const SolutionStabilityScreen(),
  'statistical-calculator': (c) => const StatisticalCalculatorScreen(),
};
