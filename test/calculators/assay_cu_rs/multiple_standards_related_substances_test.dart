import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/assay_cu_rs/multiple_standards_related_substances.dart';
import 'package:pharma_calculators/engines/rs_validation.dart';

import 'pump.dart';

Map<String, dynamic> _blk(String name, String potency, String wt, List<String> areas, String bkt) => {
      'name': name, 'potency': potency, 'mwBase': '1', 'mwSalt': '1', 'wt': wt, 'dil1': '100', 'ml2': '1', 'dil2': '100', 'ml3': '5', 'dil3': '50', 'ml4': '', 'dil4': '',
      'areas': areas, 'bktAreas': [bkt, '', ''],
    };

void main() {
  testWidgets('Example gives the engine result, Clear resets', (t) async {
    await pumpScreen(t, const MultipleStandardsRelatedSubstances());
    await tapButton(t, 'Example');
    final r = computeMultipleStd({
      'productType': 'Formulation', 'factorType': 'RRF', 'avgWt': '200', 'labelClaim': '5.0', 'rsdLimit': '5', 'sampleWt': '2500', 'sampleDil1': '50', 'sampleMl2': '', 'sampleDil2': '',
      'mainPeakRt': '8.40', 'defaultKnownLimit': '0.5', 'defaultUnknownLimit': '0.2', 'defaultTotalLimit': '1.5', 'dpKnown': '2', 'dpUnknown': '2', 'dpTotal': '2',
      'standards': [
        _blk('Impurity A', '98.5', '12.5', ['5910', '5890', '5905', '5920', '5915', '5900'], '5895'),
        _blk('Impurity B', '97.8', '12.6', ['7080', '7110', '7075', '7095', '7120', '7065'], '7090'),
      ],
      'apiStd': _blk('API Working Std', '99.5', '12.8', ['6180', '6200', '6215', '6195', '6190', '6205'], '6185'),
      'knownImpurities': [
        {'stdIndex': '0', 'name': 'Impurity A', 'calcAgainst': 'Own Std', 'factor': '1', 'rt': '5.25', 'area': '33500', 'limit': '0.5'},
        {'stdIndex': '1', 'name': 'Impurity B', 'calcAgainst': 'Own Std', 'factor': '1', 'rt': '7.10', 'area': '25200', 'limit': '0.5'},
      ],
      'unknownImpurities': [
        {'name': 'Unknown 1', 'factor': '1', 'rt': '9.65', 'area': '15100', 'limit': ''},
        {'name': 'Unknown 2', 'factor': '1', 'rt': '13.20', 'area': '9200', 'limit': ''},
      ],
    });
    expect(r['reportedTotal'], isNotNull);
    expect(find.text('${r['reportedTotal']} %'), findsOneWidget);
    expect(find.textContaining(r['overallStatus'] == 'Complies' ? 'Complies.' : 'Does not comply.'), findsOneWidget);

    await tapButton(t, 'Clear');
    expect(find.text('${r['reportedTotal']} %'), findsNothing);
  });
}
