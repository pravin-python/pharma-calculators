// Allowed chromatographic adjustments (USP <621> / Ph. Eur. 2.2.46): isocratic and gradient HPLC, GC and TLC.
// Dart port of the TypeScript engine `chromAdjustments.ts`, itself a port of the LabQuants `pa_batch` calculation
// functions (calcPH, calcIsoColumnDimension, calcMultiComponentRebalance, ...). Pure Dart, no Flutter imports.
//
// Source corpus: there was no corpus on disk for this engine (the TypeScript port was checked live against the
// server), so tool/capture_chrom_adjustments.py captured 2340 fresh request/response pairs from the live
// api.labquants.com `pa_batch` endpoint (90 deterministic fuzz cases for each of 26 functions)
//   -> test_fixtures/chrom_adjustments.json (~1 MB).
// Verification: test/engines/chrom_adjustments_test.dart - see the test header for the match count.
import 'js_compat_b.dart';

/// An allowed window around a monograph value (the server's range object).
class Range {
  const Range({required this.min, required this.max, required this.unit, required this.ruleText, this.isCapped = false, this.note});
  final double min, max;
  final String unit, ruleText;
  final bool isCapped;
  final String? note;

  Range copy() => Range(min: min, max: max, unit: unit, ruleText: ruleText, isCapped: isCapped, note: note);

  Map<String, dynamic> toJson() => {'min': min, 'max': max, 'unit': unit, 'ruleText': ruleText, 'isCapped': isCapped, 'note': note};

  factory Range.fromJson(Map<String, dynamic> j) => Range(
        min: (j['min'] as num).toDouble(),
        max: (j['max'] as num).toDouble(),
        unit: (j['unit'] ?? '').toString(),
        ruleText: (j['ruleText'] ?? '').toString(),
        isCapped: j['isCapped'] == true,
        note: j['note'] as String?,
      );
}

double _max(double a, double b) => (a.isNaN || b.isNaN) ? double.nan : (a > b ? a : b);
double _min(double a, double b) => (a.isNaN || b.isNaN) ? double.nan : (a < b ? a : b);

/// JS String(number): whole numbers without ".0".
String _n(double v) => v.isFinite && v == v.truncateToDouble() && v.abs() < 1e21 ? v.toInt().toString() : v.toString();

Range _rng(double min, double max, String unit, String ruleText, [bool isCapped = false, String? note]) =>
    Range(min: min, max: max, unit: unit, ruleText: ruleText, isCapped: isCapped, note: note);

/// Same tolerance as the LabQuants screens: a proposed value is within when it lies inside [min, max] to 1e-6.
bool inRange(Range r, double? v) {
  if (v == null || !v.isFinite) return false;
  return v >= r.min - 0.000001 && v <= r.max + 0.000001;
}

/// "min - max unit" with a fixed number of decimals.
String fmtRange(Range r, [int decimals = 2]) {
  if (r.min.isNaN || r.max.isNaN) return '…';
  return '${toFixedJs(r.min, decimals)} - ${toFixedJs(r.max, decimals)}${r.unit.isNotEmpty ? ' ${r.unit}' : ''}';
}

// ---------------------------------------------------------------------------------------------------------------------
// Simple +/- windows around the monograph value

Range phRange(double mono) => _rng(_max(0, mono - 0.2), _min(14, mono + 0.2), 'pH', '±0.2 pH units, unless otherwise prescribed in monograph.');

Range bufferSaltRange(double mono) => _rng(mono * 0.9, mono * 1.1, 'mM', '±10% of prescribed salt concentration.');

Range isoColumnTempRange(double mono) =>
    _rng(_max(0, mono - 10), mono + 10, '°C', '±10 °C, where operating temperature is specified.');

Range gradientColumnTempRange(double mono) =>
    _rng(_max(0, mono - 5), mono + 5, '°C', '±5 °C, where operating temperature is specified (tighter than isocratic).');

Range retentionTimeRange(double mono) =>
    _rng(mono * 0.85, mono * 1.15, 'min', '±15% of original retention time (applies when column dimensions are unchanged).');

Range isoFlowRange(double f2) => _rng(f2 * 0.5, f2 * 1.5, 'mL/min', 'Scaled F₂ ± 50% permitted additional range.');

// GC
Range gcParticleSizeRange(double m) => _rng(m * 0.5, m, 'µm', 'Maximum 50% reduction; no increase permitted.');
Range gcFilmThicknessRange(double m) => _rng(m * 0.5, m * 2, 'µm', '-50% to +100% of prescribed film thickness.');
Range gcColumnLengthRange(double m) => _rng(m * 0.3, m * 2, 'm', '-70% to +100% of prescribed column length.');
Range gcInternalDiameterRange(double m) => _rng(m * 0.5, m * 1.5, 'mm', '±50% of prescribed column internal diameter.');
Range gcOvenTempRange(double m) => _rng(m * 0.9, m * 1.1, '°C', '±10% of prescribed column / oven temperature.');
Range gcRampRateRange(double m) => _rng(m * 0.8, m * 1.2, '°C/min', '±20% of prescribed temperature ramp rate.');
Range gcHoldTimeRange(double m) => _rng(m * 0.8, m * 1.2, 'min', '±20% of prescribed temperature hold time.');
Range gcFlowRateRange(double m) => _rng(m * 0.5, m * 1.5, 'mL/min', '±50% of prescribed carrier gas flow rate.');
Range gcInjectorTempRange(double m) =>
    _rng(m - 10, m + 10, '°C', '±10 °C, provided no decomposition or condensation occurs.');

/// TLC application volume: only fine-particle (HPTLC) plates may change it, to 10 %..20 % of the prescribed volume.
Range? tlcApplicationVolumeRange(double mono, bool fineParticle) => fineParticle
    ? _rng(mono * 0.1, mono * 0.2, 'µL', '10% to 20% of the prescribed volume (for fine particle plates, 2–10 µm).')
    : null;

// ---------------------------------------------------------------------------------------------------------------------
// Mobile phase composition

/// A component is "minor" when it is at most 100/n % (plus 0.01 slack).
bool isMinorShare(double percent, int ncomp) => percent > 0 && percent <= (ncomp > 0 ? 100 / ncomp : 50) + 0.01;

/// HPLC minor component: +-30 % relative, never more than +-10 % absolute.
Range isoMinorComponentRange(double mono, num ncomp) {
  final thr = ncomp > 0 ? 100 / ncomp : 50.0;
  if (!(mono > 0 && mono <= thr + 0.01)) {
    return _rng(
      mono,
      mono,
      '%',
      'Not a minor component (> ${toFixedJs(thr, 1)} % for ${_n(ncomp.toDouble())} components): not adjusted on its own; the first component makes up the total to 100 %.',
    );
  }
  final rel = mono * 0.3;
  final capped = rel > 10;
  final d = capped ? 10.0 : rel;
  return _rng(
    mono - d,
    mono + d,
    '%',
    'Minor component (≤ ${toFixedJs(thr, 1)} % for ${_n(ncomp.toDouble())} components): ±30 % relative, no component changed by more than ±10 % absolute (USP <621> / Ph. Eur. 2.2.46).',
    capped,
    capped ? 'Limited to the ±10 % absolute maximum.' : null,
  );
}

/// TLC minor component: +-30 % relative or +-2 % absolute, whichever is larger, never more than 10 % absolute.
Range tlcMinorComponentRange(double mono, num ncomp) {
  final thr = ncomp > 0 ? 100 / ncomp : 50.0;
  if (!(mono > 0 && mono <= thr + 0.01)) {
    return _rng(
      mono,
      mono,
      '%',
      'Not a minor component (> ${toFixedJs(thr, 1)} % for ${_n(ncomp.toDouble())} components): not adjusted on its own.',
    );
  }
  var d = _max(mono * 0.3, 2);
  final capped = d > 10;
  if (capped) d = 10;
  return _rng(
    _max(0.01, mono - d),
    mono + d,
    '%',
    'TLC minor component: ±30 % relative or ±2 % absolute, whichever is larger; no other component altered by more than 10 % absolute.',
    capped,
    capped ? 'Limited to the 10 % absolute maximum.' : null,
  );
}

/// Which component absorbs a change in the minor one: the first when it is not itself minor, else the largest other.
int offsetComponent(List<double> comps, int minorIndex) {
  final p = comps.length;
  if (p < 2) return 0;
  final s = minorIndex == 0;
  if (!s && !isMinorShare(comps[0], p)) return 0;
  var r = s ? 1 : 0;
  for (var q = 0; q < p; q++) {
    if (q != minorIndex && comps[q] > comps[r]) r = q;
  }
  return r;
}

/// Which component the screen treats as the one being adjusted (the LabQuants screen's own rule, not a server
/// call): a component the user picked if it is still minor, else the smallest minor one, else the smallest
/// positive one.
int minorComponentIndex(List<double> percents, int? selected) {
  final c = percents.length;
  if (selected != null && selected >= 0 && selected < c && isMinorShare(percents[selected], c)) return selected;
  final minor = <int>[];
  for (var i = 0; i < c; i++) {
    if (isMinorShare(percents[i], c)) minor.add(i);
  }
  if (minor.isNotEmpty) {
    var l = minor[0];
    for (final j in minor) {
      if (percents[j] < percents[l]) l = j;
    }
    return l;
  }
  var best = c > 1 ? 1 : 0;
  var h = 999999.0;
  var found = false;
  for (var r = 0; r < c; r++) {
    final f = percents[r];
    if (f > 0 && f < h) {
      h = f;
      best = r;
      found = true;
    }
  }
  if (found) return best;
  return selected != null && selected >= 0 && selected < c ? selected : 0;
}

class Rebalance {
  const Rebalance({required this.proposedComps, required this.delta, required this.isValid, required this.mode, this.offsetIndex});
  final List<double> proposedComps;
  final double delta;
  final bool isValid;

  /// 'none' | 'proportional' | 'single_offset'
  final String mode;
  final int? offsetIndex;

  Map<String, dynamic> toJson() => {
        'proposedComps': proposedComps,
        'delta': delta,
        'isValid': isValid,
        'mode': mode,
        if (offsetIndex != null) 'offsetIndex': offsetIndex,
      };
}

/// The proposed composition when only the minor component changes; the offset component makes up the total to 100 %.
Rebalance rebalanceComposition(List<double> monographComps, int minorIndex, double proposedMinor) {
  final n = monographComps.length;
  if (n == 0 || minorIndex < 0 || minorIndex >= n) {
    return Rebalance(proposedComps: List<double>.of(monographComps), delta: 0, isValid: true, mode: 'none');
  }
  final delta = proposedMinor - monographComps[minorIndex];
  if (n == 1) {
    // The live server reports a single component as always valid (the TypeScript port required |delta| <= 10 and
    // proposed > 0, which the captured data contradicts; the screens never reach this branch with one component).
    return Rebalance(proposedComps: [proposedMinor], delta: delta, isValid: true, mode: 'proportional');
  }
  final off = offsetComponent(monographComps, minorIndex);
  final proposed = List<double>.of(monographComps);
  proposed[minorIndex] = proposedMinor;
  proposed[off] = monographComps[off] - delta;
  return Rebalance(
    proposedComps: proposed,
    delta: delta,
    isValid: delta.abs() <= 10 && proposed.every((v) => v > 0),
    mode: 'single_offset',
    offsetIndex: off,
  );
}

/// Allowed range of every component while the minor one moves within `minorRange`.
List<Range> allComponentRanges(List<double> monographComps, int minorIndex, Range minorRange) {
  final n = monographComps.length;
  if (n == 0) return [];
  if (minorIndex < 0 || minorIndex >= n) return monographComps.map((v) => _rng(v, v, '%', 'Monograph value')).toList();
  if (n == 1) return [minorRange.copy()];
  final off = offsetComponent(monographComps, minorIndex);
  final mono = monographComps[minorIndex];
  return [
    for (var i = 0; i < n; i++)
      if (i == minorIndex)
        minorRange.copy()
      else if (i == off)
        _rng(
          _max(0, monographComps[i] - (minorRange.max - mono)),
          _min(100, monographComps[i] + (mono - minorRange.min)),
          '%',
          'Makes up the total to 100 % (absorbs the change in Comp ${String.fromCharCode(65 + minorIndex)})',
        )
      else
        _rng(monographComps[i], monographComps[i], '%', 'Unchanged (monograph amount)'),
  ];
}

// ---------------------------------------------------------------------------------------------------------------------
// Column dimensions

class ColumnDimension {
  const ColumnDimension({
    required this.ldp1,
    required this.ldp2,
    required this.ldpDeviationPct,
    required this.ldpPass,
    this.secondaryDeviationPct,
    this.secondaryPass,
    required this.overallPass,
    required this.verdictTitle,
    required this.verdictDetails,
  });
  final double ldp1, ldp2, ldpDeviationPct;
  final bool ldpPass;
  final double? secondaryDeviationPct;
  final bool? secondaryPass;
  final bool overallPass;
  final String verdictTitle, verdictDetails;

  Map<String, dynamic> toJson() => {
        'ldp1': ldp1,
        'ldp2': ldp2,
        'ldpDeviationPct': ldpDeviationPct,
        'ldpPass': ldpPass,
        'secondaryDeviationPct': secondaryDeviationPct,
        'secondaryPass': secondaryPass,
        'overallPass': overallPass,
        'verdictTitle': verdictTitle,
        'verdictDetails': verdictDetails,
      };
}

/// L/dp must stay within -25 % to +50 % of the monograph column (and N, for a TPP to SPP change).
/// l1/l2: column lengths (only the ratio counts), dp1/dp2: particle sizes (um); n1/n2: plate count N (isocratic) or
/// (tR/wh)^2 (gradient), needed only for a totally porous -> superficially porous change.
ColumnDimension columnDimension({
  required double l1,
  required double l2,
  required double dp1,
  required double dp2,
  required bool isTppToSpp,
  double? n1,
  double? n2,
  required bool gradient,
}) {
  if (!(l1 > 0 && l2 > 0 && dp1 > 0 && dp2 > 0)) {
    return const ColumnDimension(
      ldp1: 0,
      ldp2: 0,
      ldpDeviationPct: 0,
      ldpPass: false,
      overallPass: false,
      verdictTitle: 'Incomplete Dimensions',
      verdictDetails: 'Enter valid column length and particle size values.',
    );
  }
  final ldp1 = l1 / dp1;
  final ldp2 = l2 / dp2;
  final ldpDev = ((ldp2 - ldp1) / ldp1) * 100;
  final ldpPass = ldpDev >= -25 && ldpDev <= 50;
  final nName = gradient ? '(tR/wh)²' : 'N';
  ColumnDimension base(bool overall, String title, String details, {double? secDev, bool? secPass}) => ColumnDimension(
        ldp1: ldp1,
        ldp2: ldp2,
        ldpDeviationPct: ldpDev,
        ldpPass: ldpPass,
        secondaryDeviationPct: secDev,
        secondaryPass: secPass,
        overallPass: overall,
        verdictTitle: title,
        verdictDetails: details,
      );
  if (!isTppToSpp) {
    return ldpPass
        ? base(true, 'Can be used', 'L/dp ratio is within permitted range (-25% to +50%).')
        : base(false, 'Cannot be used — Revalidation required', 'L/dp deviation (${toFixedJs(ldpDev, 2)}%) exceeds allowed -25% to +50% limit.');
  }
  if (n1 == null || n2 == null || !n1.isFinite || !n2.isFinite || !(n1 > 0)) {
    return base(
      false,
      gradient ? '(tR/wh)² values required' : 'Plate count required',
      gradient
          ? 'Enter (tR/wh)₁² and (tR/wh)₂² to complete TPP→SPP check.'
          : 'Enter N₁ and N₂ to complete the TPP→SPP equivalence check.',
    );
  }
  final secDev = ((n2 - n1) / n1) * 100;
  final secPass = secDev >= -25 && secDev <= 50;
  if (ldpPass && secPass) {
    return base(
      true,
      'Can be used (TPP→SPP pass)',
      'Both L/dp (${toFixedJs(ldpDev, 1)}%) and ${gradient ? '(tR/wh)²' : 'Plate Count N'} (${toFixedJs(secDev, 1)}%) are within -25% to +50%.',
      secDev: secDev,
      secPass: secPass,
    );
  }
  if (!ldpPass && !secPass) {
    return base(
      false,
      'Cannot be used — Both L/dp and $nName out of range',
      'L/dp dev: ${toFixedJs(ldpDev, 1)}%, $nName dev: ${toFixedJs(secDev, 1)}%. Full revalidation required.',
      secDev: secDev,
      secPass: secPass,
    );
  }
  if (!ldpPass) {
    return base(false, 'Cannot be used — L/dp out of range', 'L/dp deviation (${toFixedJs(ldpDev, 1)}%) exceeds limit.', secDev: secDev, secPass: secPass);
  }
  return base(
    false,
    'Cannot be used — $nName deviation out of range',
    gradient
        ? '(tR/wh)² deviation (${toFixedJs(secDev, 1)}%) exceeds permitted -25% to +50% window.'
        : 'Plate count N deviation (${toFixedJs(secDev, 1)}%) exceeds permitted -25% to +50% window.',
    secDev: secDev,
    secPass: secPass,
  );
}

// ---------------------------------------------------------------------------------------------------------------------
// Flow rate, injection volume and gradient time scaling

/// F2 = F1 x (dc2^2 x dp1) / (dc1^2 x dp2) - keeps the linear velocity constant. Returns F1 if dc1 or dp2 is not positive.
double scaledFlowRate(double f1, double dc1, double dc2, double dp1, double dp2) {
  if (!(dc1 > 0) || !(dp2 > 0)) return f1;
  return (f1 * (dc2 * dc2 * dp1)) / (dc1 * dc1 * dp2);
}

/// V2 = V1 x (L2 x dc2^2) / (L1 x dc1^2). Returns V1 if L1 or dc1 is not positive.
double scaledInjectionVolume(double v1, double l1, double l2, double dc1, double dc2) {
  if (!(l1 > 0) || !(dc1 > 0)) return v1;
  return (v1 * (l2 * dc2 * dc2)) / (l1 * dc1 * dc1);
}

/// tG2 = tG1 x (F1 / F2) x (L2 x dc2^2) / (L1 x dc1^2) for every gradient time point.
List<double> scaledGradientTimes(List<double> originalTimes, double f1, double f2, double l1, double l2, double dc1, double dc2) {
  if (!(f2 > 0) || !(l1 > 0) || !(dc1 > 0)) return List<double>.of(originalTimes);
  return originalTimes.map((t) => (t * (f1 / f2) * (l2 * dc2 * dc2)) / (l1 * dc1 * dc1)).toList();
}

class DwellAdjustment {
  const DwellAdjustment({required this.deltaT, required this.correctedTimes, required this.guidance});
  final double deltaT;
  final List<double> correctedTimes;
  final String guidance;
  Map<String, dynamic> toJson() => {'deltaT': deltaT, 'correctedTimes': correctedTimes, 'guidance': guidance};
}

/// Time shift caused by a dwell volume D different from the method's D0, and the corrected time points.
DwellAdjustment dwellAdjustment(List<double> scaledTimes, double d0, double d, double flowRate) {
  if (!(flowRate > 0)) {
    return DwellAdjustment(
      deltaT: 0,
      correctedTimes: List<double>.of(scaledTimes),
      guidance: 'Enter valid flow rate to evaluate dwell volume correction.',
    );
  }
  final dv = d - d0;
  final deltaT = dv / flowRate;
  final correctedTimes = scaledTimes.map((t) => t - deltaT).toList();
  final t2 = toFixedJs(deltaT.abs(), 2);
  final String guidance;
  if (dv.abs() < 0.001) {
    guidance = 'System dwell volume matches method development system (D = D₀). No time shift needed.';
  } else if (dv > 0) {
    guidance =
        'System dwell volume D is larger than development system D₀ (+${toFixedJs(dv, 2)} mL). The gradient arrives $t2 min later. Pharmacopoeial procedure: Start gradient with an isocratic hold of $t2 min at initial composition before starting gradient ramp.';
  } else {
    guidance =
        'System dwell volume D is smaller than development system D₀ (${toFixedJs(dv, 2)} mL). The gradient arrives $t2 min earlier. Pharmacopoeial procedure: Shorten an existing initial isocratic hold by $t2 min, or insert a dwell mixer / additional tubing.';
  }
  return DwellAdjustment(deltaT: deltaT, correctedTimes: correctedTimes, guidance: guidance);
}

// ---------------------------------------------------------------------------------------------------------------------
// Overall verdict (as the LabQuants "Final Compliance Verdict")

class Assessment {
  const Assessment({
    required this.key,
    required this.label,
    required this.proposed,
    required this.range,
    required this.within,
    required this.decimals,
    this.note,
  });
  final String key, label;
  final double proposed;
  final Range range;
  final bool within;
  final int decimals;

  /// Optional replacement text for the allowed range (e.g. a verdict).
  final String? note;
}

class Overall {
  const Overall({required this.tone, required this.title, required this.message, required this.entered, required this.passed, required this.failed});

  /// 'none' | 'fail' | 'single' | 'multi'
  final String tone;
  final String title, message;
  final int entered, passed, failed;
}

/// `entered` / `failed` count every assessed parameter (range checks and the column-dimension check).
Overall overallVerdict(int entered, int failed) {
  final passed = entered - failed;
  if (entered == 0) {
    return Overall(
      tone: 'none',
      title: 'Enter proposed condition(s)',
      message: 'Fill in any "Your Proposed Condition" box below to get real-time compliance evaluation against monograph limits.',
      entered: entered,
      passed: passed,
      failed: failed,
    );
  }
  if (failed > 0) {
    return Overall(
      tone: 'fail',
      title: 'Revalidation Required ($failed out of range)',
      message: '$failed of $entered proposed change(s) fall outside allowable pharmacopoeial ranges. This cannot be used as an allowable adjustment.',
      entered: entered,
      passed: passed,
      failed: failed,
    );
  }
  if (entered == 1) {
    return Overall(
      tone: 'single',
      title: 'Allowed as Monograph Adjustment',
      message: 'This single proposed change is strictly within allowable limits. Confirm all system suitability criteria are met before running QC samples.',
      entered: entered,
      passed: passed,
      failed: failed,
    );
  }
  return Overall(
    tone: 'multi',
    title: 'Individually Allowed — Cumulative Check Required',
    message:
        'All $entered proposed changes are individually compliant. However, Ph. Eur. 2.2.46 & USP <621> require risk assessment for combined adjustments. Run complete system suitability.',
    entered: entered,
    passed: passed,
    failed: failed,
  );
}
