/// Sample data of the "Example" buttons (the requests LabQuants itself shows) and the blank forms of "Clear".
/// Everything is typed text, as on the screens.
library;

List<String> _blanks(int n) => List<String>.filled(n, '');

Map<String, dynamic> _std({
  required String potency,
  required String wt,
  required String dil1,
  String ml2 = '',
  String dil2 = '',
  String ml3 = '',
  String dil3 = '',
  required List<String> areas,
  required List<String> bkt,
}) =>
    {
      'potency': potency,
      'mwBase': '1',
      'mwSalt': '1',
      'stdWt': wt,
      'stdDil1': dil1,
      'stdMl2': ml2,
      'stdDil2': dil2,
      'stdMl3': ml3,
      'stdDil3': dil3,
      'stdMl4': '',
      'stdDil4': '',
      'stdAreas': areas,
      'bktAreas': bkt,
    };

Map<String, dynamic> _blankStd() => _std(potency: '', wt: '', dil1: '', areas: _blanks(6), bkt: _blanks(2));

// -- recovery in dissolution --------------------------------------------------------------------------------------

Map<String, dynamic> _set(String key, String a, String area1, String area2) => {key: a, 'area1': area1, 'area2': area2};

Map<String, dynamic> _level(String label, String key, List<List<String>> rows, [String? stockNo]) => {
      'label': label,
      'stockNo': ?stockNo,
      'sets': [for (final r in rows) _set(key, r[0], r[1], r[2])],
    };

Map<String, dynamic> _stock(String wt, String dil1) => {'wt': wt, 'dil1': dil1, 'ml2': '', 'dil2': ''};

Map<String, dynamic> _dissolutionForm({
  required bool liquid,
  required Map<String, dynamic> std,
  required String labelClaim,
  required String mediaVol,
  required String spikePotency,
  required List<Map<String, dynamic>> stocks,
  required List<Map<String, dynamic>> levels,
  required String nlt,
  required String nmt,
  required String rsdNmt,
}) =>
    {
      ...std,
      'labelClaim': labelClaim,
      'mediaVol': mediaVol,
      'sampleMl2': '',
      'sampleDil2': '',
      'spikePotency': spikePotency,
      'spikeMwBase': '1',
      'spikeMwSalt': '1',
      if (liquid) 'stocks': stocks,
      'levels': levels,
      'recNlt': nlt,
      'recNmt': nmt,
      'rsdNmt': rsdNmt,
      'dpMean': '1',
      'dpRsd': '2',
    };

/// Dissolution recovery, solid spike (three levels of API added to the vessels).
Map<String, dynamic> dissolutionSolidExample() => _dissolutionForm(
      liquid: false,
      std: _std(
        potency: '99.6',
        wt: '27.81',
        dil1: '100',
        ml2: '1',
        dil2: '100',
        areas: ['844825', '845405', '844218', '846730', '844421', '845904'],
        bkt: ['849173', '846930'],
      ),
      labelClaim: '2.5',
      mediaVol: '900',
      spikePotency: '99.6',
      stocks: const [],
      levels: [
        _level('50 %', 'apiAdded', [['1.246', '415528', '415943'], ['1.245', '418556', '418975'], ['1.250', '423612', '424036']]),
        _level('100 %', 'apiAdded', [['2.496', '841657', '842498'], ['2.499', '849416', '850266'], ['2.494', '835931', '836767']]),
        _level('150 %', 'apiAdded', [['3.737', '1276522', '1277799'], ['3.757', '1261796', '1263058'], ['3.741', '1263999', '1265263']]),
      ],
      nlt: '95.0',
      nmt: '105.0',
      rsdNmt: '5.0',
    );

/// Dissolution recovery, liquid spike (three levels of a stock solution added to the vessels).
Map<String, dynamic> dissolutionLiquidExample() => _dissolutionForm(
      liquid: true,
      std: _std(
        potency: '99.6',
        wt: '27.81',
        dil1: '100',
        ml2: '1',
        dil2: '100',
        areas: ['842991', '842733', '844188', '843796', '845741', '847491'],
        bkt: ['847469', '844114'],
      ),
      labelClaim: '2.5',
      mediaVol: '900',
      spikePotency: '99.6',
      stocks: [_stock('25.04', '50'), _stock('', ''), _stock('37.55', '50')],
      levels: [
        _level('50 %', 'mlSpiked', [['2.5', '418419', '418838'], ['2.5', '423486', '423910'], ['2.5', '420953', '421374']], '1'),
        _level('100 %', 'mlSpiked', [['5', '846128', '846974'], ['5', '840217', '841057'], ['5', '849506', '850355']], '1'),
        _level('150 %', 'mlSpiked', [['5', '1263789', '1265052'], ['5', '1277718', '1278996'], ['5', '1267587', '1268855']], '3'),
      ],
      nlt: '95.0',
      nmt: '105.0',
      rsdNmt: '5.0',
    );

/// Cleared dissolution recovery form: every entry empty, the salt factors and decimals at their defaults.
Map<String, dynamic> dissolutionBlank({required bool liquid}) {
  List<Map<String, dynamic>> levels(String key) => [
        for (final l in ['50 %', '100 %', '150 %'])
          _level(l, key, [_blanks(3), _blanks(3), _blanks(3)], liquid ? '1' : null),
      ];
  return _dissolutionForm(
    liquid: liquid,
    std: _blankStd(),
    labelClaim: '',
    mediaVol: '',
    spikePotency: '',
    stocks: [for (var i = 0; i < 3; i++) _stock('', '')],
    levels: levels(liquid ? 'mlSpiked' : 'apiAdded'),
    nlt: '',
    nmt: '',
    rsdNmt: '',
  );
}

// -- swab recovery -------------------------------------------------------------------------------------------------

Map<String, dynamic> _swabStock(String wt, String dil1, String ml2, String dil2) => {'wt': wt, 'dil1': dil1, 'ml2': ml2, 'dil2': dil2, 'ml3': '', 'dil3': ''};

Map<String, dynamic> _plate(int n, List<String> areas) => {'label': 'Plate $n', 'stockNo': '1', 'mlSpiked': '0.5', 'extractionVolMl': '10', 'areas': areas};

/// Swab recovery: six spiked plates read against the swab standard.
Map<String, dynamic> swabExample() => {
      ..._std(
        potency: '99.5',
        wt: '25.0',
        dil1: '100',
        ml2: '1',
        dil2: '100',
        ml3: '5',
        dil3: '50',
        areas: ['841500', '841100', '840700', '840100', '843800', '844200'],
        bkt: ['842500', '843000'],
      ),
      'spikePotency': '99.5',
      'spikeMwBase': '1',
      'spikeMwSalt': '1',
      'stocks': [_swabStock('25.0', '100', '1', '10'), _swabStock('', '', '', ''), _swabStock('', '', '', '')],
      'samples': [
        _plate(1, ['3882000', '3891000']),
        _plate(2, ['3915000', '3920000']),
        _plate(3, ['3945000', '3950000']),
        _plate(4, ['3905000', '3912000']),
        _plate(5, ['3890000', '3898000']),
        _plate(6, ['3960000', '3954000']),
      ],
      'recNlt': '80',
      'recNmt': '120',
      'rsdNmt': '10',
      'dpMean': '1',
      'dpRsd': '2',
    };

/// Cleared swab recovery form (limits, decimals, salt factors and plate labels stay).
Map<String, dynamic> swabBlank() => {
      ..._blankStd(),
      'spikePotency': '',
      'spikeMwBase': '1',
      'spikeMwSalt': '1',
      'stocks': [for (var i = 0; i < 3; i++) _swabStock('', '', '', '')],
      'samples': [
        for (var i = 1; i <= 6; i++) {'label': 'Plate $i', 'stockNo': '1', 'mlSpiked': '', 'extractionVolMl': '', 'areas': _blanks(2)},
      ],
      'recNlt': '80',
      'recNmt': '120',
      'rsdNmt': '10',
      'dpMean': '1',
      'dpRsd': '2',
    };

// -- filter compatibility ------------------------------------------------------------------------------------------

List<Map<String, dynamic>> _filters() => [
      {'name': 'PVDF 0.45 µm', 'discardMl': '2'},
      {'name': 'Nylon 0.45 µm', 'discardMl': '2'},
      {'name': 'PTFE 0.45 µm', 'discardMl': '5'},
    ];

Map<String, dynamic> _vessel(String cent, List<String> filters) => {'centArea': cent, 'filterAreas': filters};

/// Filter compatibility, dissolution: six vessels across the centrifuged reference and three filters.
Map<String, dynamic> filterDissolutionExample() => {
      'labelClaim': '2.5',
      ..._std(
        potency: '99.6',
        wt: '25.12',
        dil1: '100',
        ml2: '5',
        dil2: '50',
        areas: ['1250193', '1252278', '1255904', '1252069', '1253947', '1250952'],
        bkt: ['1257926', '1255256'],
      ),
      'mediaVol': '900',
      'sampleMl2': '5',
      'sampleDil2': '10',
      'diffMode': 'relative',
      'filters': _filters(),
      'samples': [
        _vessel('66380', ['66375', '64525', '66423']),
        _vessel('66865', ['66845', '65057', '67168']),
        _vessel('66602', ['66321', '64810', '66561']),
        _vessel('67467', ['67266', '65333', '67522']),
        _vessel('66744', ['66686', '65093', '66824']),
        _vessel('67283', ['67084', '65437', '67567']),
      ],
      'meanDiffLimit': '2.0',
      'indDiffLimit': '',
      'dpDiff': '2',
    };

Map<String, dynamic> _impurity(String name, String rrt, String rf, String cent, List<String> filters) =>
    {'name': name, 'rrt': rrt, 'rf': rf, 'loqPct': '0.02', 'centArea': cent, 'filterAreas': filters};

/// Filter compatibility, related substances: impurity areas of the centrifuged sample and three filters.
Map<String, dynamic> filterRsExample() => {
      'productType': 'API',
      'avgWt': '',
      'labelClaim': '',
      ..._std(
        potency: '99.6',
        wt: '25.12',
        dil1: '100',
        ml2: '1',
        dil2: '100',
        areas: ['6209', '6203', '6179', '6193', '6211', '6196'],
        bkt: ['6171', '6222'],
      ),
      'sampleWt': '50.2',
      'sampleDil1': '50',
      'sampleMl2': '',
      'sampleDil2': '',
      'factorType': 'RRF',
      'filters': _filters(),
      'impurities': [
        _impurity('Impurity A', '0.63', '1.12', '3064', ['3092', '2639', '3031']),
        _impurity('Impurity B', '0.84', '0.94', '1865', ['1845', '1810', '1884']),
        _impurity('Impurity C', '1.41', '1', '1155', ['1158', '1132', '1154']),
        _impurity('Unknown 1', '1.15', '1', '843.9561', ['844.4002', '862.1677', '836.8490']),
        _impurity('Unknown 2', '1.58', '1', '510.8155', ['499.2667', '510.8155', '517.0341']),
        _impurity('Unknown 3', '1.92', '1', '', ['', '1332', '']),
      ],
      'impDiffLimit': '0.05',
      'totalDiffLimit': '0.10',
      'dpDiff': '3',
    };
