// Buffer preparation: mass of buffer salt for a target concentration and volume - pure Dart engine
// (no Flutter imports), plus the 31-buffer catalogue.
//
// Purpose: port of the LabQuants `buffer_mass` calculator and the preparation text.
// Source corpus: test_fixtures/buffer_mass.json (captured LabQuants API request/response pairs).
// Verification: test/engines/buffers_test.dart - all cases match (same as the TypeScript port).

bool _isNum(num? x) => x != null && x.isFinite;

class BufferSystem {
  final String name;
  final String description;
  final double mw;
  final String salt;

  /// Says "desired pH"; the calculator replaces that with the pH the analyst entered.
  final String procedure;

  const BufferSystem({
    required this.name,
    required this.description,
    required this.mw,
    required this.salt,
    required this.procedure,
  });
}

const List<BufferSystem> bufferSystems = [
  BufferSystem(name: "Potassium Dihydrogen Phosphate Buffer", description: "Commonly used in HPLC and dissolution testing. Also known as Monobasic Potassium Phosphate.", mw: 136.09, salt: "Potassium Dihydrogen Phosphate (KH2PO4)", procedure: "Adjust to desired pH with 0.1M/0.2M KOH or Phosphoric Acid (H3PO4)."),
  BufferSystem(name: "Dipotassium Hydrogen Phosphate Buffer", description: "Used alongside monobasic potassium phosphate to create specific pH buffers. Also known as Dibasic Potassium Phosphate.", mw: 174.2, salt: "Dipotassium Hydrogen Phosphate (K2HPO4)", procedure: "Adjust to desired pH with 0.1M/0.2M KOH or Phosphoric Acid (H3PO4)."),
  BufferSystem(name: "Sodium Dihydrogen Phosphate Buffer", description: "Common HPLC buffer. Also known as Monobasic Sodium Phosphate.", mw: 119.98, salt: "Sodium Dihydrogen Phosphate Anhydrous (NaH2PO4)", procedure: "Adjust to desired pH with 0.1M/0.2M NaOH or Phosphoric Acid (H3PO4)."),
  BufferSystem(name: "Disodium Hydrogen Phosphate Buffer", description: "Often used with monobasic sodium phosphate. Also known as Dibasic Sodium Phosphate.", mw: 141.96, salt: "Disodium Hydrogen Phosphate (Na2HPO4)", procedure: "Adjust to desired pH with 0.1M/0.2M NaOH or Phosphoric Acid (H3PO4)."),
  BufferSystem(name: "Ammonium Dihydrogen Phosphate Buffer", description: "Volatile-friendly phosphate buffer for specific analytical needs.", mw: 115.03, salt: "Ammonium Dihydrogen Phosphate (NH4H2PO4)", procedure: "Adjust to desired pH with Ammonia solution or Phosphoric Acid."),
  BufferSystem(name: "Diammonium Hydrogen Phosphate Buffer", description: "Another volatile-friendly phosphate buffer.", mw: 132.06, salt: "Diammonium Hydrogen Phosphate ((NH4)2HPO4)", procedure: "Adjust to desired pH with Ammonia solution or Phosphoric Acid."),
  BufferSystem(name: "Acetate Buffer", description: "Widely used in dissolution and biochemical assays.", mw: 82.03, salt: "Sodium Acetate (NaC2H3O2)", procedure: "Adjust to desired pH with Glacial Acetic Acid or diluted Acetic Acid."),
  BufferSystem(name: "Citrate Buffer", description: "Low pH buffer for weakly basic drug substances.", mw: 210.14, salt: "Citric Acid (C6H8O7) or Sodium Citrate", procedure: "Adjust to desired pH with Sodium Hydroxide (NaOH) or HCl."),
  BufferSystem(name: "Ammonium Acetate Buffer", description: "Volatile buffer used in LC-MS methods.", mw: 77.08, salt: "Ammonium Acetate (CH3COONH4)", procedure: "Adjust to desired pH with Glacial Acetic Acid or Ammonia."),
  BufferSystem(name: "Ammonium Formate Buffer", description: "Highly volatile buffer suitable for LC-MS.", mw: 63.06, salt: "Ammonium Formate (CH5NO2)", procedure: "Adjust to desired pH with Formic Acid or Ammonia."),
  BufferSystem(name: "Borate Buffer", description: "Basic buffer used in various analytical applications.", mw: 381.37, salt: "Sodium Tetraborate Decahydrate (Borax)", procedure: "Adjust to desired pH with HCl or NaOH."),
  BufferSystem(name: "Sodium Carbonate Buffer", description: "High pH buffer for specific analytical needs.", mw: 105.99, salt: "Sodium Carbonate (Na2CO3)", procedure: "Adjust to desired pH with HCl or NaOH."),
  BufferSystem(name: "Sodium Bicarbonate Buffer", description: "Used for buffers in the moderately alkaline range.", mw: 84.01, salt: "Sodium Bicarbonate (NaHCO3)", procedure: "Adjust to desired pH with HCl or NaOH."),
  BufferSystem(name: "Tris Buffer", description: "Common buffer for biological separations.", mw: 121.14, salt: "Tris base (C4H11NO3)", procedure: "Adjust to desired pH with 1N Hydrochloric Acid (HCl)."),
  BufferSystem(name: "Sodium Formate Buffer", description: "Useful buffer for LC-MS at lower pH ranges.", mw: 68.01, salt: "Sodium Formate (NaHCO2)", procedure: "Adjust to desired pH with Formic Acid."),
  BufferSystem(name: "Potassium Acetate Buffer", description: "Commonly used in molecular biology and protein precipitation.", mw: 98.14, salt: "Potassium Acetate (CH3CO2K)", procedure: "Adjust to desired pH with Acetic Acid."),
  BufferSystem(name: "Ammonium Bicarbonate Buffer", description: "Volatile buffer used in mass spectrometry and lyophilization.", mw: 79.06, salt: "Ammonium Bicarbonate (NH4HCO3)", procedure: "Adjust to desired pH with Formic Acid, Acetic Acid, or Ammonia."),
  BufferSystem(name: "HEPES Buffer", description: "4-(2-hydroxyethyl)-1-piperazineethanesulfonic acid. Zwitterionic buffer commonly used in cell culture and biological research.", mw: 238.3, salt: "HEPES (C8H18N2O4S)", procedure: "Adjust to desired pH with NaOH or KOH."),
  BufferSystem(name: "MES Buffer", description: "2-(N-morpholino)ethanesulfonic acid. Good's buffer for slightly acidic biological solutions.", mw: 195.24, salt: "MES (C6H13NO4S)", procedure: "Adjust to desired pH with NaOH or KOH."),
  BufferSystem(name: "MOPS Buffer", description: "3-(N-morpholino)propanesulfonic acid. Good's buffer excellent for RNA/protein separations.", mw: 209.26, salt: "MOPS (C7H15NO4S)", procedure: "Adjust to desired pH with NaOH or KOH."),
  BufferSystem(name: "Glycine Buffer", description: "Used in electrophoresis and low pH applications.", mw: 75.07, salt: "Glycine (C2H5NO2)", procedure: "Adjust to desired pH with HCl or NaOH."),
  BufferSystem(name: "Bicine Buffer", description: "N,N-Bis(2-hydroxyethyl)glycine. Good's buffer for low temperature biochemical work.", mw: 163.17, salt: "Bicine (C6H13NO4)", procedure: "Adjust to desired pH with NaOH or KOH."),
  BufferSystem(name: "Tricine Buffer", description: "N-[Tris(hydroxymethyl)methyl]glycine. Commonly used in SDS-PAGE and peptide separations.", mw: 179.17, salt: "Tricine (C6H13NO5)", procedure: "Adjust to desired pH with NaOH or KOH."),
  BufferSystem(name: "CHES Buffer", description: "2-(Cyclohexylamino)ethanesulfonic acid. Useful for enzymology at highly alkaline pH ranges.", mw: 207.29, salt: "CHES (C2H11NO3S)", procedure: "Adjust to desired pH with NaOH or KOH."),
  BufferSystem(name: "CAPS Buffer", description: "3-(Cyclohexylamino)-1-propanesulfonic acid. Highly alkaline buffer used for protein transfer/blotting.", mw: 221.32, salt: "CAPS (C9H19NO3S)", procedure: "Adjust to desired pH with NaOH or KOH."),
  BufferSystem(name: "PIPES Buffer", description: "Piperazine-N,N'-bis(2-ethanesulfonic acid). Buffer minimizing metal ion binding, good for cell culture.", mw: 302.37, salt: "PIPES (C8H18N2O6S2)", procedure: "Adjust to desired pH with NaOH or KOH."),
  BufferSystem(name: "TES Buffer", description: "N-[Tris(hydroxymethyl)methyl]-2-aminoethanesulfonic acid. Zwitterionic Good's buffer for complex biological systems.", mw: 229.25, salt: "TES (C6H15NO6S)", procedure: "Adjust to desired pH with NaOH or KOH."),
  BufferSystem(name: "ADA Buffer", description: "N-(2-Acetamido)iminodiacetic acid. A buffer that binds metal ions to some degree, useful in certain metal-dependent assays.", mw: 190.15, salt: "ADA (C6H10N2O5)", procedure: "Adjust to desired pH with NaOH or KOH."),
  BufferSystem(name: "Bis-Tris Buffer", description: "2,2-Bis(hydroxymethyl)-2,2',2''-nitrilotriethanol. Used broadly in native PAGE and protein crystallization.", mw: 209.24, salt: "Bis-Tris (C8H19NO5)", procedure: "Adjust to desired pH with HCl."),
  BufferSystem(name: "Maleate Buffer", description: "Aqueous buffer used in specific spectrophotometric analyses.", mw: 116.07, salt: "Maleic Acid (C4H4O4)", procedure: "Adjust to desired pH with NaOH."),
  BufferSystem(name: "Succinate Buffer", description: "Organic acid buffer frequently used in protein formulation.", mw: 118.09, salt: "Succinic Acid (C4H6O4)", procedure: "Adjust to desired pH with NaOH."),
];

BufferSystem? bufferByName(String name) {
  for (final b in bufferSystems) {
    if (b.name == name) return b;
  }
  return null;
}

/// Mass (g) = concentration (mol/L) x volume (L) x molecular weight. [mM] says the concentration is in mmol/L.
/// Anything missing gives 0, as the original does (a negative concentration is not rejected).
double bufferMass(double? conc, double? volumeMl, bool mM, double? molWt) {
  if (!_isNum(conc) || !_isNum(volumeMl) || !_isNum(molWt)) return 0;
  final molar = mM ? conc! / 1000 : conc!;
  return molar * (volumeMl! / 1000) * molWt!;
}

/// 1000 -> "1000", 250.5 -> "250.5", 100.126 -> "100.13": up to two decimals, no trailing zeros.
String trimNumber(double n) {
  final r = double.parse(n.toStringAsFixed(2));
  if (r == r.truncateToDouble()) return r.toInt().toString();
  return r.toString();
}

/// The three-step preparation text under the result. [ph] is the target pH, or '' when not given.
List<String> bufferProcedure(BufferSystem buffer, double massG, double volumeMl, String ph) {
  final phText = ph.trim();
  return [
    'Weigh exactly ${massG.toStringAsFixed(4)} g of ${buffer.salt} and dissolve it in about '
        '${(volumeMl * 0.8).toStringAsFixed(0)} mL of purified water.',
    phText.isEmpty ? buffer.procedure : buffer.procedure.replaceFirst('desired pH', 'pH $phText'),
    'Transfer to a volumetric flask and make up to ${trimNumber(volumeMl)} mL with purified water. Mix thoroughly.',
  ];
}
