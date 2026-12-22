// Nitrosamine acceptable-intake (AI) limits per ICH M7 / EMA / FDA guidance: single nitrosamine, several
// nitrosamines in one product (most potent AI, fixed % split, flexible batch sum), the longer-term (interim) limit
// with the 13.3x / 6.7x multipliers and the 1.5 ug/day cap, and the 304-entry database search.
// Dart port of the TypeScript engine `nitrosamine.ts` (+ data/nitrosamineCatalog.ts -> data/nitrosamine_catalog.dart),
// pinned against the LabQuants `nitrosamine_*` calculators. Pure Dart, no Flutter imports.
//
// Units: AI in ng/day, maximum daily dose (MDD) in mg/day, so ppm = AI / MDD.
//
// Source corpus: nitrosamine_single.json (120), nitrosamine_ltl.json (160), nitrosamine_multi.json (200),
//   nitrosamine_search.json (30)  -> test_fixtures/ (same names).
// Verification: test/engines/nitrosamine_test.dart - all four endpoints 100 % (120/120, 160/160, 200/200, 30/30).
import 'data/nitrosamine_catalog.dart';
import 'js_compat_b.dart';

export 'data/nitrosamine_catalog.dart' show NitrosamineEntry, nitrosamineCatalog;

/// A text input as a number; '' and anything non-numeric are "not entered" (null).
double? toNum(Object? s) => parseCell(s);

// -- single ----------------------------------------------------------------------------------------------------

class SingleResult {
  const SingleResult(this.ppm, this.ppb);
  final double ppm, ppb;
  Map<String, dynamic> toJson() => {'ok': true, 'ppm': ppm, 'ppb': ppb};
}

/// Limit of one nitrosamine: AI / MDD. Needs AI > 0 and MDD > 0, otherwise null (the screen shows nothing).
SingleResult? calcSingle(Object? ai, Object? mdd) {
  final a = toNum(ai);
  final m = toNum(mdd);
  if (a == null || m == null || !(a > 0) || !(m > 0)) return null;
  final ppm = a / m;
  return SingleResult(ppm, ppm * 1000);
}

// -- longer-term limit -----------------------------------------------------------------------------------------

const String ltlUpTo12Months = 'upTo12Months';
const String ltlMoreThan12Months = 'moreThan12Months';
const String ltlExceptionNone = 'none';
const String ltlExceptionNegativeEat = 'negativeEat';

const double ltlCapNg = 1500;
const double ltlMultiplierUpTo12 = 13.3;
const double ltlMultiplierMoreThan12 = 6.7;

const String ltlNoteLifted = 'Cap lifted — Negative GLP-compliant EAT result (EMA Q&A 10)';
const String ltlNoteCapped = 'Capped at 1.5 µg/day (1500 ng/day) — standard EMA rule';
String ltlNoteBelowCap(double multiplier) =>
    '${_jsNum(multiplier)}× AI is below the 1.5 µg/day cap — no capping required';

/// JS String(number) for the multipliers (13.3, 6.7): no trailing ".0".
String _jsNum(double v) => v == v.truncateToDouble() ? v.toInt().toString() : v.toString();

class LtlResult {
  const LtlResult({
    required this.multiplier,
    required this.rawInterim,
    required this.interimAi,
    required this.wasCapped,
    required this.capNote,
    required this.limitPpm,
    required this.limitPpb,
  });
  final double multiplier;

  /// AI x multiplier before any cap, ng/day.
  final double rawInterim;

  /// AI used for the limit after the cap (unless lifted by a negative EAT), ng/day.
  final double interimAi;
  final bool wasCapped;
  final String capNote;

  /// Null until a valid MDD is entered.
  final double? limitPpm, limitPpb;

  Map<String, dynamic> toJson() => {
        'multiplier': multiplier,
        'rawInterim': rawInterim,
        'interimAi': interimAi,
        'wasCapped': wasCapped,
        'capNote': capNote,
        'limitPpm': limitPpm,
        'limitPpb': limitPpb,
      };
}

LtlResult? calcLtl(Object? ai, Object? mdd, String duration, String exception) {
  final a = toNum(ai);
  if (a == null || !(a > 0)) return null;
  final multiplier = duration == ltlUpTo12Months ? ltlMultiplierUpTo12 : ltlMultiplierMoreThan12;
  final rawInterim = a * multiplier;
  var interimAi = rawInterim;
  var wasCapped = false;
  final String capNote;
  if (exception == ltlExceptionNegativeEat) {
    capNote = ltlNoteLifted;
  } else if (rawInterim > ltlCapNg) {
    interimAi = ltlCapNg;
    wasCapped = true;
    capNote = ltlNoteCapped;
  } else {
    capNote = ltlNoteBelowCap(multiplier);
  }
  final m = toNum(mdd);
  final limitPpm = m != null && m > 0 ? interimAi / m : null;
  return LtlResult(
    multiplier: multiplier,
    rawInterim: rawInterim,
    interimAi: interimAi,
    wasCapped: wasCapped,
    capNote: capNote,
    limitPpm: limitPpm,
    limitPpb: limitPpm == null ? null : limitPpm * 1000,
  );
}

// -- multiple --------------------------------------------------------------------------------------------------

/// 0 = most potent AI governs all; 1 = fixed % split of each AI; 2 = flexible, found levels summed against limits.
class MultiRowInput {
  const MultiRowInput({required this.name, required this.fullName, required this.ai, required this.extra});

  final String name;
  final String fullName;

  /// ng/day.
  final num? ai;

  /// Option 1: % of the AI allotted to this impurity. Option 2: found level, ppm. Option 0: unused.
  final Object? extra;

  factory MultiRowInput.fromJson(Map<String, dynamic> j) => MultiRowInput(
        name: (j['name'] ?? '').toString(),
        fullName: (j['fullName'] ?? '').toString(),
        ai: j['ai'] is num ? j['ai'] as num : null,
        extra: j['extra'],
      );
}

abstract class MultiResult {
  const MultiResult();
  Map<String, dynamic> toJson();
}

class MultiPotentResult extends MultiResult {
  const MultiPotentResult({
    required this.potentName,
    required this.potentFullName,
    required this.potentAi,
    required this.limitPpm,
    required this.limitPpb,
    required this.compoundNames,
  });
  final String potentName, potentFullName;
  final double potentAi, limitPpm, limitPpb;
  final List<String> compoundNames;
  @override
  Map<String, dynamic> toJson() => {
        'option': 0,
        'potentName': potentName,
        'potentFullName': potentFullName,
        'potentAi': potentAi,
        'limitPpm': limitPpm,
        'limitPpb': limitPpb,
        'compoundNames': compoundNames,
      };
}

class MultiSplitRow {
  const MultiSplitRow({
    required this.name,
    required this.fullName,
    required this.ai,
    required this.limitPpm,
    required this.limitPpb,
    required this.aiSplitPct,
    required this.specPpm,
    required this.specPpb,
  });
  final String name, fullName;
  final double ai, limitPpm, limitPpb;

  /// Null when the split was left blank or is not a number.
  final double? aiSplitPct, specPpm, specPpb;
  Map<String, dynamic> toJson() => {
        'name': name,
        'fullName': fullName,
        'ai': ai,
        'limitPpm': limitPpm,
        'limitPpb': limitPpb,
        'aiSplitPct': aiSplitPct,
        'specPpm': specPpm,
        'specPpb': specPpb,
      };
}

class MultiSplitResult extends MultiResult {
  const MultiSplitResult({required this.rows, required this.totalSplitPct, required this.splitsValid});
  final List<MultiSplitRow> rows;
  final double totalSplitPct;
  final bool splitsValid;
  @override
  Map<String, dynamic> toJson() => {
        'option': 1,
        'rows': rows.map((r) => r.toJson()).toList(),
        'totalSplitPct': totalSplitPct,
        'splitsValid': splitsValid,
      };
}

class MultiBatchRow {
  const MultiBatchRow({
    required this.name,
    required this.fullName,
    required this.ai,
    required this.limitPpm,
    required this.foundPpm,
    required this.pct,
    required this.pass,
  });
  final String name, fullName;
  final double ai, limitPpm, foundPpm;

  /// Found as % of the limit.
  final double pct;
  final bool pass;
  Map<String, dynamic> toJson() => {
        'name': name,
        'fullName': fullName,
        'ai': ai,
        'limitPpm': limitPpm,
        'foundPpm': foundPpm,
        'pct': pct,
        'pass': pass,
      };
}

class MultiBatchResult extends MultiResult {
  const MultiBatchResult({required this.rows, required this.total, required this.pass});
  final List<MultiBatchRow> rows;

  /// Sum of the % of limit; the batch passes when it is at most 100.
  final double total;
  final bool pass;
  @override
  Map<String, dynamic> toJson() => {
        'option': 2,
        'rows': rows.map((r) => r.toJson()).toList(),
        'total': total,
        'pass': pass,
      };
}

/// Splits count as adding up to 100 % when within this (probed: 100.0099 passes, 100.01 does not).
const double splitTol = 0.01;

/// At least two nitrosamines and a positive MDD are needed; otherwise null.
MultiResult? calcMulti(int option, Object? mdd, List<MultiRowInput> rows) {
  final m = toNum(mdd);
  if (m == null || !(m > 0) || rows.length < 2) return null;
  final valid = rows.where((r) => r.ai != null && r.ai!.isFinite && r.ai! > 0).toList();
  if (valid.length < 2) return null;
  if (option == 0) {
    var potent = valid[0];
    for (final r in valid) {
      if (r.ai! <= potent.ai!) potent = r; // ties: the last row wins
    }
    final limitPpm = potent.ai! / m;
    return MultiPotentResult(
      potentName: potent.name,
      potentFullName: potent.fullName,
      potentAi: potent.ai!.toDouble(),
      limitPpm: limitPpm,
      limitPpb: limitPpm * 1000,
      compoundNames: valid.map((r) => r.name).toList(),
    );
  }
  if (option == 1) {
    final out = valid.map((r) {
      final ai = r.ai!.toDouble();
      final limitPpm = ai / m;
      final aiSplitPct = toNum(r.extra);
      final specPpm = aiSplitPct == null ? null : (limitPpm * aiSplitPct) / 100;
      return MultiSplitRow(
        name: r.name,
        fullName: r.fullName,
        ai: ai,
        limitPpm: limitPpm,
        limitPpb: limitPpm * 1000,
        aiSplitPct: aiSplitPct,
        specPpm: specPpm,
        specPpb: specPpm == null ? null : specPpm * 1000,
      );
    }).toList();
    final total = out.fold<double>(0, (s, r) => s + (r.aiSplitPct ?? 0));
    return MultiSplitResult(rows: out, totalSplitPct: total, splitsValid: (total - 100).abs() < splitTol);
  }
  final out = valid.map((r) {
    final ai = r.ai!.toDouble();
    final limitPpm = ai / m;
    final foundPpm = toNum(r.extra) ?? 0;
    final pct = (foundPpm / limitPpm) * 100;
    return MultiBatchRow(name: r.name, fullName: r.fullName, ai: ai, limitPpm: limitPpm, foundPpm: foundPpm, pct: pct, pass: pct <= 100);
  }).toList();
  final total = out.fold<double>(0, (s, r) => s + r.pct);
  return MultiBatchResult(rows: out, total: total, pass: total <= 100);
}

// -- database search -------------------------------------------------------------------------------------------

class SearchResult {
  const SearchResult(this.total, this.all, this.results);
  final int total, all;
  final List<NitrosamineEntry> results;
  Map<String, dynamic> toJson() => {'total': total, 'all': all, 'results': results.map((e) => e.toJson()).toList()};
}

/// Case-insensitive search over name, abbreviation and source drug; at most `limit` hits in database order.
SearchResult searchNitrosamines(String query, [int limit = 100]) {
  final q = query.trim().toLowerCase();
  final hits = q.isEmpty
      ? nitrosamineCatalog
      : nitrosamineCatalog
          .where((e) => e.name.toLowerCase().contains(q) || (e.abbr ?? '').toLowerCase().contains(q) || e.source.toLowerCase().contains(q))
          .toList();
  final cap = limit < 0 ? 0 : (limit > 100 ? 100 : limit);
  return SearchResult(hits.length, nitrosamineCatalog.length, hits.take(cap).toList());
}
