/// Building blocks shared by the two related-substances screens (Related Substances and Multiple Standards):
/// product settings, sample preparation, the impurity tables, the result cards, the standards-only Import and the
/// PDF sections. All of them read / write the same Wire tree the engine (computeMultipleStd) takes.
library;

import 'package:flutter/material.dart';

import '../../ui/ui.dart';
import 'common.dart';
import 'wire.dart';
import 'wire_widgets.dart';

/// Leaf keys that Clear leaves in place on the related-substances screens (limits, decimals, choices, names).
const rsKeep = {
  'productType', 'factorType', 'name', 'calcAgainst', 'stdIndex', 'factor', 'mwBase', 'mwSalt', 'rsdLimit', 'mainPeakRt',
  'defaultKnownLimit', 'defaultUnknownLimit', 'defaultTotalLimit', 'dpKnown', 'dpUnknown', 'dpTotal',
};

const _product = ['API', 'Formulation'];
const _factor = ['RRF', 'CF'];
const _factorLabel = {'RRF': 'RRF (divide)', 'CF': 'CF (multiply)'};

/// Product, factor type, formulation weights, limits and decimals.
class RsSettingsSection extends StatelessWidget {
  const RsSettingsSection(this.wire, {super.key});
  final Wire wire;

  @override
  Widget build(BuildContext context) => Section(title: 'Product and settings', children: [
        FieldWrap([
          WChoice(wire, 'productType', 'Product', _product),
          WField(wire, 'avgWt', 'Average weight', unit: 'mg'),
          WField(wire, 'labelClaim', 'Label claim', unit: 'mg'),
          WChoice(wire, 'factorType', 'Factor', _factor, labels: _factorLabel),
          WField(wire, 'rsdLimit', 'Standard %RSD limit', unit: '%'),
          WField(wire, 'mainPeakRt', 'Main peak RT'),
          WField(wire, 'defaultKnownLimit', 'Default known limit', unit: '%'),
          WField(wire, 'defaultUnknownLimit', 'Default unknown limit', unit: '%'),
          WField(wire, 'defaultTotalLimit', 'Default total limit', unit: '%'),
          WField(wire, 'dpKnown', 'Decimals - known'),
          WField(wire, 'dpUnknown', 'Decimals - unknown'),
          WField(wire, 'dpTotal', 'Decimals - total'),
        ]),
      ]);
}

/// Sample weight made up to dilution 1, then one optional dilution.
class RsSamplePrepSection extends StatelessWidget {
  const RsSamplePrepSection(this.wire, {super.key});
  final Wire wire;

  @override
  Widget build(BuildContext context) => Section(title: 'Sample preparation', subtitle: 'Weight made up to dilution 1, then an optional dilution (taken, to).', children: [
        FieldWrap([
          WField(wire, 'sampleWt', 'Sample weight', unit: 'mg'),
          WField(wire, 'sampleDil1', 'Made up to', unit: 'mL'),
          WField(wire, 'sampleMl2', 'Dilution - taken', unit: 'mL'),
          WField(wire, 'sampleDil2', 'Dilution - to', unit: 'mL'),
        ]),
      ]);
}

/// The known and unknown impurity tables. [ownStandards] adds the "Against" / "Std #" columns of the multi-standard screen.
class RsImpurityTables extends StatelessWidget {
  const RsImpurityTables(this.wire, {super.key, required this.ownStandards});
  final Wire wire;
  final bool ownStandards;

  @override
  Widget build(BuildContext context) {
    final factor = wire.text('factorType') == 'CF' ? 'CF' : 'RRF';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Section(
        title: 'Known impurities',
        subtitle: ownStandards ? 'Calculated against the impurity\'s own standard (Own Std, with its number counted from 0) or the API standard (API Std).' : 'Calculated against the API working standard.',
        child: WTable(wire, 'knownImpurities', [
          const WColumn('name', 'Name', flex: 2, numeric: false),
          if (ownStandards) const WColumn('calcAgainst', 'Against', flex: 2, choices: ['Own Std', 'API Std']),
          if (ownStandards) const WColumn('stdIndex', 'Std #'),
          WColumn('factor', factor),
          const WColumn('rt', 'RT'),
          const WColumn('area', 'Area', flex: 2),
          const WColumn('limit', 'Limit %'),
        ], addLabel: 'Add known impurity', keepKeys: const {'calcAgainst', 'factor'}),
      ),
      const SizedBox(height: 14),
      Section(
        title: 'Unknown impurities',
        subtitle: 'Calculated against the API working standard.',
        child: WTable(wire, 'unknownImpurities', [
          const WColumn('name', 'Name', flex: 2, numeric: false),
          WColumn('factor', factor),
          const WColumn('rt', 'RT'),
          const WColumn('area', 'Area', flex: 2),
          const WColumn('limit', 'Limit %'),
        ], addLabel: 'Add unknown impurity', keepKeys: const {'factor'}),
      ),
    ]);
  }
}

double? _d(Object? v) => (v as num?)?.toDouble();

String _tag(Map<String, dynamic> k) => k['isNd'] == true ? 'ND' : fx(_d(k['pct']), 4);

Verdict? _exceeds(Map<String, dynamic> k) => k['pct'] == null || k['effectiveLimit'] == null ? null : (k['exceedsLimit'] == true ? Verdict.fail : Verdict.pass);

String _yesNo(Verdict? v) => v == null ? '-' : (v == Verdict.fail ? 'Exceeds' : 'Within');

/// Standards, known, unknown and summary cards of a computeMultipleStd result.
class RsResults extends StatelessWidget {
  const RsResults(this.r, {super.key, required this.ownStandards});
  final Map<String, dynamic> r;
  final bool ownStandards;

  static List<Map<String, dynamic>> maps(Object? v) => [for (final x in (v as List? ?? const [])) x as Map<String, dynamic>];

  @override
  Widget build(BuildContext context) {
    final stds = [...maps(r['standards']), if (r['apiStd'] != null) r['apiStd'] as Map<String, dynamic>];
    final known = maps(r['knownImpurities']);
    final unknown = maps(r['unknownImpurities']);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Section(
        title: 'Standards',
        subtitle: 'Sample concentration ${fx(_d(r['sampleConcUgMl']), 1)} ug/mL; formulation factor ${fx(_d(r['formulationFactor']), 3)}.',
        child: ResultTable(headers: const ['Standard', 'Conc (ug/mL)', 'Mean area', 'SD', '%RSD', 'Max bracket', 'RSD ok'], rows: [
          for (final s in stds) [sx(s['name']), fx(_d(s['concUgMl']), 5), fx(_d(s['meanArea']), 1), fx(_d(s['sd']), 2), fx(_d(s['rsd']), 2), fx(_d(s['maxBktRsd']), 2), s['rsdComplies'] == null ? '-' : (s['rsdComplies'] == true ? 'Yes' : 'No')],
        ]),
      ),
      const SizedBox(height: 14),
      Section(
        title: 'Known impurities',
        child: ResultTable(headers: ['Impurity', if (ownStandards) 'Against', 'RRT', '% w/w', 'Limit', 'Status'], rows: [
          for (final k in known) [sx(k['name']), if (ownStandards) sx(k['calcAgainst']), fx(_d(k['rrt']), 2), _tag(k), fx(_d(k['effectiveLimit']), 3), _yesNo(_exceeds(k))],
        ]),
      ),
      const SizedBox(height: 14),
      Section(title: 'Unknown impurities', child: ResultTable(headers: const ['Impurity', 'RRT', '% w/w', 'Limit', 'Status'], rows: [
        for (final k in unknown) [sx(k['name']), fx(_d(k['rrt']), 2), fx(_d(k['pct']), 4), fx(_d(k['effectiveLimit']), 3), _yesNo(_exceeds(k))],
      ])),
      const SizedBox(height: 14),
      Section(title: 'Summary', children: [
        KeyValueList([
          KV('Max known', sx(r['reportedMaxKnown']), unit: r['reportedMaxKnown'] == null ? null : '%', verdict: verdictOf(r['knownStatus'] as String?)),
          KV('Max unknown', sx(r['reportedMaxUnknown']), unit: r['reportedMaxUnknown'] == null ? null : '%', verdict: verdictOf(r['unknownStatus'] as String?)),
          KV('Total impurities', sx(r['reportedTotal']), unit: r['reportedTotal'] == null ? null : '%', verdict: verdictOf(r['totalStatus'] as String?)),
        ]),
        const SizedBox(height: 10),
        StatusBanner(r['overallStatus'] as String?),
      ]),
    ]);
  }
}

/// Import (standards only): standard injections replace the API working standard's injections (up to 12).
int applyRsStandardImport(Wire wire, ImportResult r) {
  final stds = r.standards;
  if (stds.isEmpty) return 0;
  final prev = wire.list('apiStd.areas').length;
  final areas = [for (final s in stds.take(12)) areaText(s)];
  wire.put('apiStd.areas', areas.length >= prev ? areas : [...areas, ...blanks(prev - areas.length)]);
  return areas.length;
}

/// The Import button handler shared by both screens.
Future<void> runRsImport(BuildContext context, Wire wire, String name) async {
  final r = await showImportDialog(context, calculatorName: name, choices: const [ImportChoice('standards', 'Standards', 'Standard injections (peak areas) of the run.')]);
  if (r == null || !context.mounted) return;
  final before = wire.snapshot();
  toastFilled(context, applyRsStandardImport(wire, r), () => wire.restore(before));
}

/// PDF sections of a computeMultipleStd result.
List<PdfSection> rsPdfSections(Map<String, dynamic> r, {required bool ownStandards}) {
  final stds = [...RsResults.maps(r['standards']), if (r['apiStd'] != null) r['apiStd'] as Map<String, dynamic>];
  return [
    PdfSection.table('Standards', ['Standard', 'Conc (ug/mL)', 'Mean area', '%RSD', 'Max bracket %RSD', 'RSD ok'], [
      for (final s in stds) [sx(s['name']), fx(_d(s['concUgMl']), 5), fx(_d(s['meanArea']), 1), fx(_d(s['rsd']), 2), fx(_d(s['maxBktRsd']), 2), s['rsdComplies'] == null ? '-' : (s['rsdComplies'] == true ? 'Yes' : 'No')],
    ]),
    PdfSection.table('Known impurities', ['Impurity', if (ownStandards) 'Against', 'RRT', '% w/w', 'Limit', 'Exceeds'], [
      for (final k in RsResults.maps(r['knownImpurities'])) [sx(k['name']), if (ownStandards) sx(k['calcAgainst']), fx(_d(k['rrt']), 2), _tag(k), fx(_d(k['effectiveLimit']), 3), k['exceedsLimit'] == true ? 'Yes' : 'No'],
    ]),
    PdfSection.table('Unknown impurities', ['Impurity', 'RRT', '% w/w', 'Limit', 'Exceeds'], [
      for (final k in RsResults.maps(r['unknownImpurities'])) [sx(k['name']), fx(_d(k['rrt']), 2), fx(_d(k['pct']), 4), fx(_d(k['effectiveLimit']), 3), k['exceedsLimit'] == true ? 'Yes' : 'No'],
    ]),
    PdfSection.keyValue('Summary', [
      ('Max known (%)', sx(r['reportedMaxKnown'])),
      ('Max unknown (%)', sx(r['reportedMaxUnknown'])),
      ('Total impurities (%)', sx(r['reportedTotal'])),
      ('Known', sx(r['knownStatus'])),
      ('Unknown', sx(r['unknownStatus'])),
      ('Total', sx(r['totalStatus'])),
      ('Overall', sx(r['overallStatus'])),
    ]),
  ];
}
