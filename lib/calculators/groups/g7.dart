import 'package:flutter/widgets.dart';

// Screens owned by build group 7. Add one import + one map line per screen (key = registry slug).
// ---- imports (one per line) ----
import '../validation_design/assay/assay_screen.dart';
import '../validation_design/dissolution/diss_screen.dart';

final Map<String, WidgetBuilder> g7 = {
  // ---- screens (one per line) ----
  'assay-validation-design': (_) => const AssayValidationDesignScreen(),
  'dissolution-validation-design': (_) => const DissolutionValidationDesignScreen(),
};
