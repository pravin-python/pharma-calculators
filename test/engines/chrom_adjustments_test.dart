// Parity test for lib/engines/chrom_adjustments.dart against test_fixtures/chrom_adjustments.json: 2340 request /
// response pairs captured live from the LabQuants `pa_batch` endpoint (see tool/capture_chrom_adjustments.py),
// 90 cases for each of the 26 server functions. Expected: every case matches.
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/chrom_adjustments.dart';

import 'group_b_support.dart';

double d(Object? v) => (v as num).toDouble();
double? dn(Object? v) => v == null ? null : (v as num).toDouble();
List<double> dl(Object? v) => (v as List).map(d).toList();

/// Runs one server function with the engine and returns its result in the server's JSON shape.
Object? run(String f, Map<String, dynamic> a) {
  switch (f) {
    case 'calcPH':
      return phRange(d(a['mono'])).toJson();
    case 'calcBufferSalt':
      return bufferSaltRange(d(a['mono'])).toJson();
    case 'calcIsoColumnTemp':
      return isoColumnTempRange(d(a['mono'])).toJson();
    case 'calcGrdColumnTemp':
      return gradientColumnTempRange(d(a['mono'])).toJson();
    case 'calcRetentionTime':
      return retentionTimeRange(d(a['mono'])).toJson();
    case 'calcGCColumnLength':
      return gcColumnLengthRange(d(a['mono'])).toJson();
    case 'calcGCFilmThickness':
      return gcFilmThicknessRange(d(a['mono'])).toJson();
    case 'calcGCFlowRate':
      return gcFlowRateRange(d(a['mono'])).toJson();
    case 'calcGCHoldTime':
      return gcHoldTimeRange(d(a['mono'])).toJson();
    case 'calcGCInjectorTemp':
      return gcInjectorTempRange(d(a['mono'])).toJson();
    case 'calcGCInternalDiameter':
      return gcInternalDiameterRange(d(a['mono'])).toJson();
    case 'calcGCOvenTemp':
      return gcOvenTempRange(d(a['mono'])).toJson();
    case 'calcGCParticleSize':
      return gcParticleSizeRange(d(a['mono'])).toJson();
    case 'calcGCRampRate':
      return gcRampRateRange(d(a['mono'])).toJson();
    case 'calcIsoFlowRateRange':
      return isoFlowRange(d(a['f2'])).toJson();
    case 'calcIsoMobilePhaseComponent':
      return isoMinorComponentRange(d(a['mono']), d(a['ncomp'])).toJson();
    case 'calcTLCMinorComponent':
      return tlcMinorComponentRange(d(a['mono']), d(a['ncomp'])).toJson();
    case 'calcTLCApplicationVolume':
      return tlcApplicationVolumeRange(d(a['mono']), a['isFineParticle'] == true)?.toJson();
    case 'calcIsoColumnDimension':
      return columnDimension(
        l1: d(a['l1']), l2: d(a['l2']), dp1: d(a['dp1']), dp2: d(a['dp2']),
        isTppToSpp: a['isTppToSpp'] == true, n1: dn(a['n1']), n2: dn(a['n2']), gradient: false,
      ).toJson();
    case 'calcGrdColumnDimension':
      return columnDimension(
        l1: d(a['l1']), l2: d(a['l2']), dp1: d(a['dp1']), dp2: d(a['dp2']),
        isTppToSpp: a['isTppToSpp'] == true, n1: dn(a['ratio1']), n2: dn(a['ratio2']), gradient: true,
      ).toJson();
    case 'calcIsoScaledFlowRate':
      return scaledFlowRate(d(a['f1']), d(a['dc1']), d(a['dc2']), d(a['dp1']), d(a['dp2']));
    case 'calcScaledInjectionVolume':
      return scaledInjectionVolume(d(a['vinj1']), d(a['l1']), d(a['l2']), d(a['dc1']), d(a['dc2']));
    case 'calcScaledGradientTimes':
      return scaledGradientTimes(dl(a['originalTimes']), d(a['f1']), d(a['f2']), d(a['l1']), d(a['l2']), d(a['dc1']), d(a['dc2']));
    case 'calcDwellAdjustment':
      return dwellAdjustment(dl(a['scaledTimes']), d(a['d0']), d(a['d']), d(a['flowRate'])).toJson();
    case 'calcMultiComponentRebalance':
      return rebalanceComposition(dl(a['monographComps']), (a['minorIndex'] as num).toInt(), d(a['proposedMinorVal'])).toJson();
    case 'calcAllComponentsAllowableRanges':
      return allComponentRanges(
        dl(a['monographComps']),
        (a['minorIndex'] as num).toInt(),
        Range.fromJson((a['minorRange'] as Map).cast<String, dynamic>()),
      ).map((r) => r.toJson()).toList();
  }
  throw StateError('unhandled function $f');
}

void main() {
  test('chromatographic adjustments match the live-captured corpus', () {
    final rows = loadFixture('chrom_adjustments');
    var match = 0;
    final bad = <String>[];
    final perFn = <String, List<int>>{};
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i] as Map<String, dynamic>;
      final f = r['f'] as String;
      final got = run(f, (r['a'] as Map).cast<String, dynamic>());
      final e = diff(fixAll(r['r']), got);
      final c = perFn.putIfAbsent(f, () => [0, 0]);
      c[1]++;
      if (e == null) {
        match++;
        c[0]++;
      } else {
        bad.add('#$i $f ${r['a']}: $e');
      }
    }
    // ignore: avoid_print
    print('chrom_adjustments: $match/${rows.length} match');
    if (bad.isNotEmpty) {
      // ignore: avoid_print
      print(bad.take(12).join('\n'));
      // ignore: avoid_print
      print(perFn.entries.where((e) => e.value[0] != e.value[1]).map((e) => '${e.key}: ${e.value[0]}/${e.value[1]}').join('\n'));
    }
    expect(rows.length, 2340);
    expect(match, rows.length);
  });
}
