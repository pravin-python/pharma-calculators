/// Residual Solvents (OVI): solvent content in ppm from GC peak areas, per solvent against its external standard
/// (replicate areas, %RSD check), judged against a typed limit or the ICH Q3C(R8) limit looked up by name
/// (see ovi_calc.dart).
library;

import 'package:flutter/material.dart';

import '../../engines/rs_shared.dart' show complies;
import '../../ui/ui.dart';
import 'common.dart';
import 'ovi_calc.dart';
import 'wire.dart';
import 'wire_widgets.dart';

const _keep = {'rsdLimit'};

Map<String, String> _row(String solvent, String conc, List<String> a, String sample, [String limit = '']) =>
    {'solvent': solvent, 'stdConc': conc, 'a1': a[0], 'a2': a[1], 'a3': a[2], 'sampleArea': sample, 'limit': limit};

Map<String, dynamic> _example() => {
      'sampleWt': '500',
      'dilution': '5',
      'rsdLimit': '10',
      'rows': [
        _row('Methanol', '30', ['12010', '11950', '12040'], '14400'),
        _row('Ethanol', '250', ['45120', '45300', '45010'], '1830'),
        _row('Dichloromethane', '30', ['8200', '8150', '8240'], '1100'),
      ],
    };

Map<String, dynamic> _empty() => {
      'sampleWt': '',
      'dilution': '',
      'rsdLimit': '10',
      'rows': [_row('', '', ['', '', ''], '')],
    };

class ResidualSolventsOvi extends StatefulWidget {
  const ResidualSolventsOvi({super.key});

  @override
  State<ResidualSolventsOvi> createState() => _State();
}

class _State extends State<ResidualSolventsOvi> {
  late final Wire wire = Wire.blank(_example(), keep: _keep, empty: _empty())..addListener(() => setState(() {}));

  @override
  void dispose() {
    wire.dispose();
    super.dispose();
  }

  OviResult get _result => computeOvi(
        sampleWt: wire.text('sampleWt'),
        dilution: wire.text('dilution'),
        rsdLimit: wire.text('rsdLimit'),
        rows: [for (final r in wire.list('rows')) {for (final e in (r as Map).entries) e.key as String: e.value.toString()}],
      );

  @override
  Widget build(BuildContext context) {
    final res = _result;
    return CalcScaffold(
      title: 'Residual Solvents (OVI)',
      description: 'Solvent content in ppm from GC peak areas',
      onExample: wire.loadExample,
      onClear: wire.clear,
      onExportPdf: () => _export(res),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(title: 'Sample', subtitle: 'ppm = (sample area / mean standard area) x standard conc. x diluted volume / sample weight (g)', children: [
          FieldWrap([
            WField(wire, 'sampleWt', 'Sample weight', unit: 'mg'),
            WField(wire, 'dilution', 'Sample diluted to', unit: 'mL'),
            WField(wire, 'rsdLimit', 'Standard %RSD limit', unit: '%'),
          ]),
        ]),
        const SizedBox(height: 14),
        Section(
          title: 'Solvents',
          subtitle: 'Type the solvent name as in ICH Q3C to use its limit; a typed limit overrides it.',
          child: WTable(wire, 'rows', const [
            WColumn('solvent', 'Solvent', flex: 3, numeric: false),
            WColumn('stdConc', 'Std conc (ug/mL)', flex: 2),
            WColumn('a1', 'Std area 1', flex: 2),
            WColumn('a2', 'Std area 2', flex: 2),
            WColumn('a3', 'Std area 3', flex: 2),
            WColumn('sampleArea', 'Sample area', flex: 2),
            WColumn('limit', 'Limit (ppm)', flex: 2),
          ], addLabel: 'Add solvent'),
        ),
      ]),
      result: Section(title: 'Results', children: [
        for (final r in res.rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: StatTile(
              label: r.name.isEmpty ? 'Solvent' : r.name,
              value: fx(r.ppm, 1),
              unit: 'ppm',
              verdict: verdictOf(r.status),
            ),
          ),
        ResultTable(headers: const ['Solvent', 'Std mean', 'Std %RSD', 'Limit (ppm)', 'Source'], rows: [
          for (final r in res.rows) [sx(r.name), fx(r.stdMean, 1), fx(r.stdRsd, 2), fx(r.limit, 0), r.limit == null ? '-' : (r.limitFromQ3c ? 'ICH Q3C' : 'typed')],
        ]),
        for (final r in res.rows)
          if (r.rsdOk == false) Padding(padding: const EdgeInsets.only(top: 8), child: InfoBanner('${r.name}: standard %RSD ${fx(r.stdRsd, 2)} exceeds ${wire.text('rsdLimit')} %.', kind: BannerKind.warning)),
        const SizedBox(height: 10),
        StatusBanner(res.overallStatus),
      ]),
    );
  }

  Future<void> _export(OviResult res) async {
    if (!res.rows.any((r) => r.ppm != null)) {
      showToast(context, 'Enter sample and standard data first.');
      return;
    }
    await exportPdf(context, title: 'Residual Solvents (OVI) Report', sections: [
      PdfSection.keyValue('Sample', [('Sample weight (mg)', sx(wire.text('sampleWt'))), ('Diluted to (mL)', sx(wire.text('dilution'))), ('Standard %RSD limit (%)', sx(wire.text('rsdLimit')))]),
      PdfSection.table('Solvents', ['Solvent', 'Std conc (ug/mL)', 'Std mean area', 'Std %RSD', 'Sample area', 'ppm', 'Limit (ppm)', 'Result'], [
        for (var i = 0; i < res.rows.length; i++)
          [
            sx(res.rows[i].name),
            sx(wire.text('rows.$i.stdConc')),
            fx(res.rows[i].stdMean, 1),
            fx(res.rows[i].stdRsd, 2),
            sx(wire.text('rows.$i.sampleArea')),
            fx(res.rows[i].ppm, 1),
            fx(res.rows[i].limit, 0),
            res.rows[i].status == null ? '-' : (res.rows[i].status == complies ? 'Complies' : 'Does not comply'),
          ],
      ]),
      PdfSection.text('Overall', sx(res.overallStatus)),
    ]);
  }
}
