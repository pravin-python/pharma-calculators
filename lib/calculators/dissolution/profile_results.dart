/// Result views of the dissolution profile screen: standard summary, % released table, profile chart, PDF.
library;

import 'package:flutter/material.dart';

import '../../engines/dissolution_profile.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import '../common/xy_chart.dart';

const _vesselColors = [Color(0xFF0369A1), Color(0xFFBE185D), Color(0xFF047857), Color(0xFFB45309), Color(0xFF6D28D9), Color(0xFF0F766E), Color(0xFFB91C1C), Color(0xFF4D7C0F)];

bool profileHasResult(DissolutionProfileResult r) => r.results.any((row) => row.any((v) => v != 0));

/// Label of a time point: the typed time, or `T1`, `T2`... when blank.
String timeLabel(List<String> times, int i) => times[i].trim().isNotEmpty ? times[i].trim() : 'T${i + 1}';

List<String> _heads(int units) => ['Time', for (var u = 0; u < units; u++) 'V${u + 1}', 'Mean', 'Min', 'Max', '% RSD'];

List<List<String>> _rows(DissolutionProfileResult r, List<String> times, int units) => [
      for (var t = 0; t < r.results.length; t++)
        [
          timeLabel(times, t),
          for (final v in r.results[t]) v != 0 ? fmt(v, 1) : '-',
          fmt(r.stats[t].avg, 1),
          fmt(r.stats[t].min, 1),
          fmt(r.stats[t].max, 1),
          fmt(r.stats[t].rsd, 1),
        ],
    ];

class ProfileResults extends StatelessWidget {
  const ProfileResults({super.key, required this.result, required this.times, required this.units});
  final DissolutionProfileResult result;
  final List<String> times;
  final int units;

  @override
  Widget build(BuildContext context) {
    if (!profileHasResult(result)) {
      return const Section(title: '% released', child: Text('Enter the label claim, the standard and the sample areas to see the profile.'));
    }
    final xs = [for (var i = 0; i < times.length; i++) parseNum(times[i]) ?? (i + 1).toDouble()];
    final numeric = times.every((t) => parseNum(t) != null);
    final series = <ChartSeries>[
      for (var u = 0; u < units; u++)
        () {
          final pts = [for (var t = 0; t < result.results.length; t++) if (result.results[t][u] != 0) (xs[t], result.results[t][u])];
          return ChartSeries(name: 'Vessel ${u + 1}', color: _vesselColors[u % _vesselColors.length], points: pts, line: pts);
        }(),
    ].where((s) => s.points.isNotEmpty).toList();
    final avg = [for (var t = 0; t < result.stats.length; t++) if (result.stats[t].avg != 0) (xs[t], result.stats[t].avg)];
    if (avg.isNotEmpty) series.add(ChartSeries(name: 'Mean', color: const Color(0xFF000000), points: avg, line: avg, dashed: true));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Section(title: '% released', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 12, runSpacing: 12, children: [
          SizedBox(width: 200, child: StatTile(label: 'Std conc (mg/mL)', value: fmt(result.conc, 5))),
          SizedBox(width: 200, child: StatTile(label: 'Std mean area', value: fmt(result.stdAverage, 0))),
          SizedBox(width: 200, child: StatTile(label: 'Std % RSD', value: fmt(result.stdRsd))),
        ]),
        const SizedBox(height: 12),
        ResultTable(headers: _heads(units), rows: _rows(result, times, units)),
      ])),
      const SizedBox(height: 16),
      Section(title: 'Dissolution profile', child: XYChart(series: series, xLabel: numeric ? 'Time' : 'Time point', yLabel: '% released')),
    ]);
  }
}

List<PdfSection> profilePdf(DissolutionProfileResult r, List<String> times, int units, {required String label, required String media, required String withdrawn}) => [
      PdfSection.keyValue('Method', [
        ('Label claim (mg)', label),
        ('Medium volume (mL)', media.isEmpty ? '900' : media),
        ('Volume withdrawn (mL)', withdrawn.isEmpty ? '0' : withdrawn),
        ('Standard concentration (mg/mL)', fmt(r.conc, 6)),
        ('Mean standard area', fmt(r.stdAverage, 1)),
        ('Standard % RSD', fmt(r.stdRsd)),
      ]),
      PdfSection.table('% released per vessel', _heads(units), _rows(r, times, units)),
    ];
