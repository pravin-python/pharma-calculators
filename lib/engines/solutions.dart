// Volumetric solution preparation and standardisation - pure Dart engine (no Flutter imports).
//
// Purpose: port of the LabQuants `solution_select`, `solution_prep` and `solution_std` calculators, plus the
// 59-solution catalogue (molecular weight, primary standard, concentrated liquid reagent strength).
// Source corpus: test_fixtures/{solution_prep,solution_select,solution_std,solution_catalog}.json (captured
// LabQuants API request/response pairs; solution_catalog is a 59-solution x molarity grid).
// Verification: test/engines/solutions_test.dart - all cases match (same as the TypeScript port).

import 'dart:math' as math;

bool _isNum(num? x) => x != null && x.isFinite;

String _toFixed(double v, int dp) => (v == 0 ? 0.0 : v).toStringAsFixed(dp);

/// JavaScript `String(number)` for the common cases (integers print without ".0").
String jsNumberString(double v) {
  if (v == v.truncateToDouble() && v.abs() < 1e21) return v.toInt().toString();
  return v.toString();
}

/// Volume of titrant the primary standard weight is estimated for, mL.
const double standardizationAliquotMl = 25;

/// How many standardisation sets (weight + titrant volume) there are.
const int standardizationSets = 3;

class LiquidReagent {
  /// Formula as printed in the instruction, e.g. "H2SO4".
  final String formula;

  /// Strength as printed, e.g. "36%" or "Liquid".
  final String descriptor;

  /// Assay used in the maths, % w/w.
  final double pct;
  final String densityText;

  /// Density used in the maths, g/mL.
  final double density;

  const LiquidReagent({
    required this.formula,
    required this.descriptor,
    required this.pct,
    required this.densityText,
    required this.density,
  });
}

class VolumetricSolution {
  final String name;
  final String mw;
  final String primaryName;
  final String primaryFactor;
  final LiquidReagent? liquid;

  const VolumetricSolution({
    required this.name,
    required this.mw,
    required this.primaryName,
    required this.primaryFactor,
    this.liquid,
  });
}

const List<VolumetricSolution> volumetricSolutions = [
  VolumetricSolution(name: "Sodium Hydroxide", mw: "40.00", primaryName: "Potassium Hydrogen Phthalate (KHP)", primaryFactor: "204.22"),
  VolumetricSolution(name: "Potassium Hydroxide", mw: "56.11", primaryName: "Potassium Hydrogen Phthalate (KHP)", primaryFactor: "204.22"),
  VolumetricSolution(name: "Hydrochloric Acid", mw: "36.46", primaryName: "Sodium Carbonate (Na₂CO₃)", primaryFactor: "105.99", liquid: LiquidReagent(formula: "HCl", descriptor: "36%", pct: 36.0, densityText: "1.18", density: 1.18)),
  VolumetricSolution(name: "Sulfuric Acid", mw: "98.08", primaryName: "Sodium Carbonate (Na₂CO₃)", primaryFactor: "105.99", liquid: LiquidReagent(formula: "H₂SO₄", descriptor: "98%", pct: 98.0, densityText: "1.84", density: 1.84)),
  VolumetricSolution(name: "Perchloric Acid", mw: "100.46", primaryName: "Potassium Hydrogen Phthalate (KHP)", primaryFactor: "204.22", liquid: LiquidReagent(formula: "HClO₄", descriptor: "70%", pct: 70.0, densityText: "1.67", density: 1.67)),
  VolumetricSolution(name: "Potassium Permanganate", mw: "158.04", primaryName: "Sodium Oxalate (Na₂C₂O₄)", primaryFactor: "134.00"),
  VolumetricSolution(name: "Silver Nitrate", mw: "169.87", primaryName: "Sodium Chloride (NaCl)", primaryFactor: "58.44"),
  VolumetricSolution(name: "Sodium Carbonate", mw: "105.99", primaryName: "Sodium Carbonate is a Primary Standard", primaryFactor: "105.99"),
  VolumetricSolution(name: "Potassium Hydrogen Phthalate", mw: "204.22", primaryName: "KHP", primaryFactor: "204.22"),
  VolumetricSolution(name: "EDTA", mw: "372.24", primaryName: "Zinc Sulfate (ZnSO₄)", primaryFactor: "161.47"),
  VolumetricSolution(name: "Oxalic Acid", mw: "90.03", primaryName: "Oxalic Acid", primaryFactor: "90.03"),
  VolumetricSolution(name: "Nitric Acid", mw: "63.01", primaryName: "Sodium Carbonate (Na₂CO₃)", primaryFactor: "105.99", liquid: LiquidReagent(formula: "HNO₃", descriptor: "69%", pct: 69.0, densityText: "1.42", density: 1.42)),
  VolumetricSolution(name: "Acetic Acid", mw: "60.05", primaryName: "Sodium Carbonate (Na₂CO₃)", primaryFactor: "105.99", liquid: LiquidReagent(formula: "CH₃COOH", descriptor: "99%", pct: 99.0, densityText: "1.05", density: 1.05)),
  VolumetricSolution(name: "Ammonium Hydroxide", mw: "35.05", primaryName: "Potassium Hydrogen Phthalate (KHP)", primaryFactor: "204.22", liquid: LiquidReagent(formula: "NH₄OH", descriptor: "28%", pct: 28.0, densityText: "0.90", density: 0.9)),
  VolumetricSolution(name: "Calcium Hydroxide", mw: "74.09", primaryName: "Potassium Hydrogen Phthalate (KHP)", primaryFactor: "204.22"),
  VolumetricSolution(name: "Sodium Thiosulfate", mw: "158.11", primaryName: "Potassium Dichromate (K₂Cr₂O₇)", primaryFactor: "294.18"),
  VolumetricSolution(name: "Barium Chloride", mw: "208.23", primaryName: "Sodium Sulfate (Na₂SO₄)", primaryFactor: "142.04"),
  VolumetricSolution(name: "Zinc Sulfate", mw: "161.47", primaryName: "EDTA", primaryFactor: "372.24"),
  VolumetricSolution(name: "Copper Sulfate", mw: "159.61", primaryName: "Sodium Thiosulfate (Na₂S₂O₃)", primaryFactor: "158.11"),
  VolumetricSolution(name: "Sodium Chloride", mw: "58.44", primaryName: "Silver Nitrate (AgNO₃)", primaryFactor: "169.87"),
  VolumetricSolution(name: "Iodine", mw: "253.81", primaryName: "Arsenic Trioxide (As₂O₃)", primaryFactor: "197.84"),
  VolumetricSolution(name: "Ceric Ammonium Sulfate", mw: "632.55", primaryName: "Arsenic Trioxide (As₂O₃)", primaryFactor: "197.84"),
  VolumetricSolution(name: "Ferrous Ammonium Sulfate", mw: "392.14", primaryName: "Potassium Dichromate (K₂Cr₂O₇)", primaryFactor: "294.18"),
  VolumetricSolution(name: "Sodium Methoxide", mw: "54.02", primaryName: "Benzoic Acid", primaryFactor: "122.12", liquid: LiquidReagent(formula: "NaOMe", descriptor: "25% in MeOH", pct: 25.0, densityText: "0.945", density: 0.945)),
  VolumetricSolution(name: "Tetrabutylammonium Hydroxide", mw: "259.47", primaryName: "Benzoic Acid", primaryFactor: "122.12", liquid: LiquidReagent(formula: "TBAH", descriptor: "40% aq", pct: 40.0, densityText: "0.995", density: 0.995)),
  VolumetricSolution(name: "Perchloric Acid (in GAA)", mw: "100.46", primaryName: "Potassium Hydrogen Phthalate (KHP)", primaryFactor: "204.22", liquid: LiquidReagent(formula: "HClO₄", descriptor: "70%", pct: 70.0, densityText: "1.67", density: 1.67)),
  VolumetricSolution(name: "Lead Nitrate", mw: "331.21", primaryName: "Sodium Sulfate (Na₂SO₄)", primaryFactor: "142.04"),
  VolumetricSolution(name: "Ammonium Thiocyanate", mw: "76.12", primaryName: "Silver Nitrate (AgNO₃)", primaryFactor: "169.87"),
  VolumetricSolution(name: "Potassium Thiocyanate", mw: "97.18", primaryName: "Silver Nitrate (AgNO₃)", primaryFactor: "169.87"),
  VolumetricSolution(name: "Sodium Nitrite", mw: "69.00", primaryName: "Sulfanilamide", primaryFactor: "172.21"),
  VolumetricSolution(name: "Lithium Methoxide", mw: "37.97", primaryName: "Benzoic Acid", primaryFactor: "122.12"),
  VolumetricSolution(name: "Potassium Dichromate", mw: "294.18", primaryName: "Primary Standard (K₂Cr₂O₇)", primaryFactor: "294.18"),
  VolumetricSolution(name: "Potassium Bromate", mw: "167.00", primaryName: "Sodium Thiosulfate (Na₂S₂O₃)", primaryFactor: "158.11"),
  VolumetricSolution(name: "Potassium Iodate", mw: "214.00", primaryName: "Sodium Thiosulfate (Na₂S₂O₃)", primaryFactor: "158.11"),
  VolumetricSolution(name: "Sodium Arsenite", mw: "129.91", primaryName: "Iodine (I₂)", primaryFactor: "253.81"),
  VolumetricSolution(name: "Titanous Chloride", mw: "154.23", primaryName: "Ferric Ammonium Sulfate", primaryFactor: "482.25", liquid: LiquidReagent(formula: "TiCl₃", descriptor: "20% in HCl", pct: 20.0, densityText: "1.28", density: 1.28)),
  VolumetricSolution(name: "Sodium Tetraphenylborate", mw: "342.22", primaryName: "Quaternary Ammonium Salt", primaryFactor: "300.00"),
  VolumetricSolution(name: "Magnesium Chloride", mw: "95.21", primaryName: "EDTA", primaryFactor: "372.24"),
  VolumetricSolution(name: "Calcium Chloride", mw: "110.98", primaryName: "EDTA", primaryFactor: "372.24"),
  VolumetricSolution(name: "Phosphoric Acid", mw: "98.00", primaryName: "Sodium Hydroxide (NaOH)", primaryFactor: "40.00", liquid: LiquidReagent(formula: "H₃PO₄", descriptor: "85%", pct: 85.0, densityText: "1.685", density: 1.685)),
  VolumetricSolution(name: "Ferrous Sulfate", mw: "278.02", primaryName: "Potassium Permanganate (KMnO₄)", primaryFactor: "158.04"),
  VolumetricSolution(name: "Zinc Chloride", mw: "136.29", primaryName: "EDTA", primaryFactor: "372.24"),
  VolumetricSolution(name: "Cupric Sulfate", mw: "159.61", primaryName: "Sodium Thiosulfate (Na₂S₂O₃)", primaryFactor: "158.11"),
  VolumetricSolution(name: "Barium Hydroxide", mw: "171.34", primaryName: "Potassium Hydrogen Phthalate (KHP)", primaryFactor: "204.22"),
  VolumetricSolution(name: "Sodium Bicarbonate", mw: "84.01", primaryName: "Hydrochloric Acid (HCl)", primaryFactor: "36.46"),
  VolumetricSolution(name: "Arsenic Trioxide", mw: "197.84", primaryName: "Iodine (I₂)", primaryFactor: "253.81"),
  VolumetricSolution(name: "Bromine", mw: "159.81", primaryName: "Sodium Thiosulfate (Na₂S₂O₃)", primaryFactor: "158.11", liquid: LiquidReagent(formula: "Br₂", descriptor: "Liquid", pct: 100.0, densityText: "3.10", density: 3.1)),
  VolumetricSolution(name: "Magnesium Sulfate", mw: "120.37", primaryName: "EDTA", primaryFactor: "372.24"),
  VolumetricSolution(name: "Mercuric Nitrate", mw: "324.60", primaryName: "Sodium Chloride (NaCl)", primaryFactor: "58.44"),
  VolumetricSolution(name: "Sodium Lauryl Sulfate", mw: "288.37", primaryName: "Benzethonium Chloride", primaryFactor: "448.08"),
  VolumetricSolution(name: "Potassium Methoxide", mw: "70.13", primaryName: "Benzoic Acid", primaryFactor: "122.12"),
  VolumetricSolution(name: "Trifluoroacetic Acid", mw: "114.02", primaryName: "Sodium Hydroxide (NaOH)", primaryFactor: "40.00", liquid: LiquidReagent(formula: "TFA", descriptor: "99%", pct: 99.0, densityText: "1.489", density: 1.489)),
  VolumetricSolution(name: "Pyridine", mw: "79.10", primaryName: "Perchloric Acid", primaryFactor: "100.46", liquid: LiquidReagent(formula: "Pyridine", descriptor: "99%", pct: 99.0, densityText: "0.982", density: 0.982)),
  VolumetricSolution(name: "Hydrazine Sulfate", mw: "130.12", primaryName: "Iodine (I₂)", primaryFactor: "253.81"),
  VolumetricSolution(name: "Hydrogen Peroxide", mw: "34.01", primaryName: "Potassium Permanganate (KMnO₄)", primaryFactor: "158.04", liquid: LiquidReagent(formula: "H₂O₂", descriptor: "30%", pct: 30.0, densityText: "1.11", density: 1.11)),
  VolumetricSolution(name: "Chloramine-T", mw: "227.64", primaryName: "Sodium Thiosulfate (Na₂S₂O₃)", primaryFactor: "158.11"),
  VolumetricSolution(name: "Bromocresol Green", mw: "698.02", primaryName: "N/A (Indicator)", primaryFactor: "0.00"),
  VolumetricSolution(name: "Bromothymol Blue", mw: "624.38", primaryName: "N/A (Indicator)", primaryFactor: "0.00"),
  VolumetricSolution(name: "Phenolphthalein", mw: "318.33", primaryName: "N/A (Indicator)", primaryFactor: "0.00"),
];

/// Exact (case-sensitive) lookup, as the original does.
VolumetricSolution? solutionByName(String name) {
  for (final s in volumetricSolutions) {
    if (s.name == name) return s;
  }
  return null;
}

/// `solution_select`: catalogue facts for a solution, and the primary-standard weight when a positive molarity
/// is given. An unknown name returns an empty map.
Map<String, dynamic> selectSolution(String name, double? molarity) {
  final sol = solutionByName(name);
  if (sol == null) return {};
  final out = <String, dynamic>{
    'mw': sol.mw,
    'primaryName': sol.primaryName,
    'primaryFactor': sol.primaryFactor,
  };
  if (_isNum(molarity) && molarity! > 0) {
    out['primaryWt'] = _toFixed(standardizationAliquotMl * molarity * double.parse(sol.primaryFactor), 2);
  }
  return out;
}

class SolutionPreparation {
  /// Grams to dissolve, or mL of concentrated reagent to take (2 decimals).
  final String? wt;
  final String? suggestion;

  /// Target molarity as a plain number string.
  final String? theoretical;

  /// Estimated primary-standard weight for 25 mL of titrant, mg.
  final String? primaryWt;

  const SolutionPreparation({this.wt, this.suggestion, this.theoretical, this.primaryWt});

  Map<String, dynamic> toJson() => {
        if (wt != null) 'wt': wt,
        if (suggestion != null) 'suggestion': suggestion,
        if (theoretical != null) 'theoretical': theoretical,
        if (primaryWt != null) 'primaryWt': primaryWt,
      };
}

/// What to weigh or measure for [volumeMl] of a [molarity] M solution of [name], and the primary-standard
/// weight to standardise it against. Without a positive molarity nothing is returned; without a positive
/// molecular weight or volume only the primary-standard weight is.
SolutionPreparation prepareSolution(String name, double? molarity, double? mw, double? volumeMl) {
  if (!_isNum(molarity) || molarity! <= 0) return const SolutionPreparation();
  String? wt;
  String? suggestion;
  String? theoretical;
  if (_isNum(mw) && mw! > 0 && _isNum(volumeMl) && volumeMl! > 0) {
    final grams = (molarity * mw * volumeMl) / 1000;
    final liquid = solutionByName(name)?.liquid;
    final volumeText = jsNumberString(volumeMl);
    if (liquid != null) {
      wt = _toFixed(grams / ((liquid.pct / 100) * liquid.density), 2);
      suggestion = 'Take $wt mL of concentrated ${liquid.formula} (${liquid.descriptor}, d=${liquid.densityText} g/mL)'
          ' and dilute to $volumeText mL.';
    } else {
      wt = _toFixed(grams, 2);
      suggestion = 'Dissolve $wt g of $name in diluent to make $volumeText mL.';
    }
    theoretical = jsNumberString(molarity);
  }
  final sol = solutionByName(name);
  // Multiplication order matters: it reproduces the original's rounding on exact .xx5 ties.
  final primaryWt =
      sol != null ? _toFixed(standardizationAliquotMl * molarity * double.parse(sol.primaryFactor), 2) : null;
  return SolutionPreparation(wt: wt, suggestion: suggestion, theoretical: theoretical, primaryWt: primaryWt);
}

class Standardization {
  /// One molarity per set, 5 decimals; '' where the set is unusable.
  final List<String> molarities;

  /// Mean molarity (5 decimals) and %RSD (2 decimals); '' when no set is usable.
  final String avg;
  final String rsd;

  const Standardization({required this.molarities, required this.avg, required this.rsd});

  Map<String, dynamic> toJson() => {'molarities': molarities, 'avg': avg, 'rsd': rsd};
}

/// Molarity = (mass x purity) / ((V - blank) x factor), per set. Purity defaults to 100 % and the blank to 0
/// when empty. A set needs a positive weight and titrant volume, and the factor must be positive.
Standardization standardizeSolution({
  required double? purity,
  required double? blank,
  required double? factor,
  required List<double?> mass,
  required List<double?> vol,
}) {
  final pur = _isNum(purity) ? purity! : 100.0;
  final blk = _isNum(blank) ? blank! : 0.0;
  final molarities = <double?>[];
  for (var i = 0; i < standardizationSets; i++) {
    final m = i < mass.length ? mass[i] : null;
    final v = i < vol.length ? vol[i] : null;
    final net = _isNum(v) ? v! - blk : 0.0;
    molarities.add(
      _isNum(factor) && factor! > 0 && _isNum(m) && m! > 0 && _isNum(v) && v! > 0 && net != 0
          ? (m * (pur / 100)) / (net * factor)
          : null,
    );
  }
  final used = molarities.whereType<double>().toList();
  final text = molarities.map((m) => m == null ? '' : _toFixed(m, 5)).toList();
  if (used.isEmpty) return Standardization(molarities: text, avg: '', rsd: '');
  final avg = used.fold<double>(0, (a, b) => a + b) / used.length;
  final sd = used.length > 1
      ? math.sqrt(used.fold<double>(0, (a, b) => a + (b - avg) * (b - avg)) / (used.length - 1))
      : 0.0;
  return Standardization(
    molarities: text,
    avg: _toFixed(avg, 5),
    rsd: _toFixed(avg != 0 ? (sd / avg) * 100 : 0.0, 2),
  );
}
