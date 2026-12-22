// Crucible-weighing calculators: Loss on Drying (LOD), Residue on Ignition (ROI), tablet friability and
// hardness statistics - pure Dart engine (no Flutter imports).
//
// Purpose: port of the LabQuants `lod`, `roi`, `friability` and `hardness` calculators.
// Source corpus: test_fixtures/{lod,roi,friability,hardness}.json (captured LabQuants API request/response pairs).
// Verification: test/engines/weighing_test.dart - all cases match (same as the TypeScript port: 0 mismatches).

import 'dart:math' as math;

const String msgMissing = 'Please enter all values';
const String msgInvalid = 'Invalid weights entered';

bool _isNum(num? x) => x != null && x.isFinite;

/// Result of LOD / ROI: either a calculation or an error message.
class WeighingResult {
  final bool ok;
  final String? message;

  /// Sample weight, W2 - W1 (g).
  final double? initial;

  /// LOD only: dried sample weight, W3 - W1 (g).
  final double? finalWeight;

  /// LOD only: weight lost, initial - final (g).
  final double? loss;

  /// ROI only: residue weight, W3 - W1 (g).
  final double? residue;

  /// Result, % w/w.
  final double? result;

  const WeighingResult.error(this.message)
      : ok = false,
        initial = null,
        finalWeight = null,
        loss = null,
        residue = null,
        result = null;

  const WeighingResult._ok({this.initial, this.finalWeight, this.loss, this.residue, this.result})
      : ok = true,
        message = null;

  Map<String, dynamic> toJson() => ok
      ? {
          'initial': initial,
          if (finalWeight != null) 'final': finalWeight,
          if (loss != null) 'loss': loss,
          if (residue != null) 'residue': residue,
          'result': result,
        }
      : {'message': message};
}

/// LOD (%) = [(W2 - W3) / (W2 - W1)] x 100. W1 empty crucible, W2 crucible + sample, W3 crucible + dried sample.
WeighingResult lossOnDrying(double? w1, double? w2, double? w3) {
  if (!_isNum(w1) || !_isNum(w2) || !_isNum(w3)) return const WeighingResult.error(msgMissing);
  final initial = w2! - w1!;
  final fin = w3! - w1;
  if (initial <= 0 || fin <= 0) return const WeighingResult.error(msgInvalid);
  final loss = initial - fin;
  return WeighingResult._ok(initial: initial, finalWeight: fin, loss: loss, result: (loss / initial) * 100);
}

/// ROI (%) = [(W3 - W1) / (W2 - W1)] x 100. W3 is the crucible + ignited residue.
WeighingResult residueOnIgnition(double? w1, double? w2, double? w3) {
  if (!_isNum(w1) || !_isNum(w2) || !_isNum(w3)) return const WeighingResult.error(msgMissing);
  final initial = w2! - w1!;
  final residue = w3! - w1;
  if (initial <= 0 || residue < 0) return const WeighingResult.error(msgInvalid);
  return WeighingResult._ok(initial: initial, residue: residue, result: (residue / initial) * 100);
}

class FriabilityResult {
  final bool ok;

  /// Weight loss, W1 - W2 (g).
  final double? loss;

  /// Friability, %. Negative when the tablets gained weight.
  final double? result;
  final bool? pass;

  const FriabilityResult({required this.ok, this.loss, this.result, this.pass});

  Map<String, dynamic> toJson() => {
        'ok': ok,
        if (ok) ...{'loss': loss, 'result': result, 'pass': pass},
      };
}

/// Friability (%) = (W1 - W2) / W1 x 100 (USP <1216>). Passes between 0 and the NMT limit.
FriabilityResult friability(double? w1, double? w2, double? limit) {
  if (!_isNum(w1) || w1! <= 0 || !_isNum(w2) || w2! < 0 || !_isNum(limit)) {
    return const FriabilityResult(ok: false);
  }
  final loss = w1 - w2;
  final result = (loss / w1) * 100;
  return FriabilityResult(ok: true, loss: loss, result: result, pass: result >= 0 && result <= limit!);
}

class HardnessResult {
  final bool ok;
  final int? n;
  final double? mean;
  final double? sd;
  final double? rsd;
  final double? min;
  final double? max;

  const HardnessResult({required this.ok, this.n, this.mean, this.sd, this.rsd, this.min, this.max});

  Map<String, dynamic> toJson() => {
        'ok': ok,
        if (ok) ...{'mean': mean, 'sd': sd, 'rsd': rsd, 'min': min, 'max': max},
      };
}

/// Mean, sample SD, %RSD, min and max of the readings that are numbers; blank ones are ignored.
HardnessResult hardness(List<double?> values) {
  final v = values.whereType<double>().where((x) => x.isFinite).toList();
  if (v.isEmpty) return const HardnessResult(ok: false);
  final mean = v.fold<double>(0, (a, b) => a + b) / v.length;
  final sd = v.length > 1
      ? math.sqrt(v.fold<double>(0, (a, b) => a + (b - mean) * (b - mean)) / (v.length - 1))
      : 0.0;
  return HardnessResult(
    ok: true,
    n: v.length,
    mean: mean,
    sd: sd,
    // No meaningful RSD on a zero or negative mean; the original reports 0.
    rsd: mean > 0 ? (sd / mean) * 100 : 0.0,
    min: v.reduce(math.min),
    max: v.reduce(math.max),
  );
}
