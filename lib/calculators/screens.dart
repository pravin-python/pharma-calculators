import 'package:flutter/widgets.dart';

// ---------------------------------------------------------------------------------------------------------
// SCREEN MAP - the only file you touch to plug a calculator screen into the app.
//
// 1. Write your screen as a widget in lib/calculators/<category>/<slug_with_underscores>.dart
//    (use CalcScaffold from lib/ui/ui.dart).
// 2. Add ONE import line and ONE map line below. Key = the registry slug (lib/calculators/registry.dart).
//    Slugs without a line here show the "coming soon" PlaceholderCalculator.
//
// Keep one entry per line, alphabetical by slug, so parallel merges stay trivial.
//
// Example:
//   import 'utilities/karl_fischer_water_content.dart' as karl_fischer_water_content;
//   'karl-fischer-water-content': (c) => karl_fischer_water_content.KarlFischerScreen(),
// ---------------------------------------------------------------------------------------------------------

import 'groups/g1.dart';
import 'groups/g2.dart';
import 'groups/g3.dart';
import 'groups/g4.dart';
import 'groups/g5.dart';
import 'groups/g6.dart';
import 'groups/g7.dart';
import 'groups/g8.dart';

final Map<String, WidgetBuilder> screens = {
  ...g1,
  ...g2,
  ...g3,
  ...g4,
  ...g5,
  ...g6,
  ...g7,
  ...g8,
};
