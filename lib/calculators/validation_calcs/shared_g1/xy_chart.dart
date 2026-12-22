/// A minimal scatter plot with an optional fitted line, drawn with CustomPaint (no chart package).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Scatter of [points] (x, y) with the straight line [line] (two end points) drawn through them.
class XYChart extends StatelessWidget {
  const XYChart({super.key, required this.points, this.line, required this.xLabel, required this.yLabel, this.height = 260});

  final List<(double, double)> points;
  final List<(double, double)>? line;
  final String xLabel;
  final String yLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _XYPainter(points, line, xLabel, yLabel, cs.onSurface, cs.primary, const Color(0xFFC62828), cs.outlineVariant)),
    );
  }
}

class _XYPainter extends CustomPainter {
  _XYPainter(this.points, this.line, this.xLabel, this.yLabel, this.ink, this.dot, this.lineColor, this.grid);
  final List<(double, double)> points;
  final List<(double, double)>? line;
  final String xLabel;
  final String yLabel;
  final Color ink;
  final Color dot;
  final Color lineColor;
  final Color grid;

  /// Axis end that covers [lo]..[hi] on a 1/2/5 step; returns (min, max, step).
  static (double, double, double) _axis(double lo, double hi) {
    final span = hi - lo == 0 ? (hi.abs() == 0 ? 1.0 : hi.abs()) : hi - lo;
    final raw = span / 4;
    final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final step = [1.0, 2.0, 5.0, 10.0].map((m) => m * mag).firstWhere((s) => s >= raw);
    return ((lo / step).floor() * step, (hi / step).ceil() * step, step);
  }

  static String _tick(double v, double step) => step >= 1 ? v.toStringAsFixed(0) : v.toStringAsFixed(math.max(0, -(math.log(step) / math.ln10).floor()));

  void _text(Canvas c, String s, Offset at, {double size = 10.5, bool center = false, bool right = false}) {
    final tp = TextPainter(text: TextSpan(text: s, style: TextStyle(color: ink.withValues(alpha: 0.7), fontSize: size)), textDirection: TextDirection.ltr)..layout();
    c.save();
    c.translate(center ? at.dx - tp.width / 2 : (right ? at.dx - tp.width : at.dx), at.dy);
    tp.paint(c, Offset.zero);
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const left = 62.0, bottom = 36.0, top = 8.0, right = 12.0;
    final all = [...points, ...?line];
    final xv = all.map((p) => p.$1), yv = all.map((p) => p.$2);
    final (x0, x1, xStep) = _axis(math.min(0.0, xv.reduce(math.min)), xv.reduce(math.max));
    final (y0, y1, yStep) = _axis(math.min(0.0, yv.reduce(math.min)), yv.reduce(math.max));
    final w = size.width - left - right, h = size.height - top - bottom;
    Offset at(double x, double y) => Offset(left + (x - x0) / (x1 - x0) * w, top + h - (y - y0) / (y1 - y0) * h);
    final gp = Paint()..color = grid..strokeWidth = 1;
    for (var x = x0; x <= x1 + xStep / 2; x += xStep) {
      canvas.drawLine(at(x, y0), at(x, y1), gp);
      _text(canvas, _tick(x, xStep), at(x, y0) + const Offset(0, 4), center: true);
    }
    for (var y = y0; y <= y1 + yStep / 2; y += yStep) {
      canvas.drawLine(at(x0, y), at(x1, y), gp);
      _text(canvas, _tick(y, yStep), at(x0, y) + const Offset(-6, -7), right: true);
    }
    _text(canvas, xLabel, Offset(left + w / 2, size.height - 14), center: true, size: 11);
    _text(canvas, yLabel, const Offset(2, 0), size: 11);
    if (line != null && line!.length == 2) {
      canvas.drawLine(at(line![0].$1, line![0].$2), at(line![1].$1, line![1].$2), Paint()..color = lineColor..strokeWidth = 1.6);
    }
    for (final p in points) {
      canvas.drawCircle(at(p.$1, p.$2), 4, Paint()..color = dot);
    }
  }

  @override
  bool shouldRepaint(_XYPainter old) => old.points != points || old.line != line || old.ink != ink;
}
