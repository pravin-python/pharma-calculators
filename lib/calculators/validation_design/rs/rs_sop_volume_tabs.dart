import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'rs_model.dart';
import 'rs_text.dart';
import 'rs_widgets.dart';

/// Bench SOP tab: send-to-calculator card + one card per solution with numbered steps.
class RsSopTab extends StatelessWidget {
  const RsSopTab(this.m, {super.key, required this.onCalculate, required this.onSend});
  final RsModel m;
  final VoidCallback onCalculate, onSend;

  @override
  Widget build(BuildContext context) {
    final r = m.result;
    if (r == null) return RsEmpty(title: 'Bench SOP', onCalculate: onCalculate);
    final v = RsView(m.solvedReq!, r);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Section(
        title: 'Ready for chromatogram quantification?',
        subtitle: 'Open the Related Substances calculator to quantify the ${m.imps.length} impurities against their limits (enter them there).',
        trailing: FilledButton(key: const ValueKey('open-rs-calc'), onPressed: onSend, child: const Text('Open RS calculator')),
        child: const SizedBox.shrink(),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 12, runSpacing: 12, children: [
        for (final s in r.solutions)
          Builder(builder: (context) {
            final b = v.benchOf(s);
            return SizedBox(
              width: 520,
              child: CardBox(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [RsCode(s.code, color: rsColorOf(rsGroup(s))), const SizedBox(width: 8), Expanded(child: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700))), Text('${nm(s.finalVolume)} mL')]),
                  const SizedBox(height: 8),
                  RsNumbered(b?.steps ?? const []),
                  if (b != null && b.resultingSummary.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(b.resultingSummary, style: const TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.w600, fontSize: 12.5)),
                    Text('U (k=2) +/-${f2(b.expandedUncertaintyPct)} %', style: const TextStyle(fontSize: 12)),
                  ],
                ]),
              ),
            );
          }),
      ]),
    ]);
  }
}

/// Volume check tab: banner + material requirement table.
class RsVolumeTab extends StatelessWidget {
  const RsVolumeTab(this.m, {super.key, required this.onCalculate});
  final RsModel m;
  final VoidCallback onCalculate;

  @override
  Widget build(BuildContext context) {
    final r = m.result;
    if (r == null) return RsEmpty(title: 'Volume check', onCalculate: onCalculate);
    final short = r.materialRequirements.where((x) => x.isShortfall).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (short.isEmpty)
        const InfoBanner('Every stock and intermediate holds enough volume for all the solutions taken from it.', kind: BannerKind.success)
      else
        InfoBanner('Shortfall: ${short.map((x) => x.name).join(', ')}', kind: BannerKind.error),
      const SizedBox(height: 12),
      Section(
        title: 'Volume check',
        subtitle: 'Total volume needed vs prepared flask volume',
        trailing: Text('${r.materialRequirements.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
        child: ResultTable(
          headers: const ['Material', 'Needed (mL)', 'Flask (mL)', 'Flasks (x n)', 'Used in', 'Status'],
          rows: [
            for (final x in r.materialRequirements)
              [x.name, f1(x.totalVolumeNeeded), nm(x.flaskVolume), 'x${nm(x.makeTimes)}', _trim(x.usedInSolutions.join('; ')), x.isShortfall ? 'Shortfall' : 'OK']
          ],
        ),
      ),
    ]);
  }

  String _trim(String s) => s.length > 70 ? '${s.substring(0, 67)}...' : s;
}
