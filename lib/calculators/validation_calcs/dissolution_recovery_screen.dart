/// Recovery in dissolution (three spike levels across the vessels), solid or liquid spike. The solid-spike screen
/// takes the API added to each vessel in mg; the liquid-spike screen takes the volume of a stock solution added
/// (stocks 1-3, each level naming the stock it uses). Engines: dissolutionRecoverySolid / dissolutionRecoveryLiquid.
library;

import 'package:flutter/material.dart';

import '../../engines/assay_validation.dart';
import '../../ui/ui.dart';
import 'shared_g2/examples.dart';
import 'shared_g2/format.dart';
import 'shared_g2/result_widgets.dart';
import 'shared_g2/std_prep.dart';
import 'shared_g2/wire.dart';
import 'shared_g2/wire_widgets.dart';

class DissolutionRecoveryScreen extends StatefulWidget {
  const DissolutionRecoveryScreen({super.key, required this.liquid});

  /// true = liquid spike (stock volumes), false = solid spike (API weights).
  final bool liquid;

  @override
  State<DissolutionRecoveryScreen> createState() => _DissolutionRecoveryState();
}

class _DissolutionRecoveryState extends State<DissolutionRecoveryScreen> {
  late final Wire wire = Wire(widget.liquid ? dissolutionLiquidExample() : dissolutionSolidExample(), blank: dissolutionBlank(liquid: widget.liquid));

  bool get _liquid => widget.liquid;
  String get _title => _liquid ? 'Recovery - Dissolution (Liquid Spike)' : 'Recovery - Dissolution (Solid Spike)';
  String get _addedKey => _liquid ? 'mlSpiked' : 'apiAdded';

  @override
  void initState() {
    super.initState();
    wire.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    wire.removeListener(_refresh);
    wire.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _result => _liquid ? dissolutionRecoveryLiquid(wire.data) : dissolutionRecoverySolid(wire.data);

  bool _hasResult(Map<String, dynamic> r) => r['ok'] != false && r['overallMean'] != null;

  void _example() {
    wire.loadExample();
    showToast(context, 'Example data loaded and calculated.');
  }

  Future<void> _export(Map<String, dynamic> r) async {
    if (!_hasResult(r)) {
      showToast(context, 'Nothing to export yet - enter the standard, the sample details and the injections.');
      return;
    }
    final levels = r.rows('levels');
    await exportPdf(context, title: 'Recovery Report - Dissolution (${_liquid ? 'Liquid' : 'Solid'} Spike)', sections: [
      ...StdSummary(r).pdf(),
      PdfSection.keyValue('Sample', [
        ('Label claim (mg)', sx(wire.text('labelClaim'))),
        ('Media volume (mL)', sx(wire.text('mediaVol'))),
        ('Sample dilution factor (media x dilution)', fx(r.dbl('sampleDilFactor'), 4)),
        ('Spike potency (%)', sx(wire.text('spikePotency'))),
        ('Spike MW base / salt', '${sx(wire.text('spikeMwBase'))} / ${sx(wire.text('spikeMwSalt'))}'),
        ('Recovery limits (%)', '${sx(wire.text('recNlt'))} - ${sx(wire.text('recNmt'))}, RSD NMT ${sx(wire.text('rsdNmt'))}'),
      ]),
      if (_liquid)
        PdfSection.table('Stock solutions', ['Stock', 'As is (mg/mL)', 'Corrected (mg/mL)'], [
          for (final s in r.rows('stocks')) ['${s.dbl('stockNo')?.toInt()}', fx(s.dbl('concAsIs'), 6), fx(s.dbl('concCorrected'), 6)],
        ]),
      for (final l in levels)
        PdfSection.table('Level ${l.str('label')}${_liquid ? ' (stock ${l.dbl('stockNo')?.toInt() ?? '-'})' : ''}', ['Set', 'Added (mg)', 'Mean area', 'Found (mg)', 'Recovery %'], [
          for (var i = 0; i < l.rows('sets').length; i++) _setRow(i, l.rows('sets')[i]),
          ['Mean', '', '', '', '${sx(l.str('reportedMean'))} (RSD ${fx(l.dbl('rsd'), 2)}) ${l.str('status') ?? ''}'],
        ]),
      PdfSection.keyValue('Summary', [
        ('Mean recovery (%)', sx(r.str('reportedMean'))),
        ('Standard deviation', fx(r.dbl('overallSd'), 3)),
        ('% RSD', sx(r.str('reportedRsd'))),
        if (r.dbl('ciLower') != null) ('95 % confidence interval', '${fx(r.dbl('ciLower'), 2)} - ${fx(r.dbl('ciUpper'), 2)}'),
        ('RSD', sx(r.str('overallRsdStatus'))),
        ('Result', sx(r.str('overallStatus'))),
      ]),
    ]);
  }

  List<String> _setRow(int i, Map<String, dynamic> s) =>
      ['${i + 1}', fx(s.dbl('addedCorrected'), 4), fx(s.dbl('meanArea'), 1), fx(s.dbl('mgFound'), 4), fx(s.dbl('recoveryPct'), 2)];

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return CalcScaffold(
      title: _title,
      description: _liquid ? 'Three-level liquid-spike dissolution recovery with common or level stocks' : 'Three-level solid-spike dissolution recovery across vessels',
      onExample: _example,
      onClear: wire.clear,
      onExportPdf: () => _export(r),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        StdPrepSection(wire),
        gap,
        _sampleCard(r),
        gap,
        _spikeCard(r),
        gap,
        _limitsCard(),
        for (var i = 0; i < wire.list('levels').length; i++) ...[gap, _levelCard(i)],
      ]),
      result: _resultColumn(r),
    );
  }

  Widget _sampleCard(Map<String, dynamic> r) => Section(title: 'Sample', subtitle: 'Sample dilution factor: ${fx(r.dbl('sampleDilFactor'), 4)}', children: [
        FieldWrap([
          WField(wire, 'labelClaim', 'Label claim', unit: 'mg'),
          WField(wire, 'mediaVol', 'Media volume', unit: 'mL'),
          WField(wire, 'sampleMl2', 'Dilution - taken', unit: 'mL'),
          WField(wire, 'sampleDil2', 'Dilution - to', unit: 'mL'),
        ]),
      ]);

  Widget _spikeCard(Map<String, dynamic> r) {
    final stocks = r.rows('stocks');
    return Section(
      title: 'Spike',
      subtitle: _liquid ? 'Stock solutions of the spike; each level takes a volume of one stock.' : 'Purity and salt factor of the API added.',
      children: [
        FieldWrap([
          WField(wire, 'spikePotency', 'Spike potency', unit: '%'),
          WField(wire, 'spikeMwBase', 'MW-I (base)'),
          WField(wire, 'spikeMwSalt', 'MW-II (salt)'),
        ]),
        if (_liquid) ...[
          const SizedBox(height: 14),
          WTable(wire, 'stocks', const [WColumn('wt', 'Weight (mg)'), WColumn('dil1', 'Made up to (mL)'), WColumn('ml2', 'Taken (mL)'), WColumn('dil2', 'To (mL)')]),
          if (stocks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Corrected concentration (mg/mL): ${[for (final s in stocks) 'stock ${s.dbl('stockNo')?.toInt()} = ${fx(s.dbl('concCorrected'), 6)}'].join('   ')}'),
            ),
        ],
      ],
    );
  }

  Widget _limitsCard() => Section(title: 'Acceptance limits and reporting', children: [
        FieldWrap([
          WField(wire, 'recNlt', 'Recovery NLT', unit: '%'),
          WField(wire, 'recNmt', 'Recovery NMT', unit: '%'),
          WField(wire, 'rsdNmt', 'RSD NMT', unit: '%'),
          WField(wire, 'dpMean', 'Decimals - mean'),
          WField(wire, 'dpRsd', 'Decimals - RSD'),
        ], width: 150),
      ]);

  Widget _levelCard(int i) {
    final label = wire.text('levels.$i.label');
    return Section(title: 'Level $label', subtitle: 'Two injections of each vessel.', children: [
      if (_liquid) ...[
        SizedBox(width: 160, child: WField(wire, 'levels.$i.stockNo', 'Stock no.')),
        const SizedBox(height: 12),
      ],
      WTable(wire, 'levels.$i.sets', [
        WColumn(_addedKey, _liquid ? 'Stock spiked (mL)' : 'API added (mg)'),
        const WColumn('area1', 'Area 1'),
        const WColumn('area2', 'Area 2'),
      ]),
    ]);
  }

  Widget _resultColumn(Map<String, dynamic> r) {
    final failed = r['ok'] == false;
    final has = _hasResult(r);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Section(title: 'Result', children: [
        if (failed)
          InfoBanner(sx(r['error']), kind: BannerKind.warning)
        else if (!has)
          const EmptyHint('Enter the standard, the sample details and the injections to see the result.')
        else
          _summary(r),
      ]),
      if (!failed) ...[
        gap,
        Section(title: 'Standard', child: StdSummary(r)),
        if (has) ...[
          if (_liquid) ...[gap, _stocksResult(r)],
          for (final l in r.rows('levels')) ...[gap, _levelResult(l)],
        ],
      ],
    ]);
  }

  Widget _summary(Map<String, dynamic> r) {
    final rsdStatus = r.str('overallRsdStatus');
    final ci = r.dbl('ciLower') == null ? null : '${fx(r.dbl('ciLower'), 2)} - ${fx(r.dbl('ciUpper'), 2)}';
    Widget tile(StatTile t) => SizedBox(width: 160, child: t);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 10, runSpacing: 10, children: [
        tile(StatTile(label: 'Mean recovery (%)', value: sx(r.str('reportedMean')))),
        tile(StatTile(label: 'Standard deviation', value: fx(r.dbl('overallSd'), 3))),
        tile(StatTile(label: '% RSD', value: sx(r.str('reportedRsd')), verdict: verdictOf(rsdStatus))),
        if (ci != null) tile(StatTile(label: '95 % CI', value: ci)),
      ]),
      const SizedBox(height: 12),
      StatusBanner(r.str('overallStatus'), detail: 'RSD ${rsdStatus ?? 'not judged'}.'),
      const SizedBox(height: 12),
      ResultTable(headers: const ['Level', 'Mean recovery', 'RSD', 'Result'], rows: [
        for (final l in r.rows('levels')) [sx(l.str('label')), sx(l.str('reportedMean')), fx(l.dbl('rsd'), 2), sx(l.str('status'))],
      ]),
    ]);
  }

  Widget _stocksResult(Map<String, dynamic> r) => Section(title: 'Stock solutions', child: ResultTable(headers: const ['Stock', 'As is (mg/mL)', 'Corrected (mg/mL)'], rows: [
        for (final s in r.rows('stocks')) ['${s.dbl('stockNo')?.toInt()}', fx(s.dbl('concAsIs'), 6), fx(s.dbl('concCorrected'), 6)],
      ]));

  Widget _levelResult(Map<String, dynamic> l) {
    final sets = l.rows('sets');
    final levelPct = sets.isEmpty ? null : sets.first.dbl('levelPct');
    return Section(
      title: 'Level ${l.str('label')}',
      subtitle: l.dbl('meanRecovery') == null ? null : 'Mean recovery ${fx(l.dbl('meanRecovery'), 2)} %, RSD ${fx(l.dbl('rsd'), 2)} % - level ${fx(levelPct, 1)} % of label',
      trailing: StatusChip(l.str('status')),
      child: ResultTable(headers: const ['Set', 'Added (mg)', 'Mean area', 'Found (mg)', 'Recovery %'], rows: [for (var i = 0; i < sets.length; i++) _setRow(i, sets[i])]),
    );
  }
}
