/// Residual solvents (OVI) by GC, external standard: ppm (ug of solvent per g of sample) from the mean standard
/// area, the standard concentration and the sample area, judged against the typed limit or the ICH Q3C(R8) limit
/// of the solvent. Pure Dart, takes the typed text.
library;

import '../../engines/assay_std.dart' show mean, numOf, pos, rsdOf, sd;
import '../../engines/ich_q3c.dart' show q3cSolvents;
import '../../engines/rs_shared.dart' show complies, doesNotComply;
import '../../engines/rs_validation.dart' show overall;

class OviRow {
  const OviRow({required this.name, this.stdMean, this.stdSd, this.stdRsd, this.ppm, this.limit, this.limitFromQ3c = false, this.rsdOk, this.status});
  final String name;
  final double? stdMean;
  final double? stdSd;
  final double? stdRsd;

  /// Solvent in the sample, ug/g.
  final double? ppm;
  final double? limit;
  final bool limitFromQ3c;

  /// Standard %RSD within the limit; null when it cannot be judged.
  final bool? rsdOk;
  final String? status;
}

class OviResult {
  const OviResult(this.rows, this.overallStatus);
  final List<OviRow> rows;
  final String? overallStatus;
}

final _limitByName = {for (final s in q3cSolvents) s.name.toLowerCase(): s.limit};

/// The ICH Q3C limit (ppm) of a solvent typed in any case, or null when it is not in the table.
double? q3cLimit(String name) => _limitByName[name.trim().toLowerCase()];

/// [rows] are maps with solvent, stdConc (ug/mL), a1..a3 (standard areas), sampleArea, limit.
OviResult computeOvi({required String sampleWt, required String dilution, required String rsdLimit, required List<Map<String, String>> rows}) {
  final w = numOf(sampleWt);
  final v = numOf(dilution);
  final lim = numOf(rsdLimit);
  final out = <OviRow>[];
  for (final r in rows) {
    final name = (r['solvent'] ?? '').trim();
    final areas = [for (final k in const ['a1', 'a2', 'a3']) numOf(r[k])].whereType<double>().where((a) => a > 0).toList();
    final conc = numOf(r['stdConc']);
    final sample = numOf(r['sampleArea']);
    final stdMean = areas.isEmpty ? null : mean(areas);
    final rsd = areas.length < 2 ? null : rsdOf(areas);
    final typed = numOf(r['limit']);
    final q3c = q3cLimit(name);
    final limit = pos(typed) ? typed : q3c;
    final double? ppm = stdMean != null && pos(conc) && pos(v) && pos(w) && sample != null && sample >= 0 ? (sample / stdMean) * conc! * v! / (w! / 1000) : null;
    out.add(OviRow(
      name: name,
      stdMean: stdMean,
      stdSd: areas.length < 2 ? null : sd(areas),
      stdRsd: rsd,
      ppm: ppm,
      limit: limit,
      limitFromQ3c: !pos(typed) && q3c != null,
      rsdOk: rsd == null || !pos(lim) ? null : rsd <= lim!,
      status: ppm == null || limit == null ? null : (ppm <= limit ? complies : doesNotComply),
    ));
  }
  return OviResult(out, overall([for (final r in out) r.status]));
}
