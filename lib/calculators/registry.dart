// GENERATED once from docs_ui_spec + the ChemBrain registry; edit by hand afterwards.
// Titles, descriptions and categories are exactly as LabQuants shows them (54) plus the 5 protocol design sheets.
//
// Adding a calculator screen does NOT require touching this file: put the screen in
// lib/calculators/<category>/<slug>.dart and add one line to lib/calculators/screens.dart.
import 'package:flutter/material.dart';

import '../app/categories.dart';
import 'placeholder.dart';
import 'screens.dart';

/// One calculator (or design sheet) shown on the home grid and opened at /c/<slug>.
class CalculatorEntry {
  const CalculatorEntry({
    required this.slug,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    required this.builder,
  });

  /// URL segment: /c/<slug>.
  final String slug;
  final String title;
  final String description;

  /// The chip label of the category, e.g. 'Assay, CU & RS' (see lib/app/categories.dart).
  final String category;
  final IconData icon;

  /// Builds the screen. Defaults to the entry in `screens` (screens.dart), else a [PlaceholderCalculator].
  final WidgetBuilder builder;
}

Widget _screen(BuildContext context, String slug) {
  final b = screens[slug];
  if (b != null) return b(context);
  return PlaceholderCalculator(calculatorBySlug(slug)!);
}

CalculatorEntry _e(String slug, String title, String description, String category) => CalculatorEntry(
      slug: slug,
      title: title,
      description: description,
      category: category,
      icon: categoryByChip(category).icon,
      builder: (c) => _screen(c, slug),
    );

CalculatorEntry? calculatorBySlug(String slug) {
  for (final c in calculators) {
    if (c.slug == slug) return c;
  }
  return null;
}

final List<CalculatorEntry> calculators = [
  _e('statistical-calculator', 'Statistical Calculator', 'Mean, SD, %RSD, confidence intervals and outlier tests', 'Validation Calcs'),
  _e('linearity-and-lod-loq', 'Linearity and LOD-LOQ', 'Regression, residuals, LOD and LOQ from the calibration line', 'Validation Calcs'),
  _e('method-precision-assay', 'Method Precision — Assay', 'Six replicate preparations, % assay, SD, %RSD and 95% CI', 'Validation Calcs'),
  _e('method-precision-by-recovery-assay', 'Method Precision by Recovery — Assay', 'Six spiked placebo sets at 100%, % recovery, %RSD and 95% CI', 'Validation Calcs'),
  _e('recovery-assay-solid-spike', 'Recovery — Assay (Solid Spike)', 'Three-level solid-spike assay recovery with level & overall RSD', 'Validation Calcs'),
  _e('recovery-dissolution-solid-spike', 'Recovery — Dissolution (Solid Spike)', 'Three-level solid-spike dissolution recovery across vessels', 'Validation Calcs'),
  _e('recovery-dissolution-liquid-spike', 'Recovery — Dissolution (Liquid Spike)', 'Three-level liquid-spike dissolution recovery with common or level stocks', 'Validation Calcs'),
  _e('filter-compatibility-related-substances', 'Filter Compatibility — Related Substances', 'Impurity % diff, total diff and new-peak detection across filters', 'Validation Calcs'),
  _e('sample-solution-stability-related-substances', 'Sample Solution Stability — Related Substances', 'Single sample impurity growth (|diff| vs %RSD tiering, new peak check & stable hours)', 'Validation Calcs'),
  _e('standard-solution-stability-related-substances', 'Standard Solution Stability — Related Substances', 'Multi-compound standard stability (% diff vs initial & stable-up-to hours)', 'Validation Calcs'),
  _e('linearity-assay-and-dissolution', 'Linearity — Assay & Dissolution', 'Multi-level calibration regression, r, R², % Y-intercept, RSS & plot', 'Validation Calcs'),
  _e('filter-compatibility-assay', 'Filter Compatibility — Assay', 'Three filters × two discard volumes vs centrifuged reference', 'Validation Calcs'),
  _e('filter-compatibility-dissolution', 'Filter Compatibility — Dissolution', 'Six dissolution samples across centrifuged reference & 3 filters', 'Validation Calcs'),
  _e('method-precision-liquid-assay-by-titration', 'Method Precision — Liquid Assay by Titration', 'Six-replicate liquid titration precision with blank, molarity ratio and aliquot factor', 'Validation Calcs'),
  _e('method-precision-liquid-assay-by-back-titration', 'Method Precision — Liquid Assay by Back Titration', 'Six-replicate liquid back-titration precision (Blank − Burette)', 'Validation Calcs'),
  _e('loq-precision-related-substances', 'LOQ Precision — Related Substances', 'Six-replicate LOQ precision (% RSD and lowest S/N) across compounds', 'Validation Calcs'),
  _e('linearity-rrf-and-lod-loq-related-substances', 'Linearity, RRF & LOD/LOQ — Related Substances', 'Impurity calibration curve, residuals, ICH Q2 LOD/LOQ prediction and RRF/CF', 'Validation Calcs'),
  _e('method-precision-related-substances', 'Method Precision — Related Substances', 'Six preparations for known/unknown impurities with |diff| vs %RSD tiering', 'Validation Calcs'),
  _e('recovery-accuracy-related-substances', 'Recovery (Accuracy) — Related Substances', 'Impurity stock spiking recovery across LOQ and target levels vs unspiked baseline', 'Validation Calcs'),
  _e('solution-stability', 'Solution Stability', 'Standard & sample % difference over time and stable-up-to duration', 'Validation Calcs'),
  _e('swab-recovery-cleaning-validation', 'Swab Recovery — Cleaning Validation', 'Cleaning validation swab recovery across spiked test plates', 'Validation Calcs'),
  _e('assay-validation-design', 'Assay Validation Design', 'ICH Q2(R2) assay validation: preparations, acceptance criteria and protocol design', 'Validation Protocol Design'),
  _e('dissolution-validation-design', 'Dissolution Validation Design', 'ICH Q2(R2) dissolution validation: preparations, acceptance criteria and protocol design', 'Validation Protocol Design'),
  _e('related-substances-validation-design', 'Related Substances Validation Design', 'ICH Q2(R2) related substances validation design with impurity levels and criteria', 'Validation Protocol Design'),
  _e('residual-solvents-gc-hs-validation-design', 'GC-HS Validation (Residual Solvents)', 'Residual solvents GC-HS validation design: preparations and acceptance criteria', 'Validation Protocol Design'),
  _e('protocol-author', 'ICH Q2(R2) Protocol & SOP Author', 'Author the full validation protocol and SOP document, optionally from a design', 'Validation Protocol Design'),
  _e('ich-q3a-b-impurity-limits', 'ICH Q3A/B Impurity Limits', 'Reporting, identification and qualification thresholds', 'ICH'),
  _e('ich-q3c-solvent-limits', 'ICH Q3C Solvent Limits', 'PDE, concentration limits and Option 1 / Option 2', 'ICH'),
  _e('ich-q3d-elemental-impurities', 'ICH Q3D Elemental Impurities', 'PDE-based limits per route, J-value and control threshold', 'ICH'),
  _e('nitrosamine-ai-limits-ich-m7', 'Nitrosamine AI Limits (ICH M7)', 'AI, LTL and multiple-nitrosamine limits', 'ICH'),
  _e('media-addition-dissolution', 'Media Addition — Dissolution', 'Sequential 2–3 media addition to the same vessel with drug carry-forward & USP <711>', 'Dissolution'),
  _e('media-change-dissolution', 'Media Change — Dissolution', '2–3 stage media change (fresh volume per stage) with earlier-stage carry-forward option & USP <711>', 'Dissolution'),
  _e('dissolution-profile', 'Dissolution Profile', '% released per time point with volume and drug replacement', 'Dissolution'),
  _e('f1-and-f2-calculation', 'f1 & f2 Calculation', 'Difference and similarity factors between two profiles', 'Dissolution'),
  _e('assay-liquid-oral-hplc', 'Assay — Liquid Oral (HPLC)', 'Liquid oral assay by HPLC using sample weight & density (wt/mL), replicate areas & NLT/NMT limits', 'Assay, CU & RS'),
  _e('multiple-standards-related-substances', 'Multiple Standards — Related Substances', 'Related substances using up to 15 individual impurity standards plus API std (RRF/CF) & NMT compliance', 'Assay, CU & RS'),
  _e('liquid-assay-by-titration', 'Liquid Assay by Titration', 'Assay of liquids by volume or weight, with density', 'Assay, CU & RS'),
  _e('assay-by-hplc-uv', 'Assay by HPLC / UV', 'Standard and sample calculation with replicate statistics', 'Assay, CU & RS'),
  _e('assay-by-titration-solid', 'Assay by Titration (Solid)', 'Titrant factor, blank and % assay of solids', 'Assay, CU & RS'),
  _e('content-uniformity-usp-905', 'Content Uniformity (USP <905>)', 'Acceptance value from individual unit results', 'Assay, CU & RS'),
  _e('acceptance-value-calculator', 'Acceptance Value Calculator', 'AV directly from unit assay values', 'Assay, CU & RS'),
  _e('acceptance-value-by-weight-variation', 'Acceptance Value by Weight Variation', 'AV from unit weights and the blend assay', 'Assay, CU & RS'),
  _e('related-substances', 'Related Substances', 'Known and unknown impurities from peak areas, RRF and limits', 'Assay, CU & RS'),
  _e('residual-solvents-ovi', 'Residual Solvents (OVI)', 'Solvent content in ppm from GC peak areas', 'Assay, CU & RS'),
  _e('chromatographic-adjustments-as-per-usp-and-ep', 'Chromatographic Adjustments as per USP & EP', 'Allowed changes to column, flow, gradient and injection', 'Utilities'),
  _e('hplc-gradient-calculator', 'HPLC Gradient Calculator', 'Mobile phase volumes needed for a gradient run sequence', 'Utilities'),
  _e('solution-preparation', 'Solution Preparation', 'Weights and volumes for molar, normal and % solutions', 'Utilities'),
  _e('buffer-preparation', 'Buffer Preparation', 'Buffer recipes, pH adjustment and quantities', 'Utilities'),
  _e('loss-on-drying', 'Loss on Drying', 'LOD % with replicate weighings', 'Utilities'),
  _e('karl-fischer-water-content', 'Karl Fischer Water Content', 'KF factor and water % with replicates', 'Utilities'),
  _e('residue-on-ignition', 'Residue on Ignition', 'Sulphated ash % from crucible weights', 'Utilities'),
  _e('arrhenius-shelf-life-predictor-asap', 'Arrhenius Shelf-Life Predictor (ASAP)', 'Accelerated stability shelf-life by the Arrhenius model', 'Stability'),
  _e('regulatory-shelf-life-ich-q1e', 'Regulatory Shelf-Life (ICH Q1E)', 'Shelf-life from regression with confidence limits', 'Stability'),
  _e('friability-and-hardness', 'Friability & Hardness', 'Friability % and hardness statistics', 'Physical'),
];
