import 'package:flutter/material.dart';

import '../../../engines/design/gchs_design_solver.dart';
import '../../../ui/ui.dart';
import 'gchs_model.dart';
import 'gchs_solutions_tab.dart';
import 'gchs_widgets.dart';

class _Node {
  _Node(this.id, this.code, this.name, this.group, this.parents, this.depth);
  final String id, code, name, group;
  final List<String> parents;
  int depth;
  Offset pos = Offset.zero;
}

const double _w = 190, _h = 52, _gx = 70, _gy = 14;

/// Nodes (stocks + solutions) with dependency depth; filtered to a group plus its ancestors.
List<_Node> _layout(GchsDesignResult r, String filter) {
  final nodes = <String, _Node>{};
  for (final k in r.rawStocks.values) {
    nodes[k.id] = _Node(k.id, k.code, k.name, 'stock', const [], 0);
  }
  final sols = r.orderedSolutions();
  for (final s in sols) {
    nodes[s.id] = _Node(s.id, s.code, s.name, s.group, [for (final c in s.components) if (c.src != null && c.src != s.id) c.src!], 1);
  }
  int depth(_Node n, [int guard = 0]) {
    if (r.rawStocks.containsKey(n.id)) return 0;
    if (guard > 30) return 1;
    var d = 0;
    for (final p in n.parents) {
      final pn = nodes[p];
      if (pn == null) continue;
      final x = depth(pn, guard + 1);
      if (x > d) d = x;
    }
    return d + 1;
  }

  for (final n in nodes.values) {
    n.depth = depth(n);
  }
  final keep = <String>{};
  void add(String id) {
    if (!keep.add(id)) return;
    for (final p in nodes[id]?.parents ?? const <String>[]) {
      add(p);
    }
  }

  for (final s in sols) {
    if (gMatchesFilter(filter, s.group)) add(s.id);
  }
  final list = [for (final n in nodes.values) if (keep.contains(n.id)) n];
  final rows = <int, int>{};
  for (final n in list) {
    final row = rows[n.depth] ?? 0;
    rows[n.depth] = row + 1;
    n.pos = Offset(16 + n.depth * (_w + _gx), 16 + row * (_h + _gy));
  }
  return list;
}

class _FlowPainter extends CustomPainter {
  _FlowPainter(this.nodes, this.color);
  final List<_Node> nodes;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final byId = {for (final n in nodes) n.id: n};
    final line = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (final n in nodes) {
      for (final p in n.parents) {
        final a = byId[p];
        if (a == null) continue;
        final s = a.pos + const Offset(_w, _h / 2), e = n.pos + const Offset(0, _h / 2);
        final path = Path()
          ..moveTo(s.dx, s.dy)
          ..cubicTo(s.dx + _gx / 2, s.dy, e.dx - _gx / 2, e.dy, e.dx, e.dy);
        canvas.drawPath(path, line);
      }
    }
    for (final n in nodes) {
      final c = gGroupColor[n.group] ?? Colors.grey;
      final rect = RRect.fromRectAndRadius(n.pos & const Size(_w, _h), const Radius.circular(8));
      canvas.drawRRect(rect, Paint()..color = c.withValues(alpha: 0.12));
      canvas.drawRRect(rect, Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = 1.4);
      void text(String t, double dy, FontWeight w, double fs) {
        final tp = TextPainter(text: TextSpan(text: t, style: TextStyle(color: c, fontWeight: w, fontSize: fs)), textDirection: TextDirection.ltr, maxLines: 1, ellipsis: '...')
          ..layout(maxWidth: _w - 14);
        tp.paint(canvas, n.pos + Offset(7, dy));
      }

      text(n.code, 6, FontWeight.w800, 12);
      text(n.name, 27, FontWeight.w400, 11);
    }
  }

  @override
  bool shouldRepaint(_FlowPainter old) => old.nodes != nodes;
}

class GchsFlowTab extends StatelessWidget {
  const GchsFlowTab({super.key, required this.model});
  final GchsModel model;
  @override
  Widget build(BuildContext context) {
    final m = model;
    final r = m.result;
    if (r == null) return GchsEmpty(model: m);
    final nodes = _layout(r, m.filter);
    var maxX = 0.0, maxY = 0.0;
    for (final n in nodes) {
      if (n.pos.dx + _w > maxX) maxX = n.pos.dx + _w;
      if (n.pos.dy + _h > maxY) maxY = n.pos.dy + _h;
    }
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Section(title: 'Preparation flow', subtitle: 'Stocks > intermediates > solutions (left to right)', children: [
        GchsFilterChips(model: m),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 4, children: [
          for (final e in gGroupLabel.entries)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: gGroupColor[e.key], borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 4),
              Text(e.key == 'stock' ? 'Stock / Standard' : e.value, style: const TextStyle(fontSize: 11.5)),
            ]),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: (maxY + 24).clamp(120, 560).toDouble(),
          child: SingleChildScrollView(
            scrollDirection: Axis.vertical,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: CustomPaint(key: const ValueKey('gchs-flow'), size: Size(maxX + 16, maxY + 16), painter: _FlowPainter(nodes, cs.onSurface)),
            ),
          ),
        ),
        Text('${nodes.length} nodes', style: const TextStyle(fontSize: 12)),
      ]),
    ]);
  }
}
