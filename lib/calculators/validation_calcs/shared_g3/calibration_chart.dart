/// Scatter of the calibration points with the fitted line, drawn with CustomPaint (axes, ticks, labels).
library;

import 'package:flutter/material.dart';

class CalibrationChart extends StatelessWidget {
  const CalibrationChart({super.key, required this.points, required this.line, this.xLabel = 'Concentration (ug/mL)', this.yLabel = 'Mean peak area'});

  /// (x, y) of every level.
  final List<(double, double)> points;

  /// The two ends of the fitted line; empty when there is no fit.
  final List<(double, double)> line;
  final String xLabel;
  final String yLabel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: 1.5,
      child: CustomPaint(painter: _ChartPainter(points, line, xLabel, yLabel, cs.onSurface, const Color(0xFF0F4C81), const Color(0xFFE11D48))),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.points, this.line, this.xLabel, this.yLabel, this.ink, this.pointColor, this.lineColor);
  final List<(double, double)> points;
  final List<(double, double)> line;
  final String xLabel;
  final String yLabel;
  final Color ink;
  final Color pointColor;
  final Color lineColor;

  static const _left = 58.0, _bottom = 40.0, _top = 8.0, _right = 10.0;

  void _text(Canvas c, String s, Offset at, {double size = 10, TextAlign align = TextAlign.center, bool vertical = false}) {
    final tp = TextPainter(text: TextSpan(text: s, style: TextStyle(fontSize: size, color: ink.withValues(alpha: 0.7))), textDirection: TextDirection.ltr)..layout();
    c.save();
    c.translate(at.dx, at.dy);
    if (vertical) c.rotate(-1.5708);
    c.translate(align == TextAlign.right ? -tp.width : -tp.width / 2, -tp.height / 2);
    tp.paint(c, Offset.zero);
    c.restore();
  }

  static String _fmt(double v) => v.abs() >= 1000 || (v != 0 && v.abs() < 0.01) ? v.toStringAsExponential(1) : double.parse(v.toStringAsPrecision(3)).toString();

  @override
  void paint(Canvas canvas, Size size) {
    final all = [...points, ...line];
    if (all.isEmpty) return;
    var x0 = all.map((p) => p.$1).reduce((a, b) => a < b ? a : b), x1 = all.map((p) => p.$1).reduce((a, b) => a > b ? a : b);
    var y0 = all.map((p) => p.$2).reduce((a, b) => a < b ? a : b), y1 = all.map((p) => p.$2).reduce((a, b) => a > b ? a : b);
    if (x1 == x0) x1 = x0 + 1;
    if (y1 == y0) y1 = y0 + 1;
    final padY = (y1 - y0) * 0.06;
    y0 -= padY;
    y1 += padY;
    final plot = Rect.fromLTRB(_left, _top, size.width - _right, size.height - _bottom);
    Offset at(double x, double y) => Offset(plot.left + (x - x0) / (x1 - x0) * plot.width, plot.bottom - (y - y0) / (y1 - y0) * plot.height);

    final grid = Paint()..color = ink.withValues(alpha: 0.12)..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final fx = x0 + (x1 - x0) * i / 4, fy = y0 + (y1 - y0) * i / 4;
      canvas.drawLine(Offset(at(fx, y0).dx, plot.top), Offset(at(fx, y0).dx, plot.bottom), grid);
      canvas.drawLine(Offset(plot.left, at(x0, fy).dy), Offset(plot.right, at(x0, fy).dy), grid);
      _text(canvas, _fmt(fx), Offset(at(fx, y0).dx, plot.bottom + 10));
      _text(canvas, _fmt(fy), Offset(plot.left - 6, at(x0, fy).dy), align: TextAlign.right);
    }
    canvas.drawRect(plot, Paint()..style = PaintingStyle.stroke..color = ink.withValues(alpha: 0.4));
    _text(canvas, xLabel, Offset(plot.center.dx, size.height - 8), size: 11);
    _text(canvas, yLabel, Offset(12, plot.center.dy), size: 11, vertical: true);

    if (line.length == 2) {
      canvas.drawLine(at(line[0].$1, line[0].$2), at(line[1].$1, line[1].$2), Paint()..color = lineColor..strokeWidth = 1.6);
    }
    for (final p in points) {
      canvas.drawCircle(at(p.$1, p.$2), 4, Paint()..color = pointColor);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => old.points != points || old.line != line || old.ink != ink;
}
