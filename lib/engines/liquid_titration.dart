// Liquid assay by titration (direct or back titration) - pure Dart engine (no Flutter imports).
//
// Purpose: port of the LabQuants `liquid_titration` calculator (also serves the six-replicate method-precision
// variants).
// Source corpus: test_fixtures/liquid_titration.json (250 captured LabQuants API request/response pairs).
// Verification: test/engines/liquid_titration_test.dart - 250/250 cases match (same as the TypeScript port).

import 'dart:math' as math;

enum TitrationMethod { directTitration, backTitration }

const double defaultMolarity = 0.05;

double _num(double? x) => (x != null && x.isFinite) ? x : 0.0;

class LiquidTitrationInput {
  final TitrationMethod method;

  /// Blank burette reading, mL.
  final double? blank;

  /// Titrant factor, mg per mL of titrant.
  final double? factor;

  /// Sample made up to, mL, and the aliquot taken, mL.
  final double? dilution;
  final double? mlTaken;
  final double? theoM;
  final double? actualM;

  /// Weight of the sample, g, and its density, g/mL.
  final double? sampleWt;
  final double? density;

  /// Label claim, mg, per [claimVol] mL.
  final double? lc;
  final double? claimVol;

  /// Burette readings of the replicates; a null entry is a row not run yet (diff 0).
  final List<double?> readings;

  const LiquidTitrationInput({
    required this.method,
    this.blank,
    this.factor,
    this.dilution,
    this.mlTaken,
    this.theoM,
    this.actualM,
    this.sampleWt,
    this.density,
    this.lc,
    this.claimVol,
    required this.readings,
  });
}

class TitrationSet {
  final double diff;
  final double mgPerMl;
  final double mgPerDose;
  final double pct;

  const TitrationSet(this.diff, this.mgPerMl, this.mgPerDose, this.pct);

  Map<String, dynamic> toJson() => {'diff': diff, 'mgPerMl': mgPerMl, 'mgPerDose': mgPerDose, 'pct': pct};
}

class LiquidTitrationResult {
  final List<TitrationSet> sets;
  final double avg;
  final double sd;
  final double rsd;

  const LiquidTitrationResult(this.sets, this.avg, this.sd, this.rsd);

  Map<String, dynamic> toJson() => {
        'sets': sets.map((s) => s.toJson()).toList(),
        'avg': avg,
        'sd': sd,
        'rsd': rsd,
      };
}

LiquidTitrationResult liquidTitration(LiquidTitrationInput i) {
  final blank = _num(i.blank);
  // An empty molarity is taken as 0.05 M; a molarity that is entered but not positive leaves the ratio at 1.
  final theo = i.theoM ?? defaultMolarity;
  final act = i.actualM ?? defaultMolarity;
  final ratio = (theo > 0 && act > 0) ? act / theo : 1.0;
  final sampleMl = _num(i.density) > 0 ? _num(i.sampleWt) / _num(i.density) : 0.0;
  final ready = _num(i.factor) > 0 &&
      _num(i.dilution) > 0 &&
      _num(i.mlTaken) > 0 &&
      _num(i.lc) > 0 &&
      sampleMl > 0 &&
      _num(i.sampleWt) > 0;

  final sets = i.readings.map((r) {
    if (r == null) return const TitrationSet(0, 0, 0, 0);
    final br = _num(r);
    final diff = i.method == TitrationMethod.backTitration ? blank - br : br - blank;
    if (!ready || diff <= 0) return TitrationSet(diff, 0, 0, 0);
    final mgPerMl = (diff * _num(i.factor) * ratio * (_num(i.dilution) / _num(i.mlTaken))) / sampleMl;
    final mgPerDose = mgPerMl * _num(i.claimVol);
    return TitrationSet(diff, mgPerMl, mgPerDose, (mgPerDose / _num(i.lc)) * 100);
  }).toList();

  final valid = sets.where((s) => s.pct > 0).map((s) => s.pct).toList();
  final avg = valid.isNotEmpty ? valid.fold<double>(0, (a, b) => a + b) / valid.length : 0.0;
  final sd = valid.length > 1
      ? math.sqrt(valid.fold<double>(0, (a, b) => a + (b - avg) * (b - avg)) / (valid.length - 1))
      : 0.0;
  return LiquidTitrationResult(sets, avg, sd, avg > 0 ? (sd / avg) * 100 : 0.0);
}
