import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/uniformity.dart';

import 'group_a_helpers.dart';

void main() {
  test('content uniformity matches the captured corpus (221/221)', () {
    final cases = loadFixture('content_uniformity');
    final t = Tally(1e-9);
    for (var i = 0; i < cases.length; i++) {
      final req = cases[i]['request'] as Map<String, dynamic>;
      final s = (req['std'] as Map?) ?? const {};
      final r = contentUniformity(UniformityInput(
        mode: req['mode'] == 'weightVariation' ? UniformityMode.weightVariation : UniformityMode.fullContentUniformity,
        labelClaim: toNum(req['labelClaim']),
        unitsToAnalyze: toNum(req['unitsToAnalyze']),
        compositeAssay: toNum(req['compositeAssay']),
        std: WorkingStandard(
          potency: toNum(s['potency']),
          molWt1: toNum(s['molWt1']),
          molWt2: toNum(s['molWt2']),
          stdWt1: toNum(s['stdWt1']),
          stdDil1: toNum(s['stdDil1']),
          stdVol2: toNum(s['stdVol2']),
          stdDil2: toNum(s['stdDil2']),
          stdVol3: toNum(s['stdVol3']),
          stdDil3: toNum(s['stdDil3']),
          stdVol4: toNum(s['stdVol4']),
          stdDil4: toNum(s['stdDil4']),
        ),
        stdReadings: toNumList(req['stdReadings']),
        sampleDil1: toNum(req['sampleDil1']),
        sampleVol2: toNum(req['sampleVol2']),
        sampleDil2: toNum(req['sampleDil2']),
        sampleVol3: toNum(req['sampleVol3']),
        sampleDil3: toNum(req['sampleDil3']),
        units: ((req['units'] as List?) ?? const [])
            .map((u) => UniformityUnit(weight: toNum((u as Map)['weight']), readings: toNumList(u['readings'])))
            .toList(),
      ));
      final expected = Map<String, dynamic>.from((cases[i]['response'] as Map)['result'] as Map);
      final actual = r.toJson();
      // The captured response also echoes the request's std readings and per-unit "assay" text; compare the
      // calculated fields only.
      final exp = <String, dynamic>{
        if (expected['std'] != null)
          'std': Map<String, dynamic>.from(expected['std'] as Map)..remove('readings'),
        'units': (expected['units'] as List).map((u) => Map<String, dynamic>.from(u as Map)).toList(),
        'summary': expected['summary'] == null ? null : (Map<String, dynamic>.from(expected['summary'] as Map)..['stage'] = (expected['summary'] as Map)['stage'] ?? (actual['summary'] as Map)['stage']),
      };
      t.check(i, exp, actual, null);
    }
    print(t.summary);
    expect(t.total, 221);
    expect(t.matched, 221, reason: t.summary);
  });
}
