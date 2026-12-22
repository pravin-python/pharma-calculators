/// Multiple Standards - Related Substances: related substances calculated against up to 15 individual impurity
/// standards plus the API working standard (RRF / CF), with %RSD checks of every standard, per-impurity limits and
/// NMT compliance (engine: computeMultipleStd).
library;

import 'package:flutter/material.dart';

import '../../engines/rs_validation.dart';
import '../../ui/ui.dart';
import 'common.dart';
import 'rs_parts.dart';
import 'std_prep.dart';
import 'wire.dart';

const _maxStandards = 15;

Map<String, dynamic> _block(String name, String potency, String wt, List<String> areas, String bkt) => {
      'name': name, 'potency': potency, 'mwBase': '1', 'mwSalt': '1', 'wt': wt, 'dil1': '100', 'ml2': '1', 'dil2': '100', 'ml3': '5', 'dil3': '50', 'ml4': '', 'dil4': '',
      'areas': areas, 'bktAreas': [bkt, '', ''],
    };

Map<String, dynamic> _example() => {
      'productType': 'Formulation', 'factorType': 'RRF', 'avgWt': '200', 'labelClaim': '5.0', 'rsdLimit': '5',
      'sampleWt': '2500', 'sampleDil1': '50', 'sampleMl2': '', 'sampleDil2': '', 'mainPeakRt': '8.40',
      'defaultKnownLimit': '0.5', 'defaultUnknownLimit': '0.2', 'defaultTotalLimit': '1.5', 'dpKnown': '2', 'dpUnknown': '2', 'dpTotal': '2',
      'standards': [
        _block('Impurity A', '98.5', '12.5', ['5910', '5890', '5905', '5920', '5915', '5900'], '5895'),
        _block('Impurity B', '97.8', '12.6', ['7080', '7110', '7075', '7095', '7120', '7065'], '7090'),
      ],
      'apiStd': _block('API Working Std', '99.5', '12.8', ['6180', '6200', '6215', '6195', '6190', '6205'], '6185'),
      'knownImpurities': [
        {'stdIndex': '0', 'name': 'Impurity A', 'calcAgainst': 'Own Std', 'factor': '1', 'rt': '5.25', 'area': '33500', 'limit': '0.5'},
        {'stdIndex': '1', 'name': 'Impurity B', 'calcAgainst': 'Own Std', 'factor': '1', 'rt': '7.10', 'area': '25200', 'limit': '0.5'},
      ],
      'unknownImpurities': [
        {'name': 'Unknown 1', 'factor': '1', 'rt': '9.65', 'area': '15100', 'limit': ''},
        {'name': 'Unknown 2', 'factor': '1', 'rt': '13.20', 'area': '9200', 'limit': ''},
      ],
    };

class MultipleStandardsRelatedSubstances extends StatefulWidget {
  const MultipleStandardsRelatedSubstances({super.key});

  @override
  State<MultipleStandardsRelatedSubstances> createState() => _State();
}

class _State extends State<MultipleStandardsRelatedSubstances> {
  late final Wire wire = Wire.blank(_example(), keep: rsKeep)..addListener(() => setState(() {}));

  @override
  void dispose() {
    wire.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = computeMultipleStd(wire.data);
    final n = wire.list('standards').length;
    return CalcScaffold(
      title: 'Multiple Standards - Related Substances',
      description: 'Related substances using up to 15 individual impurity standards plus API std (RRF/CF) & NMT compliance',
      onExample: wire.loadExample,
      onClear: wire.clear,
      onImport: () => runRsImport(context, wire, 'Multiple Standards - Related Substances'),
      importLabel: 'Import standards',
      onExportPdf: () => exportPdf(context, title: 'Multiple Standards - Related Substances Report', sections: rsPdfSections(r, ownStandards: true)),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        RsSettingsSection(wire),
        const SizedBox(height: 14),
        RsSamplePrepSection(wire),
        for (var i = 0; i < n; i++) ...[const SizedBox(height: 14), StdPrepSection(wire, prefix: 'standards.$i.', keys: StdKeys.block, title: 'Impurity standard ${i + 1}', name: true)],
        RowButtons(
          addLabel: 'Add impurity standard',
          onAdd: n >= _maxStandards ? () {} : () => wire.addRow('standards', keepKeys: const {'mwBase', 'mwSalt'}),
          onRemove: n > 1 ? () => wire.removeLastRow('standards') : null,
          removeLabel: 'Remove last standard',
        ),
        const SizedBox(height: 6),
        StdPrepSection(wire, prefix: 'apiStd.', keys: StdKeys.block, title: 'API working standard', name: true),
        const SizedBox(height: 14),
        RsImpurityTables(wire, ownStandards: true),
      ]),
      result: RsResults(r, ownStandards: true),
    );
  }
}
