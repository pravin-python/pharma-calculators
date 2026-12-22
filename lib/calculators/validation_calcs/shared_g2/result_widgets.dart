/// Small result-side widgets: engine status chips / banners and the engine-error box.
library;

import 'package:flutter/material.dart';

import '../../../engines/rs_shared.dart' show complies;
import '../../../ui/ui.dart';

/// Pass / fail banner for an overall engine status ('Complies' ...); nothing when null.
class StatusBanner extends StatelessWidget {
  const StatusBanner(this.status, {super.key, this.detail = ''});
  final String? status;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final s = status;
    if (s == null) return const SizedBox.shrink();
    final ok = s == complies;
    return InfoBanner('${ok ? 'Complies.' : 'Does not comply.'}${detail.isEmpty ? '' : ' $detail'}', kind: ok ? BannerKind.success : BannerKind.error);
  }
}

/// Chip for an engine status word; a dash when nothing was judged.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String? status;

  @override
  Widget build(BuildContext context) {
    final s = status;
    if (s == null) return const Text('-');
    return VerdictChip(s == complies ? Verdict.pass : Verdict.fail, label: s);
  }
}

/// Hint shown in a result card until the engine has something to report.
class EmptyHint extends StatelessWidget {
  const EmptyHint(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55)));
}

/// Space between stacked cards.
const gap = SizedBox(height: 14);

/// Overall verdict and the conclusion sentence of a filter-compatibility result; a hint until it can be judged.
class ConclusionView extends StatelessWidget {
  const ConclusionView(this.result, {super.key});
  final Map<String, dynamic> result;

  @override
  Widget build(BuildContext context) {
    final conclusion = result['conclusion'] as String?;
    if (conclusion == null) return const EmptyHint('Enter the limits and the areas to see the conclusion.');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      StatusBanner(result['overallStatus'] as String?),
      const SizedBox(height: 8),
      Text(conclusion),
    ]);
  }
}
