/// Result views of the media addition / change screens: per-medium release summary, overall USP <711> result,
/// profile chart and the PDF sections.
library;

import 'package:flutter/material.dart';

import '../../engines/dissolution_media.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import '../common/xy_chart.dart';

const _mediumColors = [Color(0xFF0369A1), Color(0xFFBE185D), Color(0xFF047857)];
const _stageHeads = ['Time in medium', 'Total time', 'Volume (mL)', 'Reported', 'Mean', 'SD', '% RSD', 'Min', 'Max', 'USP <711>'];

bool mediaHasData(MediaResult r) => r.ok && r.media.any((m) => m.timePoints.any((t) => t.count > 0));

List<List<String>> _stageRows(MediaStageResult m) => [
      for (final t in m.timePoints)
        [fmt(t.timeInMedia), fmt(t.totalTime), fmt(t.volumeAtSampling, 1), t.reportedMean ?? '-', fmt(t.mean), fmt(t.sd), fmt(t.rsd), fmt(t.min), fmt(t.max), t.status ?? '-'],
    ];

List<String> _vesselHeads(int units) => ['Total time', for (var u = 0; u < units; u++) 'V${u + 1}'];
List<List<String>> _vesselRows(MediaStageResult m) => [for (final t in m.timePoints) [fmt(t.totalTime), ...t.releases.map((r) => fmt(r))]];

/// Release summary and per-vessel release of the medium on show.
class MediaStageResults extends StatelessWidget {
  const MediaStageResults({super.key, required this.result, required this.shown, required this.index});
  final MediaResult result;
  final MediaStageResult? shown;
  final int index;

  @override
  Widget build(BuildContext context) => Section(
        title: 'Medium ${index + 1}: release summary',
        child: !result.ok || shown == null || shown!.timePoints.isEmpty
            ? Text(result.error ?? 'Enter time points and areas to see the release.')
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ResultTable(headers: _stageHeads, rows: _stageRows(shown!)),
                const SizedBox(height: 14),
                ResultTable(headers: _vesselHeads(result.units), rows: _vesselRows(shown!)),
              ]),
      );
}

/// Overall USP <711> verdict and the mean release profile across all media.
class MediaOverall extends StatelessWidget {
  const MediaOverall({super.key, required this.result, required this.unitLabel});
  final MediaResult result;
  final String unitLabel;

  @override
  Widget build(BuildContext context) {
    if (!mediaHasData(result)) {
      return Section(title: 'Release profile and USP <711> result', child: Text(result.error ?? 'Enter a label claim, a standard and sample areas to see the profile.'));
    }
    final all = <(double, double)>[];
    final series = <ChartSeries>[];
    for (var mi = 0; mi < result.media.length; mi++) {
      final m = result.media[mi];
      final pts = [for (final t in m.timePoints) if (t.mean != null) (t.totalTime, t.mean!)];
      all.addAll(pts);
      if (pts.isNotEmpty) series.add(ChartSeries(name: m.name.isEmpty ? 'Medium ${mi + 1}' : m.name, color: _mediumColors[mi % 3], points: pts));
    }
    if (all.length > 1) series.add(ChartSeries(name: 'Profile', color: const Color(0x99000000), line: all, dashed: true));
    final status = result.overallStatus;
    final complies = status != null && status.startsWith('Complies');
    return Section(
      title: 'Release profile and USP <711> result',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 12, runSpacing: 12, children: [
          SizedBox(width: 160, child: StatTile(label: 'Vessels', value: '${result.units}')),
          SizedBox(width: 160, child: StatTile(label: 'Media', value: '${result.numMedia}')),
          SizedBox(width: 260, child: StatTile(label: 'Overall', value: status == null ? '-' : (complies ? 'Complies (L1)' : 'L1 not met'), verdict: status == null ? null : (complies ? Verdict.pass : Verdict.fail))),
        ]),
        if (status != null && !complies) Padding(padding: const EdgeInsets.only(top: 10), child: InfoBanner(status, kind: BannerKind.error)),
        const SizedBox(height: 14),
        XYChart(series: series, xLabel: 'Total time ($unitLabel)', yLabel: 'Mean % released'),
      ]),
    );
  }
}

List<PdfSection> mediaPdf(MediaResult r, {required String label, required bool change, required String unitLabel}) => [
      PdfSection.keyValue('Method setup and overall USP <711> result', [
        ('Label claim (mg)', label),
        ('Units tested', '${r.units} vessels'),
        ('Number of media', '${r.numMedia}'),
        ('Time unit', r.timeUnit),
        ('Overall compliance', r.overallStatus ?? '-'),
      ]),
      for (var mi = 0; mi < r.media.length; mi++) ...[
        PdfSection.keyValue('Medium ${mi + 1}: ${r.media[mi].name.isEmpty ? '-' : r.media[mi].name}', [
          (change || mi == 0 ? 'Fresh volume (mL)' : 'Volume added (mL)', fmt(r.media[mi].volInput, 1)),
          ('Volume in vessel (mL)', fmt(r.media[mi].volInVessel, 1)),
          ('Start time', '${fmt(r.media[mi].startTotalTime)} $unitLabel'),
          ('Standard concentration (mg/mL)', fmt(r.media[mi].refStdConc, 6)),
          ('Mean standard area', fmt(r.media[mi].refStdMean, 1)),
          ('Quantified against', 'Medium ${r.media[mi].calcAgainstMedia} standard'),
        ]),
        if (r.media[mi].timePoints.isNotEmpty) ...[
          PdfSection.table('Medium ${mi + 1}: release summary (%)', ['Time', 'Total', 'Mean', 'SD', '% RSD', 'Min', 'Max', 'Status'], [
            for (final t in r.media[mi].timePoints) [fmt(t.timeInMedia), fmt(t.totalTime), t.reportedMean ?? '-', fmt(t.sd), fmt(t.rsd), fmt(t.min), fmt(t.max), t.status ?? '-'],
          ]),
          PdfSection.table('Medium ${mi + 1}: release per vessel (%)', _vesselHeads(r.units), _vesselRows(r.media[mi])),
        ],
      ],
    ];
