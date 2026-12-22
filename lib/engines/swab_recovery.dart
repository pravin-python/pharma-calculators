// Swab recovery for cleaning validation (LabQuants endpoint swab_recovery): a working standard
// (weighed, then up to three dilutions) and up to three spiking stocks give the amount added to
// each swabbed plate; the plate extract is read against the standard to give the amount
// recovered and the recovery %.
//
// Ported 1:1 from the TypeScript engine swabRecovery.ts (ChemBrain repo).
// Source corpus: labquants_capture/corpus/swab_recovery.json (151 live records, 31 ok + 120 errors).
// Verification: test/engines/swab_recovery_test.dart - 151/151, same as the TS port.
import 'rs_shared.dart';

/// Default screen values (as in the original UI).
Map<String, dynamic> swabDefaults() => {
      'potency': '',
      'mwBase': '1',
      'mwSalt': '1',
      'stdWt': '',
      'stdDil1': '',
      'stdMl2': '',
      'stdDil2': '',
      'stdMl3': '',
      'stdDil3': '',
      'stdMl4': '',
      'stdDil4': '',
      'stdAreas': ['', '', '', '', '', ''],
      'bktAreas': ['', ''],
      'spikePotency': '',
      'spikeMwBase': '1',
      'spikeMwSalt': '1',
      'stocks': List.generate(3, (_) => {'wt': '', 'dil1': '', 'ml2': '', 'dil2': '', 'ml3': '', 'dil3': ''}),
      'samples': List.generate(
        6,
        (i) => {'label': 'Plate ${i + 1}', 'stockNo': '1', 'mlSpiked': '', 'extractionVolMl': '', 'areas': ['', '']},
      ),
      'recNlt': '80',
      'recNmt': '120',
      'rsdNmt': '10',
      'dpMean': '1',
      'dpRsd': '2',
    };

const String _swabStockError = 'Enter valid spiking stock preparation and at least one swab recovery plate.';

Map<String, dynamic> computeSwabRecovery(Map<String, dynamic> inp) {
  final potency = numOf(inp['potency']);
  final sp = stdPrep(inp, 1000);
  if (!sp.potencyOk) return {'ok': false, 'error': 'Enter a positive Standard Potency (%).'};
  if (sp.mwFactor == null) return {'ok': false, 'error': 'Enter positive Standard MW-I and MW-II values.'};
  if (sp.stdConc == null) {
    return {'ok': false, 'error': 'Check standard weight and dilution steps (complete or clear pairs).', 'stdStageConcs': sp.stdStageConcs};
  }
  final stdConc = sp.stdConc!;
  final stdMean = sp.stdMean;

  final typedSpike = numOf(inp['spikePotency']);
  // A blank or non-numeric spiking potency falls back to the standard's; a typed value must be positive.
  final spikePotency = typedSpike ?? potency!;
  if (!pos(spikePotency)) return {'ok': false, 'error': 'Enter a positive Spiking Standard Potency (%).'};
  final smw = mwFactor(inp['spikeMwBase'], inp['spikeMwSalt']);
  if (!smw.ok) return {'ok': false, 'error': 'Enter positive Spiking Standard MW-I and MW-II values.'};

  final stockList = listOf(inp['stocks']);
  final stocks = <Map<String, dynamic>>[];
  for (var i = 0; i < stockList.length; i++) {
    final s = mapOf(stockList[i]);
    final empty = {'stockNo': i + 1, 'conc1': null, 'conc2': null, 'finalConc': null};
    final w = numOf(s['wt']);
    final d1 = numOf(s['dil1']);
    if (!pos(w) || !pos(d1)) {
      stocks.add(empty);
      continue;
    }
    final c1 = ((((w! * spikePotency) / 100) * smw.factor) / d1!) * 1000;
    final ch = chainConcs(c1, [
      [s['ml2'], s['dil2']],
      [s['ml3'], s['dil3']],
    ]);
    if (!ch.ok) {
      stocks.add(empty);
      continue;
    }
    final c2 = ch.concs[0];
    final c3 = ch.concs[1];
    stocks.add({'stockNo': i + 1, 'conc1': c1, 'conc2': c2, 'finalConc': c3 ?? c2 ?? c1});
  }
  if (!stocks.any((s) => s['finalConc'] != null)) return {'ok': false, 'error': _swabStockError};

  final nlt = numOf(inp['recNlt']);
  final nmt = numOf(inp['recNmt']);
  final rsdNmt = numOf(inp['rsdNmt']);
  final sampleList = listOf(inp['samples']);
  final samples = <Map<String, dynamic>>[];
  for (var i = 0; i < sampleList.length; i++) {
    final s = mapOf(sampleList[i]);
    final a = readings(s['areas']);
    final sn = numOf(s['stockNo']);
    final idx = jsTrunc(sn ?? 0);
    final si = idx - 1;
    final stock = si >= 0 && si < stocks.length ? stocks[si.toInt()] : null;
    final ml = numOf(s['mlSpiked']);
    final ext = numOf(s['extractionVolMl']);
    final double? added = stock != null && stock['finalConc'] != null && pos(ml) ? (stock['finalConc'] as double) * ml! : null;
    final double? meanArea = a.isNotEmpty ? mean(a) : null;
    final double? rec = meanArea != null && stdMean != null && stdMean != 0 && pos(ext) ? (meanArea / stdMean) * stdConc * ext! : null;
    final double? pct = added != null && rec != null ? (rec / added) * 100 : null;
    final String? status = pct == null || (!pos(nlt) && !pos(nmt)) ? null : (within(pct, nlt, nmt) ? complies : doesNotComply);
    samples.add({
      'srNo': i + 1,
      'label': s['label'],
      'stockNo': idx,
      'mlSpiked': ml,
      'extractionVolMl': ext,
      'amountAdded': added,
      'meanArea': meanArea,
      'amountRecovered': rec,
      'recoveryPct': pct,
      'status': status,
    });
  }
  final pcts = <double>[for (final s in samples) if (s['recoveryPct'] != null) s['recoveryPct'] as double];
  if (pcts.isEmpty) return {'ok': false, 'error': _swabStockError};
  final meanRecovery = mean(pcts);
  final double? sdRecovery = pcts.length < 2 ? null : sd(pcts);
  final rsdRecovery = rsdPct(pcts);
  final String? rsdStatus = rsdRecovery == null || !pos(rsdNmt) ? null : (rsdRecovery <= rsdNmt! ? complies : doesNotComply);
  final overallStatus = samples.every((s) => s['status'] != doesNotComply) && rsdStatus != doesNotComply ? complies : doesNotComply;
  return {
    'ok': true,
    'mwFactor': sp.mwFactor,
    'spikeMwFactor': smw.factor,
    'stdConc': stdConc,
    'stdStageConcs': sp.stdStageConcs,
    'stdMean': stdMean,
    'stdSd': sp.stdSd,
    'stdRsd': sp.stdRsd,
    'bktRsds': sp.bktRsds,
    'stocks': stocks,
    'samples': samples,
    'meanRecovery': meanRecovery,
    'sdRecovery': sdRecovery,
    'rsdRecovery': rsdRecovery,
    'rsdStatus': rsdStatus,
    'reportedMean': jsToFixed(meanRecovery, decimals(inp['dpMean'], 1)),
    'reportedRsd': rsdRecovery == null ? null : jsToFixed(rsdRecovery, decimals(inp['dpRsd'], 2)),
    'overallStatus': overallStatus,
  };
}
