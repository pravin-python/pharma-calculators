/// Example inputs of the related-substances validation calculators: the requests LabQuants shows in its own
/// "Example" button, kept verbatim (everything is typed text, as on the screens).
library;

import 'dart:convert';

/// A fresh deep copy of the methodPrecision example.
Map<String, dynamic> methodPrecisionExample() => jsonDecode(_methodPrecision) as Map<String, dynamic>;

const _methodPrecision = r'''{
  "productType": "Formulation",
  "avgWt": "200",
  "labelClaim": "10",
  "potency": "99.5",
  "mwBase": "1",
  "mwSalt": "1",
  "stdWt": "25.0",
  "stdDil1": "50",
  "stdMl2": "1",
  "stdDil2": "100",
  "stdMl3": "5",
  "stdDil3": "50",
  "stdMl4": "",
  "stdDil4": "",
  "stdAreas": ["6230","6225","6242","6236","6250","6260"],
  "bktAreas": ["6255","6240","",""],
  "preparations": [{"sampleWt":"2501","sampleDil1":"50","sampleMl2":"","sampleDil2":"","rt":"8.42"},{"sampleWt":"2498","sampleDil1":"50","sampleMl2":"","sampleDil2":"","rt":"8.43"},{"sampleWt":"2505","sampleDil1":"50","sampleMl2":"","sampleDil2":"","rt":"8.41"},{"sampleWt":"2499","sampleDil1":"50","sampleMl2":"","sampleDil2":"","rt":"8.40"},{"sampleWt":"2502","sampleDil1":"50","sampleMl2":"","sampleDil2":"","rt":"8.44"},{"sampleWt":"2495","sampleDil1":"50","sampleMl2":"","sampleDil2":"","rt":"8.41"}],
  "factorType": "RRF",
  "impurities": [{"srNo":"K1","category":"known","name":"Impurity A","rrt":"0.63","rf":"1","loqPct":"0.02","areas":["15800","15650","15870","15600","15580","15620"]},{"srNo":"K2","category":"known","name":"Impurity B","rrt":"0.84","rf":"1","loqPct":"0.02","areas":["10510","10490","10200","10505","10530","10390"]},{"srNo":"U1","category":"unknown","name":"Unknown 1","rrt":"1.15","rf":"1","loqPct":"0.02","areas":["7480","7510","7420","7490","7440","7150"]},{"srNo":"U2","category":"unknown","name":"Unknown 2","rrt":"1.58","rf":"1","loqPct":"0.02","areas":["4670","4730","4750","4765","4750","4600"]}],
  "criteriaLevelPct": "0.20",
  "diffLimit": "0.03",
  "impRsdLimit": "10",
  "totalRsdLimit": "15",
  "dpTotalMean": "2",
  "dpTotalRsd": "1",
  "dpMaxDiff": "3",
  "dpMaxRsd": "1"
}''';

/// A fresh deep copy of the recovery example.
Map<String, dynamic> recoveryExample() => jsonDecode(_recovery) as Map<String, dynamic>;

const _recovery = r'''{
  "productType": "Formulation",
  "avgWt": "200",
  "labelClaim": "10",
  "potency": "99.5",
  "mwBase": "1",
  "mwSalt": "1",
  "stdWt": "25.0",
  "stdDil1": "50",
  "stdMl2": "1",
  "stdDil2": "100",
  "stdMl3": "5",
  "stdDil3": "50",
  "stdMl4": "",
  "stdDil4": "",
  "stdAreas": ["6230","6245","6238","6240","6255","6250"],
  "bktAreas": ["6248","6236","6252"],
  "sampleDil1": "50",
  "sampleMl2": "",
  "sampleDil2": "",
  "impPotency": "98.0",
  "impMwBase": "1",
  "impMwSalt": "1",
  "rf": "1",
  "factorType": "RRF",
  "stocks": [{"wt":"12.5","dil1":"100","ml2":"5","dil2":"10","ml3":"","dil3":""},{"wt":"","dil1":"","ml2":"","dil2":"","ml3":"","dil3":""},{"wt":"","dil1":"","ml2":"","dil2":"","ml3":"","dil3":""}],
  "unspiked": [{"sampleWt":"2502","area":"1020"},{"sampleWt":"2498","area":"1035"},{"sampleWt":"2505","area":"1028"}],
  "levels": [{"label":"LOQ","isLoq":true,"preps":[{"sampleWt":"2495","stockNo":"1","mlAdded":"0.2","area":"2620"},{"sampleWt":"2501","stockNo":"1","mlAdded":"0.2","area":"2660"},{"sampleWt":"2504","stockNo":"1","mlAdded":"0.2","area":"2640"}]},{"label":"50 %","isLoq":false,"preps":[{"sampleWt":"2496","stockNo":"1","mlAdded":"0.5","area":"4820"},{"sampleWt":"2499","stockNo":"1","mlAdded":"0.5","area":"4870"},{"sampleWt":"2502","stockNo":"1","mlAdded":"0.5","area":"4815"}]},{"label":"100 %","isLoq":false,"preps":[{"sampleWt":"2498","stockNo":"1","mlAdded":"1.0","area":"8710"},{"sampleWt":"2501","stockNo":"1","mlAdded":"1.0","area":"8680"},{"sampleWt":"2497","stockNo":"1","mlAdded":"1.0","area":"8750"}]},{"label":"150 %","isLoq":false,"preps":[{"sampleWt":"2499","stockNo":"1","mlAdded":"1.5","area":"12450"},{"sampleWt":"2496","stockNo":"1","mlAdded":"1.5","area":"12520"},{"sampleWt":"2503","stockNo":"1","mlAdded":"1.5","area":"12410"}]}],
  "recNlt": "80",
  "recNmt": "120",
  "rsdNmt": "10",
  "loqNlt": "70",
  "loqNmt": "130",
  "loqRsdNmt": "10",
  "dpLevel": "1",
  "dpOverallMean": "1",
  "dpOverallRsd": "2"
}''';

/// A fresh deep copy of the sampleStability example.
Map<String, dynamic> sampleStabilityExample() => jsonDecode(_sampleStability) as Map<String, dynamic>;

const _sampleStability = r'''{
  "productType": "Formulation",
  "avgWt": "200",
  "labelClaim": "10",
  "potency": "99.5",
  "mwBase": "1",
  "mwSalt": "1",
  "stdWt": "25.0",
  "stdDil1": "50",
  "stdMl2": "1",
  "stdDil2": "100",
  "stdMl3": "5",
  "stdDil3": "50",
  "stdMl4": "",
  "stdDil4": "",
  "stdAreas": ["6235","6240","6260","6232","6238","6250"],
  "bktAreas": ["6240","6255"],
  "sampleWt": "2500",
  "sampleDil1": "50",
  "sampleMl2": "",
  "sampleDil2": "",
  "timePoints": [{"dateTime":"2026-01-10 09:00","elapsedHours":"0"},{"dateTime":"2026-01-10 15:00","elapsedHours":"6"},{"dateTime":"2026-01-10 21:00","elapsedHours":"12"},{"dateTime":"2026-01-11 09:00","elapsedHours":"24"},{"dateTime":"2026-01-12 09:00","elapsedHours":"48"}],
  "factorType": "RRF",
  "impurities": [{"srNo":"K1","name":"Impurity A","rrt":"0.63","rf":"1","loqPct":"0.02","areas":["18700","19020","19490","20400","21650"]},{"srNo":"K2","name":"Impurity B","rrt":"0.84","rf":"1.12","loqPct":"0.02","areas":["13970","14140","13800","14500","15020"]},{"srNo":"K3","name":"Impurity C","rrt":"1.41","rf":"0.92","loqPct":"0.02","areas":["50200","50500","51070","51790","53370"]},{"srNo":"U1","name":"Unknown 1","rrt":"1.15","rf":"1","loqPct":"0.02","areas":["7800","7950","7960","8100","8420"]}],
  "criteriaLevelPct": "0.20",
  "indivDiffLimit": "0.03",
  "totalDiffLimit": "0.05",
  "aboveRsdLimit": "10",
  "dpHours": "1",
  "dpDiff": "3",
  "dpRsd": "1",
  "dpTotal": "3"
}''';

/// A fresh deep copy of the stdStability example.
Map<String, dynamic> stdStabilityExample() => jsonDecode(_stdStability) as Map<String, dynamic>;

const _stdStability = r'''{
  "potency": "99.5",
  "mwBase": "1",
  "mwSalt": "1",
  "stdWt": "25.0",
  "stdDil1": "50",
  "stdMl2": "1",
  "stdDil2": "100",
  "stdMl3": "5",
  "stdDil3": "50",
  "stdMl4": "",
  "stdDil4": "",
  "timePoints": [{"dateTime":"2026-01-10 09:00","elapsedHours":"0"},{"dateTime":"2026-01-10 15:00","elapsedHours":"6"},{"dateTime":"2026-01-10 21:00","elapsedHours":"12"},{"dateTime":"2026-01-11 09:00","elapsedHours":"24"},{"dateTime":"2026-01-12 09:00","elapsedHours":"48"}],
  "compounds": [{"name":"Active Compound","areas":["6260","6245","6225","6210","6175"]},{"name":"Impurity A","areas":["5480","5460","5445","5430","5395"]},{"name":"","areas":["","","","",""]}],
  "diffLimit": "5",
  "dpHours": "1",
  "dpDiff": "1"
}''';

/// A fresh deep copy of the loqPrecision example.
Map<String, dynamic> loqPrecisionExample() => jsonDecode(_loqPrecision) as Map<String, dynamic>;

const _loqPrecision = r'''{
  "defaultRsdNmt": "15",
  "snNlt": "10",
  "dpRsd": "1",
  "compounds": [{"name":"Active Compound","areas":["3010","3095","3170","3088","3020","3195"],"snLowest":"14.0","rsdNmt":""},{"name":"Impurity 1","areas":["2860","2935","2850","2870","2910","2895"],"snLowest":"13.2","rsdNmt":""},{"name":"Impurity 2","areas":["3510","3440","3390","3430","3475","3460"],"snLowest":"16.8","rsdNmt":""},{"name":"Impurity 3","areas":["2670","2755","2830","2745","2690","2685"],"snLowest":"11.5","rsdNmt":""}]
}''';

/// A fresh deep copy of the linearity example.
Map<String, dynamic> linearityExample() => jsonDecode(_linearity) as Map<String, dynamic>;

const _linearity = r'''{
  "avgWt": "100",
  "labelClaim": "2.5",
  "sampleWt": "1000",
  "sampleDil1": "250",
  "sampleMl2": "5",
  "sampleDil2": "10",
  "specLimitPct": "0.5",
  "potency": "98.9",
  "mwBase": "1",
  "mwSalt": "1",
  "stocks": [{"wt":"12.5","dil1":"100","ml2":"5","dil2":"50","ml3":"1","dil3":"10"},{"wt":"","dil1":"","ml2":"","dil2":"","ml3":"","dil3":""},{"wt":"","dil1":"","ml2":"","dil2":"","ml3":"","dil3":""}],
  "levels": [{"stockNo":"1","mlTaken":"0.5","dilutionMl":"10","areas":["1550","1555"]},{"stockNo":"1","mlTaken":"1","dilutionMl":"10","areas":["3080","3076"]},{"stockNo":"1","mlTaken":"2","dilutionMl":"10","areas":["6145","6160"]},{"stockNo":"1","mlTaken":"3","dilutionMl":"10","areas":["9215","9180"]},{"stockNo":"1","mlTaken":"4","dilutionMl":"10","areas":["12215","12285"]},{"stockNo":"1","mlTaken":"5","dilutionMl":"10","areas":["15260","15325"]},{"stockNo":"1","mlTaken":"6","dilutionMl":"10","areas":["18450","18375"]}],
  "apiSlope": "25030",
  "level100Index": "",
  "rNlt": "0.99",
  "r2Nlt": "",
  "yInterceptNmt": "10",
  "dpSlope": "2",
  "dpIntercept": "2",
  "dpR": "4",
  "dpR2": "4",
  "dpYInt": "2",
  "dpRss": "0",
  "dpLodLoq": "3",
  "dpRrfCf": "2"
}''';

