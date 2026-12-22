// "Preparation flow": staged cards (weigh & dissolve -> first dilution -> ...) with filter chips and tap-to-trace.
import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'ad_widgets.dart';

class FlowCardData {
  const FlowCardData({
    required this.key,
    required this.code,
    required this.name,
    required this.group,
    required this.stage,
    required this.rows,
    required this.action,
    this.repsText,
    this.footer,
    this.parents = const [],
    this.alwaysShow = false,
  });
  final String key;
  final String code;
  final String name;
  final String group;
  final int stage;
  final List<(String label, String value)> rows;
  final String action;
  final String? repsText;
  final String? footer;
  final List<String> parents;
  final bool alwaysShow;
}

String stageTitle(int n) => n == 1 ? 'Stage 1 · Weigh & dissolve' : (n == 2 ? 'Stage 2 · First dilution' : 'Stage $n · Dilution level ${n - 1}');

/// [filters]: (id, label, groups) - groups empty = all. [onPrint] exports the shown cards.
class FlowView extends StatefulWidget {
  const FlowView({super.key, required this.cards, required this.filters, this.onPrint});
  final List<FlowCardData> cards;
  final List<(String id, String label, List<String> groups)> filters;
  final void Function(String filterId)? onPrint;

  @override
  State<FlowView> createState() => _FlowViewState();
}

class _FlowViewState extends State<FlowView> {
  String _filter = 'all';
  String? _trace;

  bool _inFilter(FlowCardData c) {
    final g = widget.filters.firstWhere((f) => f.$1 == _filter, orElse: () => widget.filters.first).$3;
    return g.isEmpty || c.alwaysShow || g.contains(c.group);
  }

  Set<String> _related() {
    final t = _trace;
    if (t == null) return {};
    final byKey = {for (final c in widget.cards) c.key: c};
    final out = <String>{t};
    void up(String k) {
      for (final p in byKey[k]?.parents ?? const <String>[]) {
        if (out.add(p)) up(p);
      }
    }

    void down(String k) {
      for (final c in widget.cards) {
        if (c.parents.contains(k) && out.add(c.key)) down(c.key);
      }
    }

    up(t);
    down(t);
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final shown = widget.cards.where(_inFilter).toList();
    final related = _related();
    final maxStage = shown.fold<int>(1, (m, c) => c.stage > m ? c.stage : m);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CardBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.account_tree_outlined),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Preparation Flow', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                Text('How much to take, from which solution, into which flask. Tap a card to trace it.', style: TextStyle(fontSize: 12)),
              ]),
            ),
            if (_trace != null) TextButton(onPressed: () => setState(() => _trace = null), child: const Text('Clear highlight')),
            if (widget.onPrint != null) IconButton(tooltip: 'Print this view', onPressed: () => widget.onPrint!(_filter), icon: const Icon(Icons.print_outlined)),
          ]),
          const SizedBox(height: 12),
          ChipRow(options: [for (final f in widget.filters) (f.$1, f.$2)], value: _filter, onChanged: (v) => setState(() => _filter = v)),
        ]),
      ),
      const SizedBox(height: 14),
      if (shown.isEmpty) const Text('No solutions in this group. Switch the study on first.'),
      for (var st = 1; st <= maxStage; st++) ...[
        if (shown.any((c) => c.stage == st)) ...[
          Row(children: [
            CircleAvatar(radius: 12, backgroundColor: const Color(0xFF111111), child: Text('$st', style: const TextStyle(color: Colors.white, fontSize: 12))),
            const SizedBox(width: 10),
            Expanded(child: Text(stageTitle(st), style: const TextStyle(fontWeight: FontWeight.w700))),
            Text('${shown.where((c) => c.stage == st).length}', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6))),
          ]),
          const SizedBox(height: 8),
          FieldGrid(cols: 3, minWidth: 260, children: [
            for (final c in shown.where((c) => c.stage == st)) _card(context, c, related),
          ]),
          const SizedBox(height: 18),
        ],
      ],
    ]);
  }

  Widget _card(BuildContext context, FlowCardData c, Set<String> related) {
    final cs = Theme.of(context).colorScheme;
    final col = groupColor(c.group);
    final dim = _trace != null && !related.contains(c.key);
    final sel = _trace == c.key;
    return Opacity(
      opacity: dim ? 0.3 : 1,
      child: InkWell(
        onTap: () => setState(() => _trace = sel ? null : c.key),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: sel ? const Color(0xFF7B1FA2) : cs.outlineVariant, width: sel ? 2 : 1),
            color: _trace != null && related.contains(c.key) ? cs.onSurface.withValues(alpha: 0.04) : null,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CodeChip(c.code, group: c.group),
              const SizedBox(width: 8),
              Expanded(child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
            ]),
            const SizedBox(height: 2),
            Text(groupShort[c.group] ?? c.group, style: TextStyle(fontSize: 11.5, color: col, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            for (final (l, v) in c.rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 1.5),
                child: Row(children: [
                  Expanded(child: Text(l, style: const TextStyle(fontSize: 12))),
                  Text(v, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
              ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(color: col.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
              child: Row(children: [
                Expanded(child: Text('↓ ${c.action}', style: TextStyle(fontSize: 11.5, color: col, fontWeight: FontWeight.w600))),
                if (c.repsText != null) Text(c.repsText!, style: TextStyle(fontSize: 12, color: col, fontWeight: FontWeight.w800)),
              ]),
            ),
            if (c.footer != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(c.footer!, style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.6)))),
          ]),
        ),
      ),
    );
  }
}
