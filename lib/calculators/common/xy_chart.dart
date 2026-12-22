import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

/// One series of an [XYChart]: [points] are drawn as dots, [line] as a polyline (either may be empty).
class ChartSeries {
  const ChartSeries({required this.name, required this.color, this.points = const [], this.line = const [], this.dashed = false});
  final String name;
  final Color color;
  final List<(double, double)> points;
  final List<(double, double)> line;
  final bool dashed;
}

/// Converts the engines' `[[x, y], ...]` lists into chart points.
List<(double, double)> toPairs(Iterable<List<double>> pts) => [for (final p in pts) (p[0], p[1])];

/// Simple line / scatter chart drawn with CustomPaint, with optional horizontal and vertical reference lines.
class XYChart extends StatelessWidget {
  const XYChart({super.key, required this.series, required this.xLabel, required this.yLabel, this.hLine, this.vLine, this.height = 300});
  final List<ChartSeries> series;
  final String xLabel, yLabel;
  final ({double y, String label})? hLine;
  final ({double x, String label})? vLine;
  final double height;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _ChartPainter(series, xLabel, yLabel, hLine, vLine, cs.onSurface, cs.outlineVariant)),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 16, runSpacing: 4, children: [
        for (final s in series)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 12, height: 4, color: s.color),
            const SizedBox(width: 6),
            Text(s.name, style: const TextStyle(fontSize: 12)),
          ]),
      ]),
    ]);
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.series, this.xLabel, this.yLabel, this.hLine, this.vLine, this.ink, this.grid);
  final List<ChartSeries> series;
  final String xLabel, yLabel;
  final ({double y, String label})? hLine;
  final ({double x, String label})? vLine;
  final Color ink, grid;

  static const _left = 54.0, _right = 14.0, _top = 12.0, _bottom = 40.0;

  @override
  void paint(Canvas canvas, Size size) {
    final xs = <double>[], ys = <double>[];
    for (final s in series) {
      for (final p in [...s.points, ...s.line]) {
        if (p.$1.isFinite && p.$2.isFinite) {
          xs.add(p.$1);
          ys.add(p.$2);
        }
      }
    }
    if (hLine != null) ys.add(hLine!.y);
    if (vLine != null) xs.add(vLine!.x);
    if (xs.isEmpty || ys.isEmpty) return;
    final (x0, x1) = _span(xs);
    final (y0, y1) = _span(ys);
    final plot = Rect.fromLTRB(_left, _top, size.width - _right, size.height - _bottom);
    Offset at(double x, double y) => Offset(plot.left + (x - x0) / (x1 - x0) * plot.width, plot.bottom - (y - y0) / (y1 - y0) * plot.height);

    final gridPaint = Paint()..color = grid..strokeWidth = 1;
    for (final t in _ticks(x0, x1)) {
      final o = at(t, y0);
      canvas.drawLine(Offset(o.dx, plot.top), Offset(o.dx, plot.bottom), gridPaint);
      _text(canvas, _label(t), Offset(o.dx, plot.bottom + 4), anchorX: 0.5);
    }
    for (final t in _ticks(y0, y1)) {
      final o = at(x0, t);
      canvas.drawLine(Offset(plot.left, o.dy), Offset(plot.right, o.dy), gridPaint);
      _text(canvas, _label(t), Offset(plot.left - 6, o.dy), anchorX: 1, anchorY: 0.5);
    }
    canvas.drawRect(plot, Paint()..color = ink.withValues(alpha: 0.5)..style = PaintingStyle.stroke);
    _text(canvas, xLabel, Offset(plot.center.dx, size.height - 16), anchorX: 0.5, bold: true);
    canvas.save();
    canvas.translate(12, plot.center.dy);
    canvas.rotate(-math.pi / 2);
    _text(canvas, yLabel, Offset.zero, anchorX: 0.5, bold: true);
    canvas.restore();

    canvas.save();
    canvas.clipRect(plot.inflate(2));
    final refPaint = Paint()..color = const Color(0xFFC62828)..strokeWidth = 1.2;
    if (hLine != null) {
      final o = at(x0, hLine!.y);
      _dashed(canvas, Path()..moveTo(plot.left, o.dy)..lineTo(plot.right, o.dy), refPaint);
      _text(canvas, hLine!.label, Offset(plot.right - 4, o.dy - 3), anchorX: 1, anchorY: 1, color: refPaint.color);
    }
    if (vLine != null) {
      final o = at(vLine!.x, y0);
      _dashed(canvas, Path()..moveTo(o.dx, plot.top)..lineTo(o.dx, plot.bottom), refPaint);
      _text(canvas, vLine!.label, Offset(o.dx + 4, plot.top + 2), color: refPaint.color);
    }
    for (final s in series) {
      if (s.line.length > 1) {
        final path = Path()..moveTo(at(s.line.first.$1, s.line.first.$2).dx, at(s.line.first.$1, s.line.first.$2).dy);
        for (final p in s.line.skip(1)) {
          final o = at(p.$1, p.$2);
          path.lineTo(o.dx, o.dy);
        }
        final paint = Paint()..color = s.color..strokeWidth = 1.8..style = PaintingStyle.stroke;
        s.dashed ? _dashed(canvas, path, paint) : canvas.drawPath(path, paint);
      }
      final dot = Paint()..color = s.color;
      for (final p in s.points) {
        if (p.$1.isFinite && p.$2.isFinite) canvas.drawCircle(at(p.$1, p.$2), 3.2, dot);
      }
    }
    canvas.restore();
  }

  static (double, double) _span(List<double> v) {
    var lo = v.reduce(math.min), hi = v.reduce(math.max);
    if (lo == hi) {
      lo -= lo == 0 ? 1 : lo.abs() * 0.1;
      hi += hi == 0 ? 1 : hi.abs() * 0.1;
    }
    final pad = (hi - lo) * 0.05;
    return (lo - pad, hi + pad);
  }

  static List<double> _ticks(double lo, double hi) {
    final raw = (hi - lo) / 5;
    final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final f = raw / mag;
    final step = (f < 1.5 ? 1 : f < 3 ? 2 : f < 7 ? 5 : 10) * mag;
    final out = <double>[];
    for (var t = (lo / step).ceil() * step; t <= hi + step * 1e-9; t += step) {
      out.add(t);
    }
    return out;
  }

  static String _label(double v) {
    final a = v.abs();
    if (a != 0 && (a >= 1e6 || a < 1e-3)) return v.toStringAsExponential(1);
    return double.parse(v.toStringAsPrecision(5)).toString().replaceFirst(RegExp(r'\.0$'), '');
  }

  void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final PathMetric m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), paint);
      }
    }
  }

  void _text(Canvas canvas, String s, Offset at, {double anchorX = 0, double anchorY = 0, bool bold = false, Color? color}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontSize: 11, color: color ?? ink, fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at - Offset(tp.width * anchorX, tp.height * anchorY));
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}
