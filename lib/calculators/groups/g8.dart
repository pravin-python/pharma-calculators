import 'package:flutter/widgets.dart';

// Screens owned by build group 8. Add one import + one map line per screen (key = registry slug).
// ---- imports (one per line) ----
import '../validation_design/gchs/gchs_screen.dart' as gchs;
import '../validation_design/author/protocol_author_screen.dart' as author;
import '../validation_design/rs/rs_screen.dart' as rs;

final Map<String, WidgetBuilder> g8 = {
  // ---- screens (one per line) ----
  'residual-solvents-gc-hs-validation-design': (c) => const gchs.GchsValidationScreen(),
  'protocol-author': (c) => const author.ProtocolAuthorScreen(),
  'related-substances-validation-design': (c) => const rs.RsValidationScreen(),
};
