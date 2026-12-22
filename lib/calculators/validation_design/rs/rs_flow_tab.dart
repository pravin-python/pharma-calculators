import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../engines/design/rs_design_solver.dart';
import '../../../ui/ui.dart';
import 'rs_model.dart';
import 'rs_text.dart';
import 'rs_widgets.dart';

/// One card of the preparation flow chart.
class FlowNode {
  FlowNode(this.id, this.code, this.name, this.detail, this.group, this.stage, this.parents);
  final String id, code, name, detail, group;
  final int stage;
  final List<String> parents;
  Rect rect = Rect.zero;
}

/// Builds the flow nodes (raw stocks, then every designed solution) with their stage = dependency depth.
List<FlowNode> buildFlowNodes(RsView v, RsModel m) {
  final nodes = <String, FlowNode>{};
  final stage = <String, int>{};
  int stageOf(String id) {
    if (stage.containsKey(id)) return stage[id]!;
    if (id == rsRawStd) return stage[id] = 2;
    final s = v.byId[id];
    if (s == null) return stage[id] = 1;
    var mx = 1;
    for (final c in s.components) {
      mx = math.max(mx, stageOf(c.parentId));
    }
    return stage[id] = mx + 1;
  }

  void raw(String id, String detail, List<String> parents) {
    if (nodes.containsKey(id)) return;
    nodes[id] = FlowNode(id, v.codeOf(id), v.parentName(id), detail, 'stock', stageOf(id), parents);
  }

  String weighOf(String id) {
    if (id == rsRawApi) return '${m.f['stdWeightMg']} mg | ${m.f['stdFlaskMl']} mL';
    if (id == rsRawApiSep) {
      final a = v.res.updatedApiStock;
      return a == null ? '' : '${nm(a.weightMg)} mg | ${nm(a.volumeMl)} mL';
    }
    if (!id.startsWith('RAW_STOCK_')) return '';
    final st = v.res.updatedImpurityStocks[id.substring(10)];
    return st == null ? '' : '${nm(st.weightMg)} mg | ${nm(st.volumeMl)} mL';
  }

  for (final s in v.res.solutions) {
    for (final c in s.components) {
      final p = c.parentId;
      if (v.byId.containsKey(p)) continue;
      if (p == rsRawStd) {
        raw(rsRawApi, weighOf(rsRawApi), const []);
        raw(p, 'Dilution chain of the standard', [rsRawApi]);
      } else {
        raw(p, weighOf(p), const []);
      }
    }
  }
  for (final s in v.res.solutions) {
    nodes[s.id] = FlowNode(s.id, s.code, s.name, '${nm(s.finalVolume)} mL | ${v.preparedFrom(s)}', rsGroup(s), stageOf(s.id), [for (final c in s.components) c.parentId]);
  }
  return nodes.values.toList();
}

String _stageTitle(int n) => n == 1 ? 'Stage 1 - Weigh & dissolve' : (n == 2 ? 'Stage 2 - First dilution' : 'Stage $n - Dilution level ${n - 1}');

/// Preparation flow: stages top-down, one card per material / solution, tap a card to trace its chain.
class RsFlowTab extends StatefulWidget {
  const RsFlowTab(this.m, {super.key, required this.onCalculate, required this.onPrint});
  final RsModel m;
  final VoidCallback onCalculate, onPrint;
  @override
  State<RsFlowTab> createState() => _RsFlowTabState();
}

class _RsFlowTabState extends State<RsFlowTab> {
  String? selected;

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    final r = m.result;
    if (r == null) return RsEmpty(title: 'Preparation flow', onCalculate: widget.onCalculate);
    final v = RsView(m.solvedReq!, r);
    final all = buildFlowNodes(v, m);
    final shown = all.where((n) => rsFlowMatches(m.flowFilter, n.group)).toList();
    return Section(
      title: 'Preparation flow',
      subtitle: 'Stocks > intermediates > solutions',
      trailing: IconButton(key: const ValueKey('flow-print'), tooltip: 'Print flow', icon: const Icon(Icons.print_outlined), onPressed: widget.onPrint),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Each card: how much to take, from which solution, into which flask. Tap a card to trace it.', style: TextStyle(fontSize: 12.5)),
        const SizedBox(height: 8),
        RsPills(items: rsFlowFilters, value: m.flowFilter, onChanged: m.setFlowFilter),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth.isFinite ? c.maxWidth : 900.0;
          final layout = _Layout(shown, w);
          final chain = selected == null ? <String>{} : _chain(all, selected!);
          return GestureDetector(
            onTapDown: (d) {
              String? hit;
              for (final n in shown) {
                if (n.rect.contains(d.localPosition)) hit = n.id;
              }
              setState(() => selected = hit == selected ? null : hit);
            },
            child: CustomPaint(key: const ValueKey('flow-canvas'), size: Size(w, layout.height), painter: _FlowPainter(shown, layout, chain, selected, Theme.of(context).colorScheme.onSurface)),
          );
        }),
      ]),
    );
  }

  Set<String> _chain(List<FlowNode> all, String id) {
    final by = {for (final n in all) n.id: n};
    final out = <String>{id};
    void up(String x) {
      for (final p in by[x]?.parents ?? const <String>[]) {
        if (out.add(p)) up(p);
      }
    }

    void down(String x) {
      for (final n in all) {
        if (n.parents.contains(x) && out.add(n.id)) down(n.id);
      }
    }

    up(id);
    down(id);
    return out;
  }
}

class _Layout {
  _Layout(List<FlowNode> nodes, double width) {
    const cw = 236.0, ch = 74.0, gap = 12.0, head = 34.0;
    final cols = math.max(1, ((width - gap) / (cw + gap)).floor());
    final stages = {for (final n in nodes) n.stage}.toList()..sort();
    var y = 0.0;
    for (final s in stages) {
      final inStage = nodes.where((n) => n.stage == s).toList();
      titles[s] = (y, inStage.length);
      y += head;
      for (var i = 0; i < inStage.length; i++) {
        inStage[i].rect = Rect.fromLTWH(gap + (i % cols) * (cw + gap), y + (i ~/ cols) * (ch + gap), cw, ch);
      }
      y += ((inStage.length + cols - 1) ~/ cols) * (ch + gap) + 6;
    }
    height = math.max(y, 40);
  }
  final Map<int, (double, int)> titles = {};
  late final double height;
}

class _FlowPainter extends CustomPainter {
  _FlowPainter(this.nodes, this.layout, this.chain, this.selected, this.ink);
  final List<FlowNode> nodes;
  final _Layout layout;
  final Set<String> chain;
  final String? selected;
  final Color ink;

  void _text(Canvas c, String t, Offset o, double w, {double size = 12, bool bold = false, Color? color}) {
    final tp = TextPainter(text: TextSpan(text: t, style: TextStyle(fontSize: size, fontWeight: bold ? FontWeight.w700 : FontWeight.w400, color: color ?? ink)), textDirection: TextDirection.ltr, maxLines: 1, ellipsis: '...')..layout(maxWidth: w);
    tp.paint(c, o);
  }

  @override
  void paint(Canvas canvas, Size size) {
    layout.titles.forEach((s, v) => _text(canvas, '${_stageTitle(s)}  (${v.$2})', Offset(2, v.$1 + 8), size.width - 8, size: 13, bold: true));
    final by = {for (final n in nodes) n.id: n};
    for (final n in nodes) {
      for (final p in n.parents) {
        final pn = by[p];
        if (pn == null) continue;
        final hot = selected != null && chain.contains(n.id) && chain.contains(p);
        final a = pn.rect.bottomCenter, b = n.rect.topCenter;
        final path = Path()
          ..moveTo(a.dx, a.dy)
          ..cubicTo(a.dx, a.dy + 18, b.dx, b.dy - 18, b.dx, b.dy);
        canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = hot ? 2.2 : 1..color = hot ? const Color(0xFF1565C0) : Colors.grey.withValues(alpha: selected == null ? 0.55 : 0.25));
      }
    }
    for (final n in nodes) {
      final col = rsColorOf(n.group);
      final dim = selected != null && !chain.contains(n.id);
      final rr = RRect.fromRectAndRadius(n.rect, const Radius.circular(10));
      canvas.drawRRect(rr, Paint()..color = col.withValues(alpha: dim ? 0.03 : 0.1));
      canvas.drawRRect(rr, Paint()..style = PaintingStyle.stroke..strokeWidth = n.id == selected ? 2.5 : 1..color = col.withValues(alpha: dim ? 0.25 : 0.8));
      final o = n.rect.topLeft;
      _text(canvas, n.code, o + const Offset(10, 8), 70, size: 12.5, bold: true, color: col);
      _text(canvas, n.name, o + const Offset(10, 26), n.rect.width - 20, size: 12.5, bold: true, color: dim ? ink.withValues(alpha: 0.4) : null);
      _text(canvas, n.detail, o + const Offset(10, 46), n.rect.width - 20, size: 11.5, color: ink.withValues(alpha: dim ? 0.3 : 0.7));
    }
  }

  @override
  bool shouldRepaint(_FlowPainter o) => true;
}
