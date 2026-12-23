/// Residual solvents (GC-HS / OVI) by external standard: the server's `residual_solvents` calculation.
///
/// Pure Dart, no Flutter. Takes and returns the wire format of the original service so it can be checked
/// against captured responses (test_fixtures/residual_solvents.json):
///
/// request  `{theoWt, theoDil, nSolvents, nPreps, solvents, stdAreas, batches}`
///  - `solvents[i]`: `{weight, purity, dil1, ml1, dil2, ml2, dil3, ml3, dil4, spec, lod, loq}`
///    (standard weighed into flask `dil1`; stage k+1 takes `ml{k}` into a flask of `dil{k+1}`)
///  - `stdAreas[i]`: `{inj: [areas], bkt: [areas]}` (replicate and bracketing standard injections)
///  - `batches[b]`: `{weights: [mg per prep], areas: [per solvent: [per prep: [areas of the sets]]]}`
///
/// result   `{theoretical, solvents: [{stdConc, atSpec, percent, mean, sd, rsd, bktRsd}],
///           batches: [{solvents: [{sets, prepAvg, avg, shown, oos, avgPrep, oosPrep}]}]}`
///
/// Rules found by probing the service: only values above zero count (zero, negative, blank and
/// non-numeric entries are ignored); a dilution stage applies only when both its aliquot and its flask are
/// positive and the chain stops at the first stage that does not; `avg` is the mean of the first set of each
/// preparation, `prepAvg` the mean of the first two sets of a preparation.
library;

import 'dart:math' as math;

import 'js_compat_b.dart' show toFixedJs;

double _n(dynamic v) {
  if (v is num) return v.isFinite ? v.toDouble() : 0;
  if (v is String) {
    final d = double.tryParse(v.trim());
    return d != null && d.isFinite ? d : 0;
  }
  return 0;
}

bool _pos(double v) => v > 0;

List<double> _numbers(dynamic v) => v is List ? [for (final e in v) _n(e)] : <double>[];

double _mean(List<double> v) => v.isEmpty ? 0 : v.fold<double>(0, (a, b) => a + b) / v.length;

/// Sample standard deviation (n - 1); 0 below two values.
double _sd(List<double> v) {
  if (v.length < 2) return 0;
  final m = _mean(v);
  return math.sqrt(v.fold<double>(0, (a, b) => a + (b - m) * (b - m)) / (v.length - 1));
}

double _rsd(List<double> v) {
  final m = _mean(v);
  return v.length < 2 || m == 0 ? 0 : _sd(v) / m * 100;
}

Map<String, dynamic> _asMap(dynamic v) => v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};

/// Runs the calculation on a wire-format [req] and returns the wire-format result.
Map<String, dynamic> computeResidualSolvents(Map<String, dynamic> req) {
  final tw = _n(req['theoWt']);
  final td = _n(req['theoDil']);
  final theoretical = _pos(tw) && _pos(td) ? tw / td * 1000 : 0.0;
  final nPreps = _n(req['nPreps']).floor().clamp(0, 1000);
  final solvents = req['solvents'] is List ? (req['solvents'] as List).map(_asMap).toList() : <Map<String, dynamic>>[];
  final stdAreas = req['stdAreas'] is List ? req['stdAreas'] as List : const [];

  final stdOut = <Map<String, dynamic>>[];
  final stdConc = <double>[];
  final stdMean = <double>[];
  for (var i = 0; i < solvents.length; i++) {
    final s = solvents[i];
    final w = _n(s['weight']);
    final p = _n(s['purity']);
    final d1 = _n(s['dil1']);
    var conc = _pos(w) && _pos(p) && _pos(d1) ? w * p / 100 / d1 * 1000 : 0.0;
    const stages = [('ml1', 'dil2'), ('ml2', 'dil3'), ('ml3', 'dil4')];
    for (final (m, d) in stages) {
      final ml = _n(s[m]);
      final dil = _n(s[d]);
      if (!(_pos(ml) && _pos(dil))) break;
      conc = conc * ml / dil;
    }
    final spec = _n(s['spec']);
    final atSpec = _pos(spec) ? spec * theoretical / 1e6 : 0.0;
    final sa = _asMap(i < stdAreas.length ? stdAreas[i] : null);
    final inj = _numbers(sa['inj']).where(_pos).toList();
    final bkt = _numbers(sa['bkt']);
    stdOut.add({
      'stdConc': conc,
      'atSpec': atSpec,
      'percent': atSpec > 0 ? conc / atSpec * 100 : 0.0,
      'mean': _mean(inj),
      'sd': _sd(inj),
      'rsd': _rsd(inj),
      'bktRsd': [for (final b in bkt) _pos(b) ? _rsd([...inj, b]) : 0.0],
    });
    stdConc.add(conc);
    stdMean.add(_mean(inj));
  }

  final batchesOut = <Map<String, dynamic>>[];
  for (final bRaw in (req['batches'] is List ? req['batches'] as List : const [])) {
    final b = _asMap(bRaw);
    final weights = _numbers(b['weights']);
    final areas = b['areas'] is List ? b['areas'] as List : const [];
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < solvents.length; i++) {
      final spec = _n(solvents[i]['spec']);
      final lod = _n(solvents[i]['lod']);
      final loq = _n(solvents[i]['loq']);
      final preps = i < areas.length && areas[i] is List ? areas[i] as List : const [];
      final sets = <List<double>>[];
      for (var p = 0; p < nPreps; p++) {
        final w = p < weights.length ? weights[p] : 0.0;
        final row = p < preps.length ? _numbers(preps[p]) : <double>[];
        sets.add([
          for (final a in row)
            _pos(a) && _pos(stdMean[i]) && _pos(stdConc[i]) && _pos(td) && _pos(w) ? a / stdMean[i] * stdConc[i] * td / w * 1000 : 0.0,
        ]);
      }
      final prepAvg = [
        for (final r in sets) _mean(r.take(2).where(_pos).toList()),
      ];
      final avg = _mean([for (final r in sets) if (r.isNotEmpty && r.first > 0) r.first]);
      final avgPrep = _mean(prepAvg.where(_pos).toList());
      String shown;
      if (avg <= 0) {
        shown = '';
      } else if (_pos(lod) && avg < lod) {
        shown = 'BDL (${toFixedJs(avg, 2)})';
      } else if (_pos(loq) && avg < loq) {
        shown = 'BQL (${toFixedJs(avg, 2)})';
      } else {
        shown = toFixedJs(avg, 2);
      }
      out.add({
        'sets': sets,
        'prepAvg': prepAvg,
        'avg': avg,
        'shown': shown,
        'oos': _pos(spec) && avg > spec,
        'avgPrep': avgPrep,
        'oosPrep': _pos(spec) && avgPrep > spec,
      });
    }
    batchesOut.add({'solvents': out});
  }
  return {'theoretical': theoretical, 'solvents': stdOut, 'batches': batchesOut};
}
