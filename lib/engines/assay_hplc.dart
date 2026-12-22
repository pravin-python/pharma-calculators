// Assay by HPLC / UV (solid, batches of preparations: LabQuants endpoint assay_hplc) and
// liquid oral assay by HPLC (endpoint liquid_assay_hplc).
//
// Ported 1:1 from the TypeScript engine assayHplc.ts (ChemBrain repo).
// Source corpus: labquants_capture/corpus/assay_hplc.json (220 records, 1 is an HTTP-level
// error without a result and is skipped) and liquid_assay_hplc.json (151 records).
// Verification: test/engines/assay_hplc_test.dart - every case matches the live responses.
//
// Both functions take the request map as the screen holds it and return the result map
// LabQuants answered with.
import 'assay_std.dart';
import 'assay_validation.dart';

const String liquidStdError = 'Standard potency and molecular weights must be greater than zero.';

Map<String, dynamic> liquidAssayHplc(Map<String, dynamic> r) {
  final std = standardPrep(r, liquid: true);
  final potency = numOf(r['potency']);
  if (!pos(potency) || std.mwFactor == null) return {'ok': false, 'error': liquidStdError};
  final lo = numOf(r['limitNlt']);
  final hi = numOf(r['limitNmt']);
  final samples = listOf(r['samples']).map((ss) {
    final s = mapOf(ss);
    final label = numOf(s['labelClaim']);
    final per = numOf(s['perVolume']);
    final dens = numOf(s['wtPerMl']);
    final wt = numOf(s['sampleWt']);
    final double? vol = pos(wt) && pos(dens) ? wt! / dens! : null;
    final factor = sampleFactor(s['sampleDil1'], [[s['sampleMl2'], s['sampleDil2']]]);
    final double? nominal = pos(label) && pos(per) && vol != null && factor != null && std.stdConc != null ? (label! * (vol / per!)) / factor : null;
    double? one(dynamic a) {
      final area = numOf(a);
      if (!pos(area) || !pos(label) || std.stdConc == null || std.stdMean == null || factor == null || vol == null || !pos(per)) return null;
      return (((area! / std.stdMean!) * std.stdConc! * factor) / vol) * per!;
    }

    final mg1 = one(s['area1']);
    final mg2 = one(s['area2']);
    double? pct(double? mg) => mg != null && pos(label) ? (mg / label!) * 100 : null;
    final a1 = pct(mg1);
    final a2 = pct(mg2);
    final have = <double>[if (a1 != null) a1, if (a2 != null) a2];
    final double? avg = have.isNotEmpty ? mean(have) : null;
    final dpNum = numOf(s['dpReported']);
    final double dp = dpNum == null ? 0 : dpNum.floorToDouble();
    return <String, dynamic>{
      'label': s['label'] ?? '',
      'labelClaim': label,
      'perVolume': per,
      'volTakenMl': vol,
      'nominalConc': nominal,
      'mg1': mg1,
      'mg2': mg2,
      'assay1': a1,
      'assay2': a2,
      'avgAssay': avg,
      'dpReported': dp,
      'reportedAssay': fixed(avg, dp),
      'status': windowStatus(avg, lo, hi),
    };
  }).toList();
  return {
    'ok': true,
    ...std.toJson(),
    'limitNlt': lo,
    'limitNmt': hi,
    'samples': samples,
    'overallStatus': overall(samples.map((x) => x['status'] as String?).toList()),
  };
}

// -- assay by HPLC / UV (solid, batches of preparations) -----------------------

/// A batch passes when its average assay is within 95.0 - 105.0 % (as LabQuants judges it).
const double hplcPassLow = 95;
const double hplcPassHigh = 105;

/// Sample dilution steps: a step with a made-up volume needs a volume taken (else 0);
/// one without a volume made up to is skipped.
double _stepFactor(List<List<dynamic>> steps) {
  double f = 1;
  for (final s in steps) {
    final vol = numOf(s[0]) ?? 0;
    final dil = numOf(s[1]) ?? 0;
    if (dil > 0) {
      if (vol > 0) {
        f *= dil / vol;
      } else {
        return 0;
      }
    }
  }
  return f;
}

List<double> _numbers(dynamic list) => [
      for (final x in listOf(list))
        if (numOf(x) != null) numOf(x)!,
    ];

Map<String, dynamic> assayHplc(Map<String, dynamic> r) {
  final s = mapOf(r['std']);
  final wt = numOf(s['stdWt1']);
  final d1 = numOf(s['stdDil1']);
  final potency = numOf(s['potency']);
  final m1 = numOf(s['molWt1']);
  final m2 = numOf(s['molWt2']);
  final double salt = pos(m1) && pos(m2) ? m1! / m2! : 1;
  double conc = 0;
  if (pos(wt) && pos(d1)) {
    conc = (((wt! * (pos(potency) ? potency! : 100)) / 100) * salt) / d1!;
    for (final p in [
      [s['stdVol2'], s['stdDil2']],
      [s['stdVol3'], s['stdDil3']],
      [s['stdVol4'], s['stdDil4']],
    ]) {
      final x = numOf(p[0]);
      final y = numOf(p[1]);
      if (pos(x) && pos(y)) conc *= x! / y!;
    }
  }
  final readings = _numbers(r['stdReadings']);
  final avg = readings.isNotEmpty ? mean(readings) : 0.0;
  final stdDev = readings.isNotEmpty ? sd(readings) : 0.0;
  final rsd = avg > 0 ? (stdDev / avg) * 100 : 0.0;
  final rfReadings = _numbers(r['rfReadings']);
  final rfAvg = rfReadings.isNotEmpty ? mean(rfReadings) : 0.0;
  final rfWt = numOf(s['rfStandardWt']);
  final double rfCorrelation = pos(rfWt) && pos(wt) && avg > 0 && rfAvg > 0 ? (avg / wt! / (rfAvg / rfWt!)) * 100 : 0;
  final bracketing = _numbers(r['bracketing']);
  final bracketingRsds = bracketing.map((b) => rsdOf([...readings, b]) ?? 0).toList();

  final d = numOf(r['sampleDil1']);
  final factor = (pos(d) ? d! : 0) *
      _stepFactor([
        [r['sampleVol2'], r['sampleDil2']],
        [r['sampleVol3'], r['sampleDil3']],
        [r['sampleVol4'], r['sampleDil4']],
      ]);
  final batches = listOf(r['batches']).map((bb) {
    final b = mapOf(bb);
    final avgWt = numOf(b['avgWt']);
    final label = numOf(b['labelClaim']);
    final preps = listOf(b['preps']).map((pp) {
      final p = mapOf(pp);
      final vals = _numbers(p['readings']);
      final pavg = vals.isNotEmpty ? mean(vals) : 0.0;
      final w = numOf(p['weight']);
      final double assay = conc > 0 && avg > 0 && factor > 0 && pos(w) && pos(avgWt) && pos(label)
          ? ((((pavg / avg) * conc * factor) / w!) * avgWt! * 100) / label!
          : 0;
      return <String, dynamic>{'avg': pavg, 'assay': assay};
    }).toList();
    final real = [
      for (final p in preps)
        if ((p['assay'] as double) > 0) p['assay'] as double,
    ];
    final average = real.isNotEmpty ? mean(real) : 0.0;
    return <String, dynamic>{
      'preps': preps,
      'average': average,
      'pass': real.isNotEmpty && average >= hplcPassLow && average <= hplcPassHigh,
    };
  }).toList();

  return {
    'concentration': conc,
    'readings': readings,
    'avgReading': avg,
    'stdDev': stdDev,
    'rsd': rsd,
    'rfReadings': rfReadings,
    'rfAvg': rfAvg,
    'rfCorrelation': rfCorrelation,
    'bracketingReadings': bracketing,
    'bracketingRsds': bracketingRsds,
    'batches': batches,
  };
}
