/// Method Precision - Assay: six replicate sample preparations (two injections each) against the working standard,
/// % assay per preparation, mean, SD, %RSD and 95 % CI, judged against the assay window and the RSD limit.
library;

import 'package:flutter/material.dart';

import 'shared_g1/assay_validation_form.dart';
import 'shared_g1/assay_validation_view.dart';

/// The captured LabQuants example, as the engine request.
const Map<String, dynamic> methodPrecisionAssayExample = {
  'potency': '99.6',
  'mwBase': '1',
  'mwSalt': '1',
  'stdWt': '25.12',
  'stdDil1': '50',
  'stdMl2': '5',
  'stdDil2': '50',
  'stdAreas': ['1250431', '1250047', '1252205', '1251624', '1254509', '1257105'],
  'bktAreas': ['1257072', '1252096'],
  'avgWt': '100',
  'labelClaim': '2.5',
  'sampleDil1': '50',
  'sampleMl2': '5',
  'sampleDil2': '10',
  'preps': [
    {'wt': '1002.0', 'area1': '6243317', 'area2': '6248311'},
    {'wt': '1006.2', 'area1': '6319844', 'area2': '6324900'},
    {'wt': '1002.2', 'area1': '6219484', 'area2': '6224460'},
    {'wt': '1005.2', 'area1': '6338716', 'area2': '6343787'},
    {'wt': '1007.8', 'area1': '6298370', 'area2': '6303408'},
    {'wt': '1004.6', 'area1': '6303510', 'area2': '6308552'},
  ],
  'assayNlt': '98.0',
  'assayNmt': '102.0',
  'rsdNmt': '2.0',
  'dpMean': '1',
  'dpRsd': '2',
};

class MethodPrecisionAssayScreen extends StatelessWidget {
  const MethodPrecisionAssayScreen({super.key});

  @override
  Widget build(BuildContext context) => const AssayValidationScreen(
        kind: AssayKind.methodPrecision,
        title: 'Method Precision — Assay',
        description: 'Six replicate preparations, % assay, SD, %RSD and 95% CI',
        pdfTitle: 'Method Precision Report - Assay',
        example: methodPrecisionAssayExample,
      );
}
