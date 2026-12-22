/// Dissolution Profile: % released per time point and vessel from HPLC peak areas, with the working-standard
/// preparation, sample dilution and the drug carried out by withdrawn volumes; mean / min / max / %RSD and a
/// profile chart. Import fills the standard injections (and the vessel grid when whole time points are found).
/// Engine: `engines/dissolution_profile.dart`.
library;

import 'package:flutter/material.dart';

import '../../engines/dissolution_profile.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import '../common/keyed_dropdown.dart';
import '../common/scroll_grid.dart';
import 'profile_results.dart';
import 'std_prep_card.dart';

const unitChoices = [3, 6, 12, 24];
const maxTimePoints = 12;
const maxInjections = 10;

/// Example (paracetamol-like IR tablet, 6 vessels, 4 time points).
const profileExample = (
  media: '900',
  label: '25',
  withdrawn: '10',
  injections: ['1004587', '1015670', '1005374', '1018517', '1017031', '1010173'],
  times: ['10', '20', '30', '45'],
  readings: [
    ['348100', '352300', '341800', '360200', '349700', '355100'],
    ['601400', '612900', '598300', '620500', '607200', '611800'],
    ['811200', '822700', '805600', '830400', '816900', '819300'],
    ['930100', '941500', '925800', '948200', '936400', '939700'],
  ],
);

StdPrepText profileExampleStd() => StdPrepText(wt: '27.81', potency: '99.6', dil1: '100', ml2: '5', dil2: '50');

List<String> _blank(int n) => List.filled(n, '');
List<String> _resize(List<String> v, int n) => v.length >= n ? v.sublist(0, n) : [...v, ..._blank(n - v.length)];
List<List<String>> _grid(int rows, int cols) => List.generate(rows, (_) => _blank(cols));

class DissolutionProfileScreen extends StatefulWidget {
  const DissolutionProfileScreen({super.key});
  @override
  State<DissolutionProfileScreen> createState() => _State();
}

class _State extends State<DissolutionProfileScreen> {
  String media = '', label = '', withdrawn = '';
  StdPrepText std = StdPrepText();
  List<String> injections = _blank(6);
  String sMl1 = '', sDil1 = '', sMl2 = '', sDil2 = '';
  int units = 6;
  List<String> times = _blank(4);
  List<List<String>> readings = _grid(4, 6);

  DissolutionProfileResult get result => dissolutionProfile(DissolutionProfileInput(
        std: std.toEngine(),
        stdReadings: injections.map(parseNum).toList(),
        mediaVolume: parseNum(media),
        labelClaim: parseNum(label),
        sampleMl1: parseNum(sMl1),
        sampleDil1: parseNum(sDil1),
        sampleMl2: parseNum(sMl2),
        sampleDil2: parseNum(sDil2),
        withdrawn: parseNum(withdrawn),
        readings: [for (final r in readings) r.map(parseNum).toList()],
      ));

  void _example() => setState(() {
        media = profileExample.media;
        label = profileExample.label;
        withdrawn = profileExample.withdrawn;
        std = profileExampleStd();
        injections = List.of(profileExample.injections);
        sMl1 = sDil1 = sMl2 = sDil2 = '';
        units = 6;
        times = List.of(profileExample.times);
        readings = [for (final r in profileExample.readings) List.of(r)];
      });

  void _clear() => setState(() {
        media = label = withdrawn = sMl1 = sDil1 = sMl2 = sDil2 = '';
        std = StdPrepText();
        injections = _blank(6);
        units = 6;
        times = _blank(4);
        readings = _grid(4, 6);
      });

  /// Standards -> standard areas; samples -> the vessel grid (time-major) only when they fill whole time points.
  Future<void> _import() async {
    final r = await showImportDialog(context, calculatorName: 'Dissolution Profile');
    if (r == null || !mounted) return;
    final before = (List.of(injections), [for (final x in readings) List.of(x)], List.of(times));
    final stds = [for (final i in r.standards) if (i.area != null) txt(i.area!)];
    final samples = [for (final i in r.samples) if (i.area != null) txt(i.area!)];
    var count = 0;
    setState(() {
      if (stds.isNotEmpty) {
        injections = stds.take(maxInjections).toList();
        count += injections.length;
      }
      if (samples.isNotEmpty && samples.length % units == 0 && samples.length ~/ units <= maxTimePoints) {
        final rows = samples.length ~/ units;
        readings = [for (var t = 0; t < rows; t++) samples.sublist(t * units, (t + 1) * units)];
        times = _resize(times, rows);
        count += samples.length;
      }
    });
    showToast(
      context,
      count == 0 ? 'No standard or whole-time-point sample injections found to fill.' : 'Filled $count values',
      actionLabel: count == 0 ? null : 'Undo',
      onAction: () => setState(() {
        injections = before.$1;
        readings = before.$2;
        times = before.$3;
      }),
    );
  }

  void _setUnits(int n) => setState(() {
        units = n;
        readings = [for (final r in readings) _resize(r, n)];
      });

  void _setTimes(int n) => setState(() {
        times = _resize(times, n);
        readings = n >= readings.length ? [...readings, ..._grid(n - readings.length, units)] : readings.sublist(0, n);
      });

  void _export() {
    final r = result;
    if (!profileHasResult(r)) {
      showToast(context, 'Enter the label claim, the standard and the sample areas to export.');
      return;
    }
    exportPdf(context, title: 'Dissolution Profile Report', sections: profilePdf(r, times, units, label: label, media: media, withdrawn: withdrawn));
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    return CalcScaffold(
      title: 'Dissolution Profile',
      description: '% released per time point with volume and drug replacement',
      onExample: _example,
      onImport: _import,
      onClear: _clear,
      onExportPdf: _export,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(
          title: 'Method',
          subtitle: 'An empty medium volume is taken as 900 mL. The drug removed with each withdrawn sample is added back.',
          child: Wrap(spacing: 14, runSpacing: 14, children: [
            SizedBox(width: 170, child: NumField(label: 'Label claim', unit: 'mg', text: label, onChanged: (v) => setState(() => label = v))),
            SizedBox(width: 170, child: NumField(label: 'Medium volume', unit: 'mL', text: media, hint: '900', onChanged: (v) => setState(() => media = v))),
            SizedBox(width: 170, child: NumField(label: 'Volume withdrawn', unit: 'mL', text: withdrawn, onChanged: (v) => setState(() => withdrawn = v))),
          ]),
        ),
        const SizedBox(height: 16),
        StdPrepCard(std: std, onChanged: () => setState(() {})),
        const SizedBox(height: 16),
        _injections(r),
        const SizedBox(height: 16),
        _samplePrep(),
        const SizedBox(height: 16),
        _sampleAreas(),
        const SizedBox(height: 16),
        ProfileResults(result: r, times: times, units: units),
      ]),
    );
  }

  Widget _injections(DissolutionProfileResult r) => Section(
        title: 'Standard injections',
        subtitle: r.stdAverage > 0 ? 'Mean ${fmt(r.stdAverage, 1)} - % RSD ${fmt(r.stdRsd)}' : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 160,
            child: KeyedDropdown<int>(
              label: 'Injections',
              value: injections.length,
              items: List.generate(maxInjections, (i) => i + 1),
              onChanged: (v) => setState(() => injections = _resize(injections, v ?? 6)),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 14, runSpacing: 14, children: [
            for (var i = 0; i < injections.length; i++)
              SizedBox(width: 150, child: NumField(label: 'Peak area ${i + 1}', text: injections[i], onChanged: (v) => setState(() => injections[i] = v))),
          ]),
        ]),
      );

  Widget _samplePrep() => Section(
        title: 'Sample preparation',
        subtitle: 'Dilution of each withdrawn sample: volume taken and the volume it is made up to, in up to two steps.',
        child: Wrap(spacing: 14, runSpacing: 14, children: [
          SizedBox(width: 150, child: NumField(label: 'Taken 1', unit: 'mL', text: sMl1, onChanged: (v) => setState(() => sMl1 = v))),
          SizedBox(width: 150, child: NumField(label: 'Diluted to 1', unit: 'mL', text: sDil1, onChanged: (v) => setState(() => sDil1 = v))),
          SizedBox(width: 150, child: NumField(label: 'Taken 2', unit: 'mL', text: sMl2, onChanged: (v) => setState(() => sMl2 = v))),
          SizedBox(width: 150, child: NumField(label: 'Diluted to 2', unit: 'mL', text: sDil2, onChanged: (v) => setState(() => sDil2 = v))),
        ]),
      );

  Widget _sampleAreas() => Section(
        title: 'Sample peak areas',
        subtitle: 'Times are labels for the table and chart (any unit). A blank or non-numeric area gives no result for that vessel.',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 14, runSpacing: 14, children: [
            SizedBox(
              width: 190,
              child: KeyedDropdown<int>(
                label: 'Time points',
                value: times.length,
                items: List.generate(maxTimePoints, (i) => i + 1),
                itemLabel: (n) => '$n time point${n == 1 ? '' : 's'}',
                onChanged: (v) => _setTimes(v ?? 4),
              ),
            ),
            SizedBox(width: 190, child: KeyedDropdown<int>(label: 'Vessels', value: units, items: unitChoices, itemLabel: (n) => '$n vessels', onChanged: (v) => _setUnits(v ?? 6))),
          ]),
          const SizedBox(height: 12),
          ScrollGrid(
            indexTitle: 'Pt',
            canEditRows: false,
            columns: [const GridColumn('Time', numeric: false), for (var u = 0; u < units; u++) GridColumn('V${u + 1}')],
            rows: [for (var t = 0; t < times.length; t++) [times[t], ...readings[t]]],
            onChanged: (g) => setState(() {
              times = [for (final r in g) r[0]];
              readings = [for (final r in g) r.sublist(1)];
            }),
          ),
        ]),
      );
}
