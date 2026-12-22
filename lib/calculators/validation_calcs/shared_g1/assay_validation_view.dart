/// The screen body shared by Method Precision - Assay, Method Precision by Recovery - Assay and Recovery - Assay
/// (Solid Spike): standard, sample, spike, limits, replicate tables, live results and the PDF export.
library;

import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'assay_validation_form.dart';
import 'format.dart';
import 'layout.dart';
import 'std_prep_form.dart';

/// Result-map reading helpers for the three kinds.
class _Reading {
  _Reading(this.kind, this.r);
  final AssayKind kind;
  final Map<String, dynamic> r;

  bool get failed => r['ok'] == false;
  bool get _single => kind == AssayKind.methodPrecision;
  double? get mean => dbl(r[_single ? 'meanAssay' : 'overallMean']);
  double? get sd => dbl(r[_single ? 'sdAssay' : 'overallSd']);
  double? get rsd => dbl(r[_single ? 'rsdAssay' : 'overallRsd']);
  String? get rsdStatus => (r[kind == AssayKind.recoverySolid ? 'overallRsdStatus' : 'rsdStatus']) as String?;
  String? get overallStatus => r['overallStatus'] as String?;
  List<Map<String, dynamic>> get preps => [for (final p in (r['preps'] as List? ?? const [])) (p as Map).cast<String, dynamic>()];
  List<Map<String, dynamic>> get levels => [for (final l in (r['levels'] as List? ?? const [])) (l as Map).cast<String, dynamic>()];
  bool get hasResult => !failed && mean != null;
  String get meanLabel => _single ? 'Mean assay (%)' : 'Mean recovery (%)';
  String get meanText => (r['reportedMean'] as String?) ?? fmt(mean, 2);
  String get rsdText => (r['reportedRsd'] as String?) ?? fmt(rsd, 2);
}

class AssayValidationScreen extends StatefulWidget {
  const AssayValidationScreen({super.key, required this.kind, required this.title, required this.description, required this.pdfTitle, required this.example});

  final AssayKind kind;
  final String title;
  final String description;
  final String pdfTitle;

  /// The example as an engine request map.
  final Map<String, dynamic> example;

  @override
  State<AssayValidationScreen> createState() => _AssayValidationScreenState();
}

class _AssayValidationScreenState extends State<AssayValidationScreen> {
  late final AssayValidationForm f = AssayValidationForm(widget.kind);

  void _changed() => setState(() {});

  void _example() {
    setState(() => f.load(widget.example));
    showToast(context, 'Example data loaded and calculated.');
  }

  @override
  Widget build(BuildContext context) {
    final res = f.run();
    final rd = _Reading(widget.kind, res);
    final isMp = f.isPrecision;
    final limitNames = isMp ? ('Assay NLT', 'Assay NMT') : ('Recovery NLT', 'Recovery NMT');
    Widget num(String label, String text, ValueChanged<String> set, {String? unit}) =>
        NumField(label: label, text: text, unit: unit, onChanged: (v) => setState(() => set(v)));

    return CalcScaffold(
      title: widget.title,
      description: widget.description,
      onExample: _example,
      onClear: () => setState(f.clear),
      onExportPdf: rd.hasResult ? () => exportPdf(context, title: widget.pdfTitle, sections: _pdf(rd, res)) : null,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        StdPrepSection(form: f.std, result: res, onChanged: _changed),
        cardGap,
        Section(
          title: 'Sample',
          subtitle: res['sampleDilFactor'] == null ? null : 'Sample dilution factor: ${fmt(dbl(res['sampleDilFactor']), 4)}',
          child: FieldGrid(children: [
            num('Average unit weight', f.avgWt, (v) => f.avgWt = v, unit: 'mg'),
            num('Label claim', f.labelClaim, (v) => f.labelClaim = v, unit: 'mg'),
            if (f.hasTheoreticalWeight) num('Theoretical sample weight', f.theoSampleWt, (v) => f.theoSampleWt = v, unit: 'mg'),
            num('Sample made up to', f.sampleDil1, (v) => f.sampleDil1 = v, unit: 'mL'),
            num('Dilution - taken', f.sampleMl2, (v) => f.sampleMl2 = v, unit: 'mL'),
            num('Dilution - to', f.sampleDil2, (v) => f.sampleDil2 = v, unit: 'mL'),
          ]),
        ),
        if (!isMp) ...[
          cardGap,
          Section(
            title: 'Spike',
            subtitle: 'Purity and salt factor of the API added.',
            child: FieldGrid(children: [
              num('Spike potency', f.spikePotency, (v) => f.spikePotency = v, unit: '%'),
              num('Mol. wt (base)', f.spikeMwBase, (v) => f.spikeMwBase = v),
              num('Mol. wt (salt)', f.spikeMwSalt, (v) => f.spikeMwSalt = v),
            ]),
          ),
        ],
        cardGap,
        Section(
          title: 'Acceptance limits and reporting',
          child: FieldGrid(children: [
            num(limitNames.$1, f.nlt, (v) => f.nlt = v, unit: '%'),
            num(limitNames.$2, f.nmt, (v) => f.nmt = v, unit: '%'),
            num('RSD NMT', f.rsdNmt, (v) => f.rsdNmt = v, unit: '%'),
            num('Decimals - mean', f.dpMean, (v) => f.dpMean = v),
            num('Decimals - RSD', f.dpRsd, (v) => f.dpRsd = v),
          ]),
        ),
        cardGap,
        if (f.hasLevels) ..._levelCards(rd) else _prepsCard(rd),
      ]),
      result: _resultPanel(rd),
    );
  }

  // -- replicate tables -------------------------------------------------------------------------------

  Widget _prepsCard(_Reading rd) {
    final isMp = f.isPrecision;
    final computed = rd.preps;
    final columns = [
      GridColumn(isMp ? 'Sample wt' : 'API added', unit: 'mg'),
      const GridColumn('Area 1'),
      const GridColumn('Area 2'),
      const GridColumn('Mean area', readOnly: true),
      if (isMp) const GridColumn('mg / unit', readOnly: true) else const GridColumn('Added (mg)', readOnly: true),
      if (!isMp) const GridColumn('Found (mg)', readOnly: true),
      GridColumn(isMp ? 'Assay %' : 'Recovery %', readOnly: true),
      const GridColumn('Result', readOnly: true, numeric: false, flex: 2),
    ];
    List<String> extra(Map<String, dynamic>? p) => [
          fmt(dbl(p?['meanArea']), 1),
          if (isMp) fmt(dbl(p?['mgPerUnit']), 4) else fmt(dbl(p?['addedCorrected']), 4),
          if (!isMp) fmt(dbl(p?['mgFound']), 4),
          isMp ? fmt(dbl(p?['assayPct']), 2) : fmt(dbl(p?['recoveryPct']), 2),
          orDash(p?['status'] as String?),
        ];
    return Section(
      title: isMp ? 'Preparations' : 'Spiked preparations',
      subtitle: 'Two injections of each preparation.',
      child: WideScroll(
        minWidth: 820,
        child: DataGrid(
          columns: columns,
          rows: [for (final (i, r) in f.preps.indexed) [...r, ...extra(i < computed.length ? computed[i] : null)]],
          minRows: 2,
          addLabel: 'Add preparation',
          onChanged: (rows) => setState(() => f.preps = inputColumns(rows, setColumns)),
        ),
      ),
    );
  }

  List<Widget> _levelCards(_Reading rd) {
    final computed = rd.levels;
    const columns = [
      GridColumn('API added', unit: 'mg'),
      GridColumn('Area 1'),
      GridColumn('Area 2'),
      GridColumn('Mean area', readOnly: true),
      GridColumn('Added (mg)', readOnly: true),
      GridColumn('Found (mg)', readOnly: true),
      GridColumn('Recovery %', readOnly: true),
    ];
    return [
      for (final (li, sets) in f.levels.indexed) ...[
        if (li > 0) cardGap,
        Builder(builder: (context) {
          final lv = li < computed.length ? computed[li] : null;
          final lvSets = [for (final s in (lv?['sets'] as List? ?? const [])) (s as Map).cast<String, dynamic>()];
          final subtitle = lv?['meanRecovery'] == null ? null : 'Mean recovery ${fmt(dbl(lv?['meanRecovery']), 2)} %, RSD ${fmt(dbl(lv?['rsd']), 2)} %';
          return Section(
            title: 'Level ${levelLabels[li]}',
            subtitle: subtitle,
            trailing: lv?['status'] == null ? null : VerdictChip(verdictOf(lv?['status'] as String?)!),
            child: WideScroll(
              minWidth: 760,
              child: DataGrid(
                columns: columns,
                rows: [
                  for (final (si, r) in sets.indexed)
                    [
                      ...r,
                      fmt(dbl(si < lvSets.length ? lvSets[si]['meanArea'] : null), 1),
                      fmt(dbl(si < lvSets.length ? lvSets[si]['addedCorrected'] : null), 4),
                      fmt(dbl(si < lvSets.length ? lvSets[si]['mgFound'] : null), 4),
                      fmt(dbl(si < lvSets.length ? lvSets[si]['recoveryPct'] : null), 2),
                    ],
                ],
                minRows: 2,
                addLabel: 'Add set',
                onChanged: (rows) => setState(() => f.levels[li] = inputColumns(rows, setColumns)),
              ),
            ),
          );
        }),
      ],
    ];
  }

  // -- results ----------------------------------------------------------------------------------------

  Widget _resultPanel(_Reading rd) {
    if (rd.failed) return Section(title: 'Result', child: InfoBanner('${rd.r['error']}', kind: BannerKind.warning));
    if (!rd.hasResult) {
      return const Section(title: 'Result', child: InfoBanner('Enter the standard, the sample details and the injections to see the result.'));
    }
    final ciLo = dbl(rd.r['ciLower']), ciHi = dbl(rd.r['ciUpper']);
    Widget tile(String l, String v, {Verdict? verdict}) => SizedBox(width: 170, child: StatTile(label: l, value: v, verdict: verdict));
    return Section(title: 'Result', children: [
      Wrap(spacing: 10, runSpacing: 10, children: [
        tile(rd.meanLabel, rd.meanText),
        tile('Standard deviation', fmt(rd.sd, 3)),
        tile('% RSD', rd.rsdText, verdict: verdictOf(rd.rsdStatus)),
        if (ciLo != null && ciHi != null) tile('95 % CI', '${fmt(ciLo, 2)} - ${fmt(ciHi, 2)}'),
      ]),
      if (rd.overallStatus != null) ...[
        const SizedBox(height: 14),
        InfoBanner(
          '${rd.overallStatus == 'Complies' ? 'Complies' : 'Does not comply'}. RSD ${rd.rsdStatus ?? 'not judged'}.',
          kind: rd.overallStatus == 'Complies' ? BannerKind.success : BannerKind.error,
        ),
      ],
      if (f.hasLevels) ...[
        const SizedBox(height: 14),
        ResultTable(
          headers: const ['Level', 'Mean recovery', 'RSD', 'Result'],
          rows: [
            for (final l in rd.levels) ['${l['label']}', (l['reportedMean'] as String?) ?? fmt(dbl(l['meanRecovery']), 1), fmt(dbl(l['rsd']), 2), orDash(l['status'] as String?)],
          ],
        ),
      ],
    ]);
  }

  // -- PDF --------------------------------------------------------------------------------------------

  List<PdfSection> _pdf(_Reading rd, Map<String, dynamic> res) {
    final isMp = f.isPrecision;
    final ci = dbl(res['ciLower']) == null ? null : '${fmt(dbl(res['ciLower']), 2)} - ${fmt(dbl(res['ciUpper']), 2)}';
    return [
      ...f.std.pdfSections(res),
      PdfSection.keyValue('Sample', [
        ('Average unit weight (mg)', orDash(f.avgWt)),
        ('Label claim (mg)', orDash(f.labelClaim)),
        if (f.hasTheoreticalWeight) ('Theoretical sample weight (mg)', orDash(f.theoSampleWt)),
        if (!isMp) ('Spike potency (%)', orDash(f.spikePotency)),
        if (!isMp) ('Spike MW base / salt', '${f.spikeMwBase} / ${f.spikeMwSalt}'),
        ('Sample dilution factor', fmt(dbl(res['sampleDilFactor']), 4)),
      ]),
      if (f.hasLevels)
        for (final l in rd.levels)
          PdfSection.table('Level ${l['label']}', ['Set', 'Added (mg)', 'Mean area', 'Found (mg)', 'Recovery %'], [
            for (final (i, s) in (l['sets'] as List).indexed)
              ['${i + 1}', fmt(dbl((s as Map)['addedCorrected']), 4), fmt(dbl(s['meanArea']), 1), fmt(dbl(s['mgFound']), 4), fmt(dbl(s['recoveryPct']), 2)],
            ['Mean', '', '', '', '${(l['reportedMean'] as String?) ?? fmt(dbl(l['meanRecovery']), 1)} (RSD ${fmt(dbl(l['rsd']), 2)}) ${l['status'] ?? ''}'],
          ])
      else if (isMp)
        PdfSection.table('Preparations', ['Prep', 'Mean area', 'mg / unit', 'Assay %', 'Result'], [
          for (final (i, p) in rd.preps.indexed) ['${i + 1}', fmt(dbl(p['meanArea']), 1), fmt(dbl(p['mgPerUnit']), 4), fmt(dbl(p['assayPct']), 2), orDash(p['status'] as String?)],
        ])
      else
        PdfSection.table('Spiked preparations', ['Prep', 'Added (mg)', 'Found (mg)', 'Recovery %', 'Result'], [
          for (final (i, p) in rd.preps.indexed) ['${i + 1}', fmt(dbl(p['addedCorrected']), 4), fmt(dbl(p['mgFound']), 4), fmt(dbl(p['recoveryPct']), 2), orDash(p['status'] as String?)],
        ]),
      PdfSection.keyValue('Summary', [
        (rd.meanLabel, rd.meanText),
        ('Standard deviation', fmt(rd.sd, 3)),
        ('% RSD', rd.rsdText),
        if (ci != null) ('95 % confidence interval', ci),
        ('RSD', rd.rsdStatus ?? '-'),
        ('Result', rd.overallStatus ?? '-'),
      ]),
    ];
  }
}
