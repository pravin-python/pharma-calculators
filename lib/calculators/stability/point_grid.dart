/// Time / value entry grid shared by the two shelf-life calculators.
library;

import 'package:flutter/material.dart';

import '../../ui/ui.dart';

/// A stability reading: time (months) and result, both as typed.
class StabilityPoint {
  StabilityPoint([this.t = '', this.v = '']);
  String t, v;
}

List<StabilityPoint> blankPoints(int n) => List.generate(n, (_) => StabilityPoint());

List<StabilityPoint> pointsOf(List<(String, String)> data) => [for (final (t, v) in data) StabilityPoint(t, v)];

class PointGrid extends StatelessWidget {
  const PointGrid({super.key, required this.points, required this.onChanged, this.valueTitle = 'Result'});
  final List<StabilityPoint> points;
  final ValueChanged<List<StabilityPoint>> onChanged;
  final String valueTitle;

  @override
  Widget build(BuildContext context) => DataGrid(
        columns: [const GridColumn('Time', unit: 'months'), GridColumn(valueTitle)],
        rows: [for (final p in points) [p.t, p.v]],
        addLabel: 'Add row',
        onChanged: (rows) => onChanged([for (final r in rows) StabilityPoint(r[0], r[1])]),
      );
}
