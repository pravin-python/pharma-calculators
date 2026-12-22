/// Result widgets and text helpers shared by the related-substances validation screens.
library;

import 'package:flutter/material.dart';

import '../../../engines/rs_shared.dart' show complies;
import '../../../ui/ui.dart';
import 'rs_wire.dart';

/// A result map as the engines return it.
typedef R = Map<String, dynamic>;

/// Fixed-decimals text of a number; '-' when there is none.
String fx(Object? n, [int dp = 4]) => n is num && n.isFinite ? n.toStringAsFixed(dp) : '-';

/// Text of a value; '-' when it is empty.
String sx(Object? s) => s == null || s == '' ? '-' : '$s';

/// Cell text of an impurity result: the value, or its tag (ND / BQL).
String tagText(String tag, double? v, [int dp = 4]) => tag == 'VAL' && v != null ? v.toStringAsFixed(dp) : (tag.isEmpty ? '-' : tag);

List<R> rows(Object? v) => [for (final x in (v as List? ?? const [])) x as R];

/// 'Complies' / 'Does Not Comply' as a pill, '-' when nothing was judged.
Widget statusPill(String? s) => s == null || s.isEmpty ? const Text('-') : VerdictChip(s == complies ? Verdict.pass : Verdict.fail, label: s);

Verdict? verdictOf(String? s) => s == null ? null : (s == complies ? Verdict.pass : Verdict.fail);

/// Read-only table whose cells are text or widgets (status pills); the first column is left aligned, the rest right.
class RsTable extends StatelessWidget {
  const RsTable({super.key, required this.heads, required this.rows});
  final List<String> heads;
  final List<List<Object>> rows;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget cell(Object c, bool first) => c is Widget ? c : Text('$c', style: TextStyle(fontSize: 13, fontWeight: first ? FontWeight.w600 : FontWeight.w400));
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: 36,
        dataRowMinHeight: 34,
        dataRowMaxHeight: 42,
        columnSpacing: 20,
        horizontalMargin: 8,
        dividerThickness: 0.6,
        headingTextStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: cs.onSurface),
        columns: [for (var i = 0; i < heads.length; i++) DataColumn(label: Text(heads[i]), numeric: i > 0)],
        rows: [
          for (final r in rows) DataRow(cells: [for (var i = 0; i < r.length; i++) DataCell(cell(r[i], i == 0))]),
        ],
      ),
    );
  }
}

/// Grid of small stat tiles.
class StatGrid extends StatelessWidget {
  const StatGrid(this.tiles, {super.key});
  final List<StatTile> tiles;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [for (final t in tiles) SizedBox(width: 168, child: t)]);
}

/// The closing "Complies / Does not comply" banner; nothing when nothing was judged.
class OverallBanner extends StatelessWidget {
  const OverallBanner(this.status, {super.key});
  final String? status;

  @override
  Widget build(BuildContext context) {
    if (status == null) return const SizedBox.shrink();
    final ok = status == complies;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: InfoBanner(ok ? 'Complies.' : 'Does not comply.', kind: ok ? BannerKind.success : BannerKind.error),
    );
  }
}

/// What the standard block resolved to: concentration after each step, mean, SD, %RSD and the bracketing %RSDs.
class StdSummary extends StatelessWidget {
  const StdSummary(this.r, {super.key});
  final R r;

  @override
  Widget build(BuildContext context) {
    final stages = (r['stdStageConcs'] as List?) ?? const [];
    final bkt = (r['bktRsds'] as List?) ?? const [];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      RsTable(heads: const ['Stage', 'Concentration'], rows: [
        for (var i = 0; i < stages.length; i++) [i == 0 ? 'After weighing' : 'After dilution ${i + 1}', fx(stages[i], 6)],
      ]),
      const SizedBox(height: 10),
      StatGrid([
        StatTile(label: 'Std conc.', value: fx(r['stdConc'], 6)),
        if (r.containsKey('stdMean')) ...[
          StatTile(label: 'Mean area', value: fx(r['stdMean'], 2)),
          StatTile(label: 'SD', value: fx(r['stdSd'], 2)),
          StatTile(label: '%RSD', value: fx(r['stdRsd'], 2)),
        ],
      ]),
      if (bkt.any((b) => b != null)) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Bracketing %RSD: ${bkt.map((b) => fx(b, 2)).join(' / ')}', style: const TextStyle(fontSize: 12))),
    ]);
  }
}

/// The error message of a failed calculation, with the standard block when the engine got that far.
class RsError extends StatelessWidget {
  const RsError(this.r, {super.key});
  final R r;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InfoBanner('${r['error'] ?? ''}', kind: BannerKind.error),
        if (r['stdStageConcs'] != null) ...[const SizedBox(height: 16), Section(title: 'Standard', child: StdSummary(r))],
      ]);
}

/// Key / value pairs of the inputs worth printing on a report: the typed fields of [paths] that are not empty.
List<(String, String)> inputPairs(RsWire w, Map<String, String> paths) => [
      for (final e in paths.entries)
        if (w.text(e.key).trim().isNotEmpty) (e.value, w.text(e.key)),
    ];

/// The standard-preparation inputs, as printed on every report of these screens.
const Map<String, String> stdInputLabels = {
  'potency': 'Standard potency (%)',
  'mwBase': 'MW-I (base)',
  'mwSalt': 'MW-II (salt)',
  'stdWt': 'Standard weight (mg)',
  'stdDil1': 'Made up to (mL)',
  'stdMl2': 'Dilution 2 taken (mL)',
  'stdDil2': 'Dilution 2 to (mL)',
  'stdMl3': 'Dilution 3 taken (mL)',
  'stdDil3': 'Dilution 3 to (mL)',
  'stdMl4': 'Dilution 4 taken (mL)',
  'stdDil4': 'Dilution 4 to (mL)',
};


