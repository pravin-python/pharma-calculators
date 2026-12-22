import 'package:flutter/widgets.dart';

// Screens owned by build group 2. Add one import + one map line per screen (key = registry slug).
// ---- imports (one per line) ----
import '../validation_calcs/filter_compatibility_dissolution.dart';
import '../validation_calcs/filter_compatibility_related_substances.dart';
import '../validation_calcs/method_precision_liquid_assay_by_back_titration.dart';
import '../validation_calcs/method_precision_liquid_assay_by_titration.dart';
import '../validation_calcs/recovery_dissolution_liquid_spike.dart';
import '../validation_calcs/recovery_dissolution_solid_spike.dart';
import '../validation_calcs/swab_recovery_cleaning_validation.dart';

final Map<String, WidgetBuilder> g2 = {
  // ---- screens (one per line) ----
  'filter-compatibility-dissolution': (c) => const FilterCompatibilityDissolution(),
  'filter-compatibility-related-substances': (c) => const FilterCompatibilityRelatedSubstances(),
  'method-precision-liquid-assay-by-back-titration': (c) => const MethodPrecisionLiquidAssayByBackTitration(),
  'method-precision-liquid-assay-by-titration': (c) => const MethodPrecisionLiquidAssayByTitration(),
  'recovery-dissolution-liquid-spike': (c) => const RecoveryDissolutionLiquidSpike(),
  'recovery-dissolution-solid-spike': (c) => const RecoveryDissolutionSolidSpike(),
  'swab-recovery-cleaning-validation': (c) => const SwabRecoveryCleaningValidation(),
};
