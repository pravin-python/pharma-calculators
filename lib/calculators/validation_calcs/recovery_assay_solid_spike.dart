/// Recovery - Assay (Solid Spike): placebo spiked with API at 50 / 100 / 150 % (three sets each), % recovery per
/// set, per-level mean / RSD and the overall mean, SD, %RSD and 95 % CI against the recovery window.
library;

import 'package:flutter/material.dart';

import 'shared_g1/assay_validation_form.dart';
import 'shared_g1/assay_validation_view.dart';

Map<String, dynamic> _level(String label, List<List<String>> rows) => {
      'label': label,
      'sets': [for (final r in rows) {'apiAdded': r[0], 'area1': r[1], 'area2': r[2]}],
    };

/// The captured LabQuants example, as the engine request.
final Map<String, dynamic> recoveryAssaySolidExample = {
  'potency': '99.6',
  'mwBase': '1',
  'mwSalt': '1',
  'stdWt': '25.12',
  'stdDil1': '50',
  'stdMl2': '5',
  'stdDil2': '50',
  'stdAreas': ['1258505', '1250784', '1249920', '1250440', '1257885', '1258681'],
  'bktAreas': ['1257569', '1259807'],
  'avgWt': '100',
  'labelClaim': '2.5',
  'theoSampleWt': '1000',
  'sampleDil1': '250',
  'sampleMl2': '5',
  'sampleDil2': '10',
  'spikePotency': '99.6',
  'spikeMwBase': '1',
  'spikeMwSalt': '1',
  'levels': [
    _level('50 %', [['12.457', '618000', '618618'], ['12.514', '625824', '626450'], ['12.526', '623924', '624548']]),
    _level('100 %', [['25.023', '1256394', '1257651'], ['25.190', '1253464', '1254718'], ['25.038', '1250899', '1252150']]),
    _level('150 %', [['37.737', '1868391', '1870259'], ['37.480', '1887467', '1889355'], ['37.645', '1884503', '1886388']]),
  ],
  'recNlt': '98.0',
  'recNmt': '102.0',
  'rsdNmt': '2.0',
  'dpMean': '1',
  'dpRsd': '2',
};

class RecoveryAssaySolidSpikeScreen extends StatelessWidget {
  const RecoveryAssaySolidSpikeScreen({super.key});

  @override
  Widget build(BuildContext context) => AssayValidationScreen(
        kind: AssayKind.recoverySolid,
        title: 'Recovery — Assay (Solid Spike)',
        description: 'Three-level solid-spike assay recovery with level & overall RSD',
        pdfTitle: 'Recovery Report - Assay (Solid Spike)',
        example: recoveryAssaySolidExample,
      );
}
