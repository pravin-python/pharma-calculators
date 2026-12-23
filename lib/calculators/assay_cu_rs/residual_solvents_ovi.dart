/// Residual Solvents (OVI): solvent content in ppm from GC peak areas, per solvent against its external standard
/// (standard weighed and diluted in up to four stages, replicate and bracketing injections, sample preparations in
/// duplicate), judged against a typed limit or the ICH Q3C(R8) limit looked up by name. The maths is
/// engines/residual_solvents.dart (the original service's calculation).
library;

import 'package:flutter/material.dart';

import '../../engines/ich_q3c.dart' show q3cSolvents;
import '../../engines/residual_solvents.dart';
import '../../engines/rs_shared.dart' show complies, doesNotComply;
import '../../engines/rs_validation.dart' show overall;
import '../../ui/ui.dart';
import 'common.dart';
import 'wire.dart';
import 'wire_widgets.dart';

const _nPreps = 3;
const _nInj = 6;
const _nBkt = 3;

final _limitByName = {for (final s in q3cSolvents) s.name.toLowerCase(): s.limit};

/// The ICH Q3C limit (ppm) of a solvent typed in any case, or null when it is not in the table.
double? q3cLimit(String name) => _limitByName[name.trim().toLowerCase()];

Map<String, dynamic> _solvent(String name, Map<String, String> setup, List<String> inj, List<String> bkt, List<String> samples) => {
      'name': name,
      'weight': setup['weight'] ?? '',
      'purity': setup['purity'] ?? '',
      'dil1': setup['dil1'] ?? '',
      'ml1': setup['ml1'] ?? '',
      'dil2': setup['dil2'] ?? '',
      'ml2': setup['ml2'] ?? '',
      'dil3': setup['dil3'] ?? '',
      'ml3': setup['ml3'] ?? '',
      'dil4': setup['dil4'] ?? '',
      'spec': setup['spec'] ?? '',
      'lod': setup['lod'] ?? '',
      'loq': setup['loq'] ?? '',
      'inj': inj,
      'bkt': bkt,
      'samples': samples,
    };

Map<String, dynamic> _example() => {
      'theoWt': '500',
      'theoDil': '5',
      'prepWts': ['500.2', '501.4', '499.6'],
      'solvents': [
        _solvent('Methanol', {'weight': '100', 'purity': '99.9', 'dil1': '100', 'ml1': '5', 'dil2': '50', 'spec': '3000', 'lod': '10', 'loq': '30'},
            ['12010', '11950', '12040', '11990', '12020', '11980'], ['12000', '11960', '12030'],
            ['14400', '14380', '14420', '14410', '14390', '14370']),
        _solvent('Ethanol', {'weight': '250', 'purity': '99.5', 'dil1': '100', 'ml1': '2', 'dil2': '100', 'spec': '5000', 'lod': '10', 'loq': '30'},
            ['45120', '45300', '45010', '45200', '45150', '45090'], ['45100', '45250', '45180'],
            ['18300', '18250', '18310', '18280', '18260', '18290']),
        _solvent('Dichloromethane', {'weight': '30', 'purity': '99.0', 'dil1': '100', 'ml1': '5', 'dil2': '50', 'spec': '600', 'lod': '5', 'loq': '15'},
            ['8200', '8150', '8240', '8180', '8210', '8190'], ['8205', '8170', '8225'],
            ['1100', '1090', '1110', '1105', '1095', '1100']),
      ],
    };

Map<String, dynamic> _blankSolvent() => _solvent('', {}, blanks(_nInj), blanks(_nBkt), blanks(_nPreps * 2));

Map<String, dynamic> _empty() => {
      'theoWt': '',
      'theoDil': '',
      'prepWts': blanks(_nPreps),
      'solvents': [_blankSolvent()],
    };

/// The wire-format request of the engine for the typed text; a blank limit takes the ICH Q3C limit of the name.
Map<String, dynamic> buildRequest(Wire wire) {
  final rows = [for (final r in wire.list('solvents')) (r as Map).cast<String, dynamic>()];
  List<String> strs(dynamic l) => [for (final e in (l as List? ?? const [])) e.toString()];
  final solvents = <Map<String, dynamic>>[];
  final std = <Map<String, dynamic>>[];
  final areas = <List<dynamic>>[];
  for (final r in rows) {
    final typed = double.tryParse(r['spec'].toString().trim());
    final q3c = q3cLimit(r['name'].toString());
    solvents.add({
      for (final k in const ['weight', 'purity', 'dil1', 'ml1', 'dil2', 'ml2', 'dil3', 'ml3', 'dil4', 'lod', 'loq']) k: r[k].toString(),
      'spec': typed != null && typed > 0 ? typed : (q3c ?? 0),
    });
    std.add({'inj': strs(r['inj']), 'bkt': strs(r['bkt'])});
    final s = strs(r['samples']);
    areas.add([
      for (var p = 0; p < _nPreps; p++) [for (var k = 0; k < 2; k++) p * 2 + k < s.length ? s[p * 2 + k] : ''],
    ]);
  }
  return {
    'theoWt': wire.text('theoWt'),
    'theoDil': wire.text('theoDil'),
    'nSolvents': rows.length,
    'nPreps': _nPreps,
    'solvents': solvents,
    'stdAreas': std,
    'batches': [
      {'weights': [for (final w in wire.list('prepWts')) w.toString()], 'areas': areas},
    ],
  };
}

class ResidualSolventsOvi extends StatefulWidget {
  const ResidualSolventsOvi({super.key});

  @override
  State<ResidualSolventsOvi> createState() => _State();
}

class _State extends State<ResidualSolventsOvi> {
  late final Wire wire = Wire.blank(_example(), empty: _empty())..addListener(() => setState(() {}));

  @override
  void dispose() {
    wire.dispose();
    super.dispose();
  }

  String? _status(Map<String, dynamic> b) {
    final avg = (b['avg'] as num).toDouble();
    if (avg <= 0) return null;
    return b['oos'] == true ? doesNotComply : complies;
  }

  @override
  Widget build(BuildContext context) {
    final req = buildRequest(wire);
    final res = computeResidualSolvents(req);
    final std = (res['solvents'] as List).cast<Map<String, dynamic>>();
    final batch = (res['batches'] as List).cast<Map<String, dynamic>>().first['solvents'] as List;
    final bs = batch.cast<Map<String, dynamic>>();
    final names = [for (final r in wire.list('solvents')) (r as Map)['name'].toString().trim()];
    final statuses = [for (final b in bs) _status(b)];
    final status = overall(statuses);
    final theo = (res['theoretical'] as num).toDouble();

    return CalcScaffold(
      title: 'Residual Solvents (OVI)',
      description: 'Solvent content in ppm from GC peak areas',
      onExample: wire.loadExample,
      onClear: wire.clear,
      onExportPdf: () => _export(std, bs, names, statuses, status),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(
            title: 'Test preparation (theoretical)',
            subtitle: 'Concentration = weight / dilution x 1000. ppm = sample area / mean standard area x standard conc. x dilution / sample weight',
            children: [
              FieldWrap([
                WField(wire, 'theoWt', 'Sample weight', unit: 'mg'),
                WField(wire, 'theoDil', 'Diluted to', unit: 'mL'),
                for (var p = 0; p < _nPreps; p++) WField(wire, 'prepWts.$p', 'Prep ${p + 1} weight', unit: 'mg'),
              ]),
              const SizedBox(height: 8),
              Text('Theoretical concentration: ${theo == 0 ? '-' : '${fx(theo, 2)} ppm'}'),
            ]),
        const SizedBox(height: 14),
        Section(
          title: 'Solvents and standard preparation',
          subtitle: 'Type the solvent name as in ICH Q3C to use its limit when Spec is blank. Stage 2 takes Aliquot 1 into Flask 2, and so on.',
          child: WTable(wire, 'solvents', const [
            WColumn('name', 'Solvent', flex: 3, numeric: false),
            WColumn('weight', 'Weight (mg)', flex: 2),
            WColumn('purity', 'Purity (%)', flex: 2),
            WColumn('dil1', 'Flask 1 (mL)', flex: 2),
            WColumn('ml1', 'Aliquot 1 (mL)', flex: 2),
            WColumn('dil2', 'Flask 2 (mL)', flex: 2),
            WColumn('ml2', 'Aliquot 2 (mL)', flex: 2),
            WColumn('dil3', 'Flask 3 (mL)', flex: 2),
            WColumn('ml3', 'Aliquot 3 (mL)', flex: 2),
            WColumn('dil4', 'Flask 4 (mL)', flex: 2),
            WColumn('spec', 'Spec (ppm)', flex: 2),
            WColumn('lod', 'LOD (ppm)', flex: 2),
            WColumn('loq', 'LOQ (ppm)', flex: 2),
          ], addLabel: 'Add solvent'),
        ),
        for (var i = 0; i < wire.list('solvents').length; i++) ...[
          const SizedBox(height: 14),
          Section(title: 'Solvent ${i + 1}: ${names[i].isEmpty ? 'not set' : names[i]}', children: [
            WCells(wire, 'solvents.$i.inj', 'Std inj'),
            const SizedBox(height: 8),
            WCells(wire, 'solvents.$i.bkt', 'Bracketing'),
            const SizedBox(height: 8),
            WCells(wire, 'solvents.$i.samples', 'Sample area (prep x set)'),
          ]),
        ],
      ]),
      result: Section(title: 'Results', children: [
        for (var i = 0; i < bs.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: StatTile(
              label: names[i].isEmpty ? 'Solvent ${i + 1}' : names[i],
              value: (bs[i]['shown'] as String).isEmpty ? '-' : bs[i]['shown'] as String,
              unit: 'ppm',
              verdict: verdictOf(statuses[i]),
            ),
          ),
        ResultTable(headers: const ['Solvent', 'Std conc (ug/mL)', 'Std mean', 'Std %RSD', 'Spec (ppm)', 'Avg set 1 (ppm)', 'Avg preps (ppm)'], rows: [
          for (var i = 0; i < bs.length; i++)
            [
              sx(names[i]),
              fx((std[i]['stdConc'] as num).toDouble(), 4),
              fx((std[i]['mean'] as num).toDouble(), 1),
              fx((std[i]['rsd'] as num).toDouble(), 2),
              fx(_spec(req, i), 0, '-'),
              sx(bs[i]['shown']),
              fx((bs[i]['avgPrep'] as num).toDouble() > 0 ? (bs[i]['avgPrep'] as num).toDouble() : null, 2),
            ],
        ]),
        for (var i = 0; i < bs.length; i++)
          for (var k = 0; k < (std[i]['bktRsd'] as List).length; k++)
            if (((std[i]['bktRsd'] as List)[k] as num) > 10)
              Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: InfoBanner('${names[i].isEmpty ? 'Solvent ${i + 1}' : names[i]}: bracketing standard ${k + 1} %RSD ${fx((std[i]['bktRsd'] as List)[k] as num, 2)} exceeds 10 %.', kind: BannerKind.warning)),
        const SizedBox(height: 10),
        StatusBanner(status),
      ]),
    );
  }

  double? _spec(Map<String, dynamic> req, int i) {
    final s = ((req['solvents'] as List)[i] as Map)['spec'];
    final d = s is num ? s.toDouble() : double.tryParse('$s');
    return d != null && d > 0 ? d : null;
  }

  Future<void> _export(List<Map<String, dynamic>> std, List<Map<String, dynamic>> bs, List<String> names, List<String?> statuses, String? status) async {
    if (!bs.any((b) => (b['avg'] as num) > 0)) {
      showToast(context, 'Enter sample and standard data first.');
      return;
    }
    final req = buildRequest(wire);
    await exportPdf(context, title: 'Residual Solvents (OVI) Report', sections: [
      PdfSection.keyValue('Test preparation', [
        ('Sample weight (mg)', sx(wire.text('theoWt'))),
        ('Diluted to (mL)', sx(wire.text('theoDil'))),
        for (var p = 0; p < _nPreps; p++) ('Prep ${p + 1} weight (mg)', sx(wire.text('prepWts.$p'))),
      ]),
      PdfSection.table('Solvents', ['Solvent', 'Std conc (ug/mL)', 'Std mean area', 'Std %RSD', 'Spec (ppm)', 'Result (ppm)', 'Result'], [
        for (var i = 0; i < bs.length; i++)
          [
            sx(names[i]),
            fx((std[i]['stdConc'] as num).toDouble(), 4),
            fx((std[i]['mean'] as num).toDouble(), 1),
            fx((std[i]['rsd'] as num).toDouble(), 2),
            fx(_spec(req, i), 0),
            sx(bs[i]['shown']),
            statuses[i] == null ? '-' : (statuses[i] == complies ? 'Complies' : 'Does not comply'),
          ],
      ]),
      PdfSection.text('Overall', sx(status)),
    ]);
  }
}
