/// Shared screen of the two multi-media dissolution calculators. [MediaMode] decides the wording and the engine
/// mode: media addition (hours, drug carried forward in the same vessel) or media change (minutes, fresh volume
/// per stage with optional carry-forward of the earlier release). Engine: `engines/dissolution_media.dart`.
library;

import 'package:flutter/material.dart';

import '../../engines/dissolution_media.dart';
import '../../ui/ui.dart';
import '../common/keyed_dropdown.dart';
import 'media_model.dart';
import 'media_results.dart';
import 'media_stage_form.dart';

enum MediaMode { addition, change }

const vesselChoices = [6, 12];
const mediaCountChoices = [2, 3];

class MediaScreen extends StatefulWidget {
  const MediaScreen({super.key, required this.mode});
  final MediaMode mode;
  @override
  State<MediaScreen> createState() => _State();
}

class _State extends State<MediaScreen> {
  String label = '', dp = '0';
  int units = 6, active = 0;
  late int numMedia = change ? 2 : 3;
  List<StageText> stages = blankStages(6);

  bool get change => widget.mode == MediaMode.change;
  String get timeUnit => change ? 'Minutes' : 'Hours';
  String get unitLabel => change ? 'min' : 'hr';

  MediaResult get result => calculateMedia(mediaInput(
        mode: change ? modeChange : modeAddition, label: label, units: units, numMedia: numMedia, timeUnit: timeUnit, dp: dp, stages: stages));

  void _example() => setState(() {
        final ex = change ? mediaChangeExample : mediaAdditionExample;
        label = ex.label;
        dp = '0';
        units = 6;
        numMedia = ex.numMedia;
        stages = ex.build();
        active = 0;
      });

  void _clear() => setState(() {
        label = '';
        dp = '0';
        units = 6;
        numMedia = change ? 2 : 3;
        stages = blankStages(6);
        active = 0;
      });

  void _setUnits(int n) => setState(() {
        units = n;
        for (final s in stages) {
          for (final t in s.tps) {
            t.areas = resizeList(t.areas, n);
          }
        }
      });

  void _export() {
    final r = result;
    if (!mediaHasData(r)) {
      showToast(context, 'Enter a label claim, a standard and sample areas to export.');
      return;
    }
    exportPdf(
      context,
      title: change ? 'Dissolution by HPLC - Media Change Report' : 'Dissolution by HPLC - Media Addition Report',
      sections: mediaPdf(r, label: label, change: change, unitLabel: unitLabel),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    final shown = r.ok && r.media.isNotEmpty ? r.media[active.clamp(0, r.media.length - 1)] : null;
    final tabs = [for (var i = 0; i < numMedia; i++) stages[i].name.trim().isNotEmpty ? '${i + 1}. ${stages[i].name}' : 'Medium ${i + 1}'];
    return CalcScaffold(
      title: change ? 'Media Change — Dissolution' : 'Media Addition — Dissolution',
      description: change
          ? '2–3 stage media change (fresh volume per stage) with earlier-stage carry-forward option & USP <711>'
          : 'Sequential 2–3 media addition to the same vessel with drug carry-forward & USP <711>',
      onExample: _example,
      onClear: _clear,
      onExportPdf: _export,
      tabs: TabsBar(tabs: tabs, index: active, onChanged: (i) => setState(() => active = i)),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _setup(r),
        const SizedBox(height: 16),
        MediaStageForm(
          key: ValueKey('stage-$active'),
          stage: stages[active],
          index: active,
          numMedia: numMedia,
          units: units,
          change: change,
          unitLabel: unitLabel,
          shown: shown,
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 16),
        MediaStageResults(result: r, shown: shown, index: active),
        const SizedBox(height: 16),
        MediaOverall(result: r, unitLabel: unitLabel),
      ]),
    );
  }

  Widget _setup(MediaResult r) => Section(
        title: 'Method setup',
        subtitle: 'Time unit: ${timeUnit.toLowerCase()}.',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 14, runSpacing: 14, children: [
            SizedBox(width: 160, child: NumField(label: 'Label claim', unit: 'mg', text: label, onChanged: (v) => setState(() => label = v))),
            SizedBox(width: 110, child: NumField(label: 'Decimals', text: dp, onChanged: (v) => setState(() => dp = v))),
            SizedBox(width: 160, child: KeyedDropdown<int>(label: 'Vessels', value: units, items: vesselChoices, itemLabel: (n) => '$n vessels', onChanged: (v) => _setUnits(v ?? 6))),
            SizedBox(
              width: 160,
              child: KeyedDropdown<int>(
                label: 'Media',
                value: numMedia,
                items: mediaCountChoices,
                itemLabel: (n) => '$n media',
                onChanged: (v) => setState(() {
                  numMedia = v ?? 3;
                  if (active >= numMedia) active = numMedia - 1;
                }),
              ),
            ),
          ]),
          if (!r.ok && label.trim().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: InfoBanner(r.error!, kind: BannerKind.error)),
        ]),
      );
}
