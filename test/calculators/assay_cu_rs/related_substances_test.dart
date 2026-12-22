import 'package:flutter_test/flutter_test.dart';
import 'package:labquants/calculators/assay_cu_rs/related_substances.dart';
import 'package:labquants/calculators/assay_cu_rs/rs_parts.dart';
import 'package:labquants/calculators/assay_cu_rs/wire.dart';
import 'package:labquants/engines/rs_validation.dart';
import 'package:labquants/ui/ui.dart';

import 'pump.dart';

Map<String, dynamic> _std() => {
      'name': 'API', 'potency': '99.5', 'mwBase': '1', 'mwSalt': '1', 'wt': '12.8', 'dil1': '100', 'ml2': '1', 'dil2': '100', 'ml3': '5', 'dil3': '50', 'ml4': '', 'dil4': '',
      'areas': ['6180', '6200', '6215', '6195', '6190', '6205'], 'bktAreas': ['6185', '', ''],
    };

void main() {
  testWidgets('Example gives the engine result, Clear resets, Import offered', (t) async {
    await pumpScreen(t, const RelatedSubstances());
    expect(find.text('Import standards'), findsOneWidget);

    await tapButton(t, 'Example');
    final r = computeMultipleStd({
      'productType': 'Formulation', 'factorType': 'RRF', 'avgWt': '200', 'labelClaim': '5.0', 'rsdLimit': '5', 'sampleWt': '2500', 'sampleDil1': '50', 'sampleMl2': '', 'sampleDil2': '',
      'mainPeakRt': '8.40', 'defaultKnownLimit': '0.5', 'defaultUnknownLimit': '0.2', 'defaultTotalLimit': '1.5', 'dpKnown': '2', 'dpUnknown': '2', 'dpTotal': '2',
      'standards': [], 'apiStd': _std(),
      'knownImpurities': [
        {'stdIndex': '', 'name': 'Impurity A', 'calcAgainst': 'API Std', 'factor': '1.20', 'rt': '5.25', 'area': '33500', 'limit': '0.5'},
        {'stdIndex': '', 'name': 'Impurity B', 'calcAgainst': 'API Std', 'factor': '0.85', 'rt': '7.10', 'area': '25200', 'limit': '0.5'},
      ],
      'unknownImpurities': [
        {'name': 'Unknown 1', 'factor': '1', 'rt': '9.65', 'area': '15100', 'limit': ''},
        {'name': 'Unknown 2', 'factor': '1', 'rt': '13.20', 'area': '9200', 'limit': ''},
      ],
    });
    expect(r['ok'], true);
    expect(r['reportedTotal'], isNotNull);
    expect(find.text('${r['reportedTotal']} %'), findsOneWidget);
    expect(find.text('${r['reportedMaxKnown']} %'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.text('${r['reportedTotal']} %'), findsNothing);
  });

  test('standards import replaces the API standard injections', () {
    final wire = Wire({'apiStd': _std()});
    final r = ImportResult(kind: 'injections', injections: [
      ImportInjection(name: 'Std_1', area: 7000, role: 'standard'),
      ImportInjection(name: 'Std_2', area: 7010, role: 'standard'),
      ImportInjection(name: 'S', area: 1, role: 'sample'),
    ]);
    expect(applyRsStandardImport(wire, r), 2);
    expect(wire.list('apiStd.areas'), ['7000', '7010', '', '', '', '']);
  });
}
