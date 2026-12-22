/// Method Precision - Liquid Assay by Titration: six-replicate direct titration (dV = B.R. - Blank).
/// Thin entry point; the screen lives in liquid_titration_precision_screen.dart.
library;

import 'package:flutter/widgets.dart';

import '../../engines/liquid_titration.dart';
import 'liquid_titration_precision_screen.dart';

class MethodPrecisionLiquidAssayByTitration extends StatelessWidget {
  const MethodPrecisionLiquidAssayByTitration({super.key});

  @override
  Widget build(BuildContext context) => const LiquidTitrationPrecisionScreen(method: TitrationMethod.directTitration);
}
