/// Related Substances: known and unknown impurities from peak areas, against one API working standard with RRF / CF
/// correction, per-impurity limits and NMT compliance (engine: computeMultipleStd without impurity standards).
/// Import fills the standard injections.
library;

import 'package:flutter/material.dart';

import '../../engines/rs_validation.dart';
import '../../ui/ui.dart';
import 'rs_parts.dart';
import 'std_prep.dart';
import 'wire.dart';

Map<String, dynamic> _api(String potency, String wt, List<String> areas, String bkt) => {
      'name': 'API Working Std', 'potency': potency, 'mwBase': '1', 'mwSalt': '1', 'wt': wt, 'dil1': '100', 'ml2': '1', 'dil2': '100', 'ml3': '5', 'dil3': '50', 'ml4': '', 'dil4': '',
      'areas': areas, 'bktAreas': [bkt, '', ''],
    };

Map<String, dynamic> _form({required Map<String, dynamic> api, required List<Map<String, dynamic>> known, required List<Map<String, dynamic>> unknown, bool filled = true}) => {
      'productType': 'Formulation', 'factorType': 'RRF', 'avgWt': filled ? '200' : '', 'labelClaim': filled ? '5.0' : '', 'rsdLimit': '5',
      'sampleWt': filled ? '2500' : '', 'sampleDil1': filled ? '50' : '', 'sampleMl2': '', 'sampleDil2': '', 'mainPeakRt': '8.40',
      'defaultKnownLimit': '0.5', 'defaultUnknownLimit': '0.2', 'defaultTotalLimit': '1.5', 'dpKnown': '2', 'dpUnknown': '2', 'dpTotal': '2',
      'standards': <Map<String, dynamic>>[], 'apiStd': api, 'knownImpurities': known, 'unknownImpurities': unknown,
    };

Map<String, dynamic> _known(String name, String factor, String rt, String area, String limit) =>
    {'stdIndex': '', 'name': name, 'calcAgainst': 'API Std', 'factor': factor, 'rt': rt, 'area': area, 'limit': limit};

Map<String, dynamic> _unknown(String name, String rt, String area) => {'name': name, 'factor': '1', 'rt': rt, 'area': area, 'limit': ''};

Map<String, dynamic> _example() => _form(
      api: _api('99.5', '12.8', ['6180', '6200', '6215', '6195', '6190', '6205'], '6185'),
      known: [_known('Impurity A', '1.20', '5.25', '33500', '0.5'), _known('Impurity B', '0.85', '7.10', '25200', '0.5')],
      unknown: [_unknown('Unknown 1', '9.65', '15100'), _unknown('Unknown 2', '13.20', '9200')],
    );

Map<String, dynamic> _empty() => _form(
      api: _api('', '', ['', '', '', '', '', ''], ''),
      known: [_known('', '1', '', '', '')],
      unknown: [_unknown('', '', '')],
      filled: false,
    );

class RelatedSubstances extends StatefulWidget {
  const RelatedSubstances({super.key});

  @override
  State<RelatedSubstances> createState() => _State();
}

class _State extends State<RelatedSubstances> {
  late final Wire wire = Wire.blank(_example(), keep: rsKeep, empty: _empty())..addListener(() => setState(() {}));

  @override
  void dispose() {
    wire.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = computeMultipleStd(wire.data);
    return CalcScaffold(
      title: 'Related Substances',
      description: 'Known and unknown impurities from peak areas, RRF and limits',
      onExample: wire.loadExample,
      onClear: wire.clear,
      onImport: () => runRsImport(context, wire, 'Related Substances'),
      importLabel: 'Import standards',
      onExportPdf: () => exportPdf(context, title: 'Related Substances Report', sections: rsPdfSections(r, ownStandards: false)),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        RsSettingsSection(wire),
        const SizedBox(height: 14),
        RsSamplePrepSection(wire),
        const SizedBox(height: 14),
        StdPrepSection(wire, prefix: 'apiStd.', keys: StdKeys.block, title: 'API working standard', name: true),
        const SizedBox(height: 14),
        RsImpurityTables(wire, ownStandards: false),
      ]),
      result: RsResults(r, ownStandards: false),
    );
  }
}
