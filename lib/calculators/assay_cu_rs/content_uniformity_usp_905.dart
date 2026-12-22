/// Content Uniformity (USP <905>): acceptance value from individual unit results; opens on the HPLC
/// content-uniformity tab and offers Import (standard and sample injections). See [UniformityScreen].
library;

import 'package:flutter/widgets.dart';

import 'uniformity_screen.dart';

class ContentUniformityUsp905 extends StatelessWidget {
  const ContentUniformityUsp905({super.key});

  @override
  Widget build(BuildContext context) => const UniformityScreen(
        title: 'Content Uniformity (USP <905>)',
        description: 'Acceptance value from individual unit results',
        initial: UniformityTab.full,
        allowImport: true,
      );
}
