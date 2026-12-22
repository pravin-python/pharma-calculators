/// Method Precision - Liquid Assay by Back Titration: six-replicate back titration (dV = Blank - B.R.).
/// Thin entry point; the screen lives in liquid_titration_precision_screen.dart.
library;

import 'package:flutter/widgets.dart';

import '../../engines/liquid_titration.dart';
import 'liquid_titration_precision_screen.dart';

class MethodPrecisionLiquidAssayByBackTitration extends StatelessWidget {
  const MethodPrecisionLiquidAssayByBackTitration({super.key});

  @override
  Widget build(BuildContext context) => const LiquidTitrationPrecisionScreen(method: TitrationMethod.backTitration);
}
