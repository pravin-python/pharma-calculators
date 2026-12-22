/// Method Precision by Recovery - Assay: six placebo preparations spiked at 100 %, % recovery of each against the
/// working standard, overall mean, SD, %RSD and 95 % CI, judged against the recovery window and the RSD limit.
library;

import 'package:flutter/material.dart';

import 'shared_g1/assay_validation_form.dart';
import 'shared_g1/assay_validation_view.dart';

/// The captured LabQuants example, as the engine request.
const Map<String, dynamic> methodPrecisionByRecoveryExample = {
  'potency': '99.6',
  'mwBase': '1',
  'mwSalt': '1',
  'stdWt': '25.12',
  'stdDil1': '50',
  'stdMl2': '5',
  'stdDil2': '50',
  'stdAreas': ['1254062', '1250341', '1252208', '1258244', '1250409', '1250385'],
  'bktAreas': ['1255588', '1251887'],
  'avgWt': '100',
  'labelClaim': '2.5',
  'theoSampleWt': '1000',
  'sampleDil1': '250',
  'sampleMl2': '5',
  'sampleDil2': '10',
  'spikePotency': '99.6',
  'spikeMwBase': '1',
  'spikeMwSalt': '1',
  'preps': [
    {'apiAdded': '25.05', 'area1': '1242375', 'area2': '1243369'},
    {'apiAdded': '25.05', 'area1': '1256110', 'area2': '1257115'},
    {'apiAdded': '25.14', 'area1': '1250598', 'area2': '1251598'},
    {'apiAdded': '25.14', 'area1': '1255610', 'area2': '1256615'},
    {'apiAdded': '25.09', 'area1': '1239356', 'area2': '1240348'},
    {'apiAdded': '25.00', 'area1': '1257341', 'area2': '1258347'},
  ],
  'recNlt': '98.0',
  'recNmt': '102.0',
  'rsdNmt': '2.0',
  'dpMean': '1',
  'dpRsd': '2',
};

class MethodPrecisionByRecoveryAssayScreen extends StatelessWidget {
  const MethodPrecisionByRecoveryAssayScreen({super.key});

  @override
  Widget build(BuildContext context) => const AssayValidationScreen(
        kind: AssayKind.methodPrecisionRecovery,
        title: 'Method Precision by Recovery — Assay',
        description: 'Six spiked placebo sets at 100%, % recovery, %RSD and 95% CI',
        pdfTitle: 'Method Precision by Recovery Report - Assay',
        example: methodPrecisionByRecoveryExample,
      );
}
