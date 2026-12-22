import 'package:flutter/widgets.dart';

// Screens owned by build group 5. Add one import + one map line per screen (key = registry slug).
// ---- imports (one per line) ----
import '../assay_cu_rs/residual_solvents_ovi.dart';
import '../assay_cu_rs/multiple_standards_related_substances.dart';
import '../assay_cu_rs/related_substances.dart';
import '../assay_cu_rs/assay_liquid_oral_hplc.dart';
import '../assay_cu_rs/assay_by_hplc_uv.dart';
import '../assay_cu_rs/content_uniformity_usp_905.dart';
import '../assay_cu_rs/acceptance_value_calculator.dart';
import '../assay_cu_rs/acceptance_value_by_weight_variation.dart';
import '../assay_cu_rs/liquid_assay_by_titration.dart';
import '../assay_cu_rs/assay_by_titration_solid.dart';

final Map<String, WidgetBuilder> g5 = {
  // ---- screens (one per line) ----
  'residual-solvents-ovi': (c) => const ResidualSolventsOvi(),
  'multiple-standards-related-substances': (c) => const MultipleStandardsRelatedSubstances(),
  'related-substances': (c) => const RelatedSubstances(),
  'assay-liquid-oral-hplc': (c) => const AssayLiquidOralHplc(),
  'assay-by-hplc-uv': (c) => const AssayByHplcUv(),
  'content-uniformity-usp-905': (c) => const ContentUniformityUsp905(),
  'acceptance-value-calculator': (c) => const AcceptanceValueCalculator(),
  'acceptance-value-by-weight-variation': (c) => const AcceptanceValueByWeightVariation(),
  'liquid-assay-by-titration': (c) => const LiquidAssayByTitration(),
  'assay-by-titration-solid': (c) => const AssayByTitrationSolid(),
};
