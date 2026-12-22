import 'package:flutter/widgets.dart';

// Screens owned by build group 4. Add one import + one map line per screen (key = registry slug).
// ---- imports (one per line) ----
import '../dissolution/dissolution_profile.dart' as dissolution_profile;
import '../dissolution/f1_and_f2_calculation.dart' as f1_and_f2_calculation;
import '../dissolution/media_addition_dissolution.dart' as media_addition_dissolution;
import '../dissolution/media_change_dissolution.dart' as media_change_dissolution;
import '../ich/ich_q3a_b_impurity_limits.dart' as ich_q3a_b_impurity_limits;
import '../ich/ich_q3c_solvent_limits.dart' as ich_q3c_solvent_limits;
import '../ich/ich_q3d_elemental_impurities.dart' as ich_q3d_elemental_impurities;
import '../ich/nitrosamine_ai_limits_ich_m7.dart' as nitrosamine_ai_limits_ich_m7;
import '../physical/friability_and_hardness.dart' as friability_and_hardness;
import '../stability/arrhenius_shelf_life_predictor_asap.dart' as arrhenius_shelf_life_predictor_asap;
import '../stability/regulatory_shelf_life_ich_q1e.dart' as regulatory_shelf_life_ich_q1e;

final Map<String, WidgetBuilder> g4 = {
  // ---- screens (one per line) ----
  'arrhenius-shelf-life-predictor-asap': (c) => const arrhenius_shelf_life_predictor_asap.ArrheniusScreen(),
  'dissolution-profile': (c) => const dissolution_profile.DissolutionProfileScreen(),
  'f1-and-f2-calculation': (c) => const f1_and_f2_calculation.F1F2Screen(),
  'friability-and-hardness': (c) => const friability_and_hardness.FriabilityAndHardnessScreen(),
  'ich-q3a-b-impurity-limits': (c) => const ich_q3a_b_impurity_limits.IchQ3abScreen(),
  'ich-q3c-solvent-limits': (c) => const ich_q3c_solvent_limits.IchQ3cScreen(),
  'ich-q3d-elemental-impurities': (c) => const ich_q3d_elemental_impurities.IchQ3dScreen(),
  'media-addition-dissolution': (c) => const media_addition_dissolution.MediaAdditionScreen(),
  'media-change-dissolution': (c) => const media_change_dissolution.MediaChangeScreen(),
  'nitrosamine-ai-limits-ich-m7': (c) => const nitrosamine_ai_limits_ich_m7.NitrosamineScreen(),
  'regulatory-shelf-life-ich-q1e': (c) => const regulatory_shelf_life_ich_q1e.RegulatoryShelfLifeScreen(),
};
