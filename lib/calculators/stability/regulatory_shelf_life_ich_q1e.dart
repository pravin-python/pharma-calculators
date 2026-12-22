/// Regulatory Shelf-Life (ICH Q1E): linear regression of stability data with the one-sided 95 % confidence
/// bound; the shelf life is where the bound meets the limit, restricted by the extrapolation rule.
/// Engine: `computeQ1e` in `engines/shelf_life.dart`; the chart shows data, fit, bounds, limit and shelf life.
library;

import 'package:flutter/material.dart';

import '../../engines/shelf_life.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import '../common/keyed_dropdown.dart';
import '../common/xy_chart.dart';
import 'point_grid.dart';

const q1eScenarios = ['accelPass', 'interPass', 'noExtrapolate'];
const q1eScenarioLabels = {
  'accelPass': 'Accelerated passes: up to 2x the data (max +12 months)',
  'interPass': 'Intermediate passes: up to 1.5x the data (max +6 months)',
  'noExtrapolate': 'No extrapolation beyond the observed data',
};

/// Example: an impurity growing towards an NMT 1.0 limit.
const q1eExampleLimit = '1.0';
const q1eExamplePoints = [('0', '0.19'), ('3', '0.30'), ('6', '0.43'), ('9', '0.52'), ('12', '0.66'), ('18', '0.88')];

class RegulatoryShelfLifeScreen extends StatefulWidget {
  const RegulatoryShelfLifeScreen({super.key});
  @override
  State<RegulatoryShelfLifeScreen> createState() => _State();
}

class _State extends State<RegulatoryShelfLifeScreen> {
  String limitType = 'upper', limit = '', scenario = 'accelPass';
  List<StabilityPoint> points = blankPoints(5);

  Q1eResult get result => computeQ1e(Q1eInput(
        limit: limit,
        limitType: limitType,
        scenario: scenario,
        points: [for (final p in points) Q1ePoint(p.t, p.v)],
      ));

  void _example() => setState(() {
        limitType = 'upper';
        limit = q1eExampleLimit;
        scenario = 'accelPass';
        points = pointsOf(q1eExamplePoints);
      });

  void _clear() => setState(() {
        limit = '';
        points = blankPoints(5);
      });

  void _export() {
    final r = result;
    if (!r.ok) {
      showToast(context, 'Enter a limit and at least three time points to export.');
      return;
    }
    exportPdf(context, title: 'Regulatory Shelf-Life (ICH Q1E)', sections: [
      PdfSection.keyValue('Inputs', [('Limit', '${limitType == 'upper' ? 'NMT' : 'NLT'} $limit'), ('Extrapolation rule', q1eScenarioLabels[scenario]!)]),
      PdfSection.table('Data', ['Time (months)', 'Result'], [for (final p in points) if (p.t.isNotEmpty || p.v.isNotEmpty) [p.t.isEmpty ? '0' : p.t, p.v.isEmpty ? '0' : p.v]]),
      PdfSection.keyValue('Regression', [
        ('Intercept (b0)', fmt(r.b0, 5)),
        ('Slope (b1)', fmt(r.b1, 5)),
        ('r2', fmt(r.r2, 5)),
        ('Syx', fmt(r.syx, 5)),
        ('95 % bound reaches the limit at (months)', r.intersectX == null ? 'Not within range' : fmt(r.intersectX, 1)),
        ('Supported shelf life (months)', r.capped == null ? 'Not reached' : fmt(r.capped, 1)),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) => CalcScaffold(
        title: 'Regulatory Shelf-Life (ICH Q1E)',
        description: 'Shelf-life from regression with confidence limits',
        onExample: _example,
        onClear: _clear,
        onExportPdf: _export,
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Section(title: 'Specification & extrapolation', child: Wrap(spacing: 16, runSpacing: 14, crossAxisAlignment: WrapCrossAlignment.end, children: [
            SizedBox(
              width: 200,
              child: KeyedDropdown<String>(
                label: 'Limit type',
                value: limitType,
                items: const ['upper', 'lower'],
                itemLabel: (v) => v == 'upper' ? 'Upper (NMT)' : 'Lower (NLT)',
                onChanged: (v) => setState(() => limitType = v ?? 'upper'),
              ),
            ),
            SizedBox(width: 160, child: NumField(label: 'Limit', text: limit, onChanged: (v) => setState(() => limit = v))),
            SizedBox(
              width: 420,
              child: KeyedDropdown<String>(label: 'Extrapolation', value: scenario, items: q1eScenarios, itemLabel: (k) => q1eScenarioLabels[k]!, onChanged: (v) => setState(() => scenario = v ?? 'accelPass')),
            ),
          ])),
          const SizedBox(height: 16),
          Section(
            title: 'Stability data',
            subtitle: 'At least three time points. A blank time or value is read as 0.',
            child: PointGrid(points: points, onChanged: (p) => setState(() => points = p)),
          ),
        ]),
        result: _result(),
      );

  Widget _result() {
    final r = result;
    final limitNum = parseNum(limit);
    return Section(
      title: 'Result',
      child: !r.ok
          ? const Text('Enter a limit, at least three time points with different times, to see the shelf life.')
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              StatTile(label: 'Supported shelf life', value: r.capped == null ? 'Beyond range' : fmt(r.capped, 1), unit: r.capped == null ? null : 'months'),
              const SizedBox(height: 10),
              KeyValueList([
                KV('95 % bound meets limit', r.intersectX == null ? 'Not within range' : fmt(r.intersectX, 1), unit: r.intersectX == null ? null : 'months'),
                KV('r2', fmt(r.r2, 4)),
                KV('Syx', fmt(r.syx, 4)),
              ]),
              const SizedBox(height: 8),
              Text(
                'y = ${fmt(r.b0, 4)} ${r.b1 < 0 ? '-' : '+'} ${fmt(r.b1.abs(), 4)} t. The shelf life is where the one-sided 95 % confidence bound of the regression crosses the limit, limited by the extrapolation rule.',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              XYChart(
                xLabel: 'Time (months)',
                yLabel: 'Result',
                hLine: limitNum == null ? null : (y: limitNum, label: 'Limit $limit'),
                vLine: r.capped == null ? null : (x: r.capped!, label: '${fmt(r.capped, 1)} mo'),
                series: [
                  ChartSeries(name: 'Data', color: const Color(0xFF0369A1), points: toPairs(r.scatter)),
                  ChartSeries(name: 'Regression', color: const Color(0xFF0F172A), line: toPairs(r.line)),
                  ChartSeries(name: '95 % upper bound', color: const Color(0xFF94A3B8), line: toPairs(r.ciUpper), dashed: true),
                  ChartSeries(name: '95 % lower bound', color: const Color(0xFF94A3B8), line: toPairs(r.ciLower), dashed: true),
                ],
              ),
            ]),
    );
  }
}
