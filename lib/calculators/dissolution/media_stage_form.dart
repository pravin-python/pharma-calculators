/// Input cards for one medium of the media addition / change screens: volumes and times, working standard with
/// bracketing standards, and the time-point / vessel area grid.
library;

import 'package:flutter/material.dart';

import '../../engines/dissolution_media.dart';
import '../../ui/ui.dart';
import '../common/dilution_table.dart';
import '../common/format.dart';
import '../common/keyed_dropdown.dart';
import '../common/scroll_grid.dart';
import 'media_model.dart';

class MediaStageForm extends StatelessWidget {
  const MediaStageForm({
    super.key,
    required this.stage,
    required this.index,
    required this.numMedia,
    required this.units,
    required this.change,
    required this.unitLabel,
    required this.shown,
    required this.onChanged,
  });
  final StageText stage;
  final int index;
  final int numMedia, units;
  final bool change;
  final String unitLabel;

  /// The engine's result for this medium (null while the setup is invalid).
  final MediaStageResult? shown;
  final VoidCallback onChanged;

  void _set(void Function() f) {
    f();
    onChanged();
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _volumes(),
        const SizedBox(height: 16),
        _standard(),
        const SizedBox(height: 16),
        _timePoints(),
      ]);

  Widget _volumes() {
    final s = stage;
    return Section(
      title: 'Medium ${index + 1}: volumes and times',
      subtitle: shown?.volInVessel == null ? null : 'Volume in vessel ${fmt(shown!.volInVessel, 1)} mL',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 14, runSpacing: 14, children: [
          SizedBox(width: 220, child: LabeledField(label: 'Medium name', value: s.name, onChanged: (v) => _set(() => s.name = v))),
          SizedBox(width: 150, child: NumField(label: change || index == 0 ? 'Volume' : 'Volume added', unit: 'mL', text: s.volume, onChanged: (v) => _set(() => s.volume = v))),
          SizedBox(width: 150, child: NumField(label: 'Withdrawn', unit: 'mL', text: s.withdrawn, onChanged: (v) => _set(() => s.withdrawn = v))),
          SizedBox(width: 150, child: NumField(label: 'Start time', unit: unitLabel, text: s.start, hint: index > 0 ? 'after previous' : '0', onChanged: (v) => _set(() => s.start = v))),
          SizedBox(width: 150, child: NumField(label: 'Sample taken', unit: 'mL', text: s.dilTaken, onChanged: (v) => _set(() => s.dilTaken = v))),
          SizedBox(width: 150, child: NumField(label: 'Diluted to', unit: 'mL', text: s.dilTo, onChanged: (v) => _set(() => s.dilTo = v))),
        ]),
        SwitchField(label: 'Withdrawn volume replaced', value: s.replace, onChanged: (v) => _set(() => s.replace = v)),
        if (change && index > 0) SwitchField(label: 'Carry forward earlier release', value: s.carry, onChanged: (v) => _set(() => s.carry = v)),
      ]),
    );
  }

  Widget _standard() {
    final s = stage;
    Widget areas(String prefix, List<String> list) => Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < list.length; i++) SizedBox(width: 130, child: NumField(label: '$prefix ${i + 1}', text: list[i], onChanged: (v) => _set(() => list[i] = v))),
        ]);
    final rsds = [for (final r in shown?.ownBktRsds ?? const <double?>[]) if (r != null) '${r.toStringAsFixed(2)}%'];
    return Section(
      title: 'Medium ${index + 1}: standard',
      subtitle: shown?.ownStdConc == null ? 'Leave this blank to quantify against another medium\'s standard.' : 'Standard concentration ${fmt(shown!.ownStdConc, 6)} mg/mL',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 14, runSpacing: 14, children: [
          SizedBox(width: 130, child: NumField(label: 'Potency', unit: '%', text: s.potency, onChanged: (v) => _set(() => s.potency = v))),
          SizedBox(width: 130, child: NumField(label: 'Mol. wt (base)', text: s.mwBase, onChanged: (v) => _set(() => s.mwBase = v))),
          SizedBox(width: 130, child: NumField(label: 'Mol. wt (salt)', text: s.mwSalt, onChanged: (v) => _set(() => s.mwSalt = v))),
          SizedBox(width: 130, child: NumField(label: 'Std weight', unit: 'mg', text: s.stdWt, onChanged: (v) => _set(() => s.stdWt = v))),
          SizedBox(width: 130, child: NumField(label: 'Made up to', unit: 'mL', text: s.stdDil1, onChanged: (v) => _set(() => s.stdDil1 = v))),
        ]),
        const SizedBox(height: 14),
        DilutionTable(aTitle: 'Taken (mL)', bTitle: 'Diluted to (mL)', steps: [
          DilutionStep('Dilution 1', s.ml2, s.dil2, (v) => _set(() => s.ml2 = v), (v) => _set(() => s.dil2 = v)),
          DilutionStep('Dilution 2', s.ml3, s.dil3, (v) => _set(() => s.ml3 = v), (v) => _set(() => s.dil3 = v)),
          DilutionStep('Dilution 3', s.ml4, s.dil4, (v) => _set(() => s.ml4 = v), (v) => _set(() => s.dil4 = v)),
        ]),
        const SizedBox(height: 14),
        areas('Std', s.stdAreas),
        if (shown?.ownStdMean != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Mean ${fmt(shown!.ownStdMean, 1)} - % RSD ${fmt(shown!.ownStdRsd)}', style: const TextStyle(fontSize: 12))),
        const SizedBox(height: 14),
        areas('Bracket', s.bktAreas),
        if (rsds.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('% RSD with bracketing standard: ${rsds.join(' - ')}', style: const TextStyle(fontSize: 12))),
        const SizedBox(height: 14),
        SizedBox(
          width: 260,
          child: KeyedDropdown<int>(
            label: 'Quantified against',
            value: s.calcAgainst.clamp(1, numMedia),
            items: List.generate(numMedia, (i) => i + 1),
            itemLabel: (i) => 'Medium $i standard',
            onChanged: (v) => _set(() => s.calcAgainst = v ?? index + 1),
          ),
        ),
      ]),
    );
  }

  Widget _timePoints() => Section(
        title: 'Medium ${index + 1}: time points and sample areas',
        subtitle: 'A row with no time in medium is ignored. NLT / NMT are per-vessel limits for the USP <711> L1 check.',
        child: ScrollGrid(
          indexTitle: 'Pt',
          addLabel: 'Add time point',
          maxRows: 30,
          columns: [GridColumn('Time', unit: unitLabel), const GridColumn('NLT %'), const GridColumn('NMT %'), for (var u = 0; u < units; u++) GridColumn('V${u + 1}')],
          rows: [for (final t in stage.tps) [t.time, t.nlt, t.nmt, ...t.areas]],
          onChanged: (g) => _set(() => stage.tps = [
                for (final r in g) TpText(time: r[0], nlt: r[1], nmt: r[2], areas: resizeList(r.length > 3 ? r.sublist(3) : const [], units)),
              ]),
        ),
      );
}
