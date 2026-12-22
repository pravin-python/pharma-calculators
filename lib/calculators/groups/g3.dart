import 'package:flutter/widgets.dart';

// Screens owned by build group 3. Add one import + one map line per screen (key = registry slug).
// ---- imports (one per line) ----
import '../validation_calcs/linearity_rrf_and_lod_loq_related_substances.dart';
import '../validation_calcs/loq_precision_related_substances.dart';
import '../validation_calcs/method_precision_related_substances.dart';
import '../validation_calcs/recovery_accuracy_related_substances.dart';
import '../validation_calcs/sample_solution_stability_related_substances.dart';
import '../validation_calcs/standard_solution_stability_related_substances.dart';

final Map<String, WidgetBuilder> g3 = {
  // ---- screens (one per line) ----
  'linearity-rrf-and-lod-loq-related-substances': (c) => const LinearityRrfAndLodLoqRelatedSubstances(),
  'loq-precision-related-substances': (c) => const LoqPrecisionRelatedSubstances(),
  'method-precision-related-substances': (c) => const MethodPrecisionRelatedSubstances(),
  'recovery-accuracy-related-substances': (c) => const RecoveryAccuracyRelatedSubstances(),
  'sample-solution-stability-related-substances': (c) => const SampleSolutionStabilityRelatedSubstances(),
  'standard-solution-stability-related-substances': (c) => const StandardSolutionStabilityRelatedSubstances(),
};
