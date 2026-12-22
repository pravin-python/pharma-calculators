/// Friability & Hardness (USP <1216>): friability % against an NMT limit, and mean / SD / %RSD / min / max of
/// tablet hardness readings. Two tabs, live results from `engines/weighing.dart`.
library;

import 'package:flutter/material.dart';

import '../../engines/weighing.dart';
import '../../ui/ui.dart';
import '../common/format.dart';

const String friabilityFormula = 'Friability (%) = (W1 - W2) / W1 x 100';
const String defaultFriabilityLimit = '1.0';

/// Example data: a friability run and six hardness readings.
const exampleW1 = '6.5120';
const exampleW2 = '6.4890';
const exampleReadings = ['52', '55', '48', '51', '54', '50'];

class FriabilityAndHardnessScreen extends StatefulWidget {
  const FriabilityAndHardnessScreen({super.key});
  @override
  State<FriabilityAndHardnessScreen> createState() => _State();
}

class _State extends State<FriabilityAndHardnessScreen> {
  int tab = 0;
  String w1 = '', w2 = '', limit = defaultFriabilityLimit;
  List<String> readings = ['', '', ''];

  FriabilityResult get fr => friability(parseNum(w1), parseNum(w2), parseNum(limit));
  HardnessResult get hd => hardness(readings.map(parseNum).toList());

  void _example() => setState(() {
        if (tab == 0) {
          w1 = exampleW1;
          w2 = exampleW2;
          limit = defaultFriabilityLimit;
        } else {
          readings = List.of(exampleReadings);
        }
      });

  void _clear() => setState(() {
        if (tab == 0) {
          w1 = w2 = '';
          limit = defaultFriabilityLimit;
        } else {
          readings = ['', '', ''];
        }
      });

  void _export() {
    final sections = tab == 0 ? _friabilityPdf() : _hardnessPdf();
    if (sections.isEmpty) {
      showToast(context, tab == 0 ? 'Enter the weights to export.' : 'Enter at least one hardness reading to export.');
      return;
    }
    exportPdf(context, title: tab == 0 ? 'Friability Report' : 'Hardness Report', sections: sections);
  }

  List<PdfSection> _friabilityPdf() {
    final r = fr;
    if (!r.ok) return [];
    return [
      PdfSection.keyValue('Friability (USP <1216>)', [
        ('Initial weight, W1', '$w1 g'),
        ('Final weight, W2', '$w2 g'),
        ('Weight loss (W1 - W2)', '${fmt(r.loss, 4)} g'),
        ('NMT limit', '$limit %'),
      ]),
      PdfSection.keyValue('Result', [('Friability', '${fmt(r.result, 3)} %'), ('Conclusion', r.pass! ? 'Passes' : 'Fails')]),
      PdfSection.text('Formula', friabilityFormula),
    ];
  }

  List<PdfSection> _hardnessPdf() {
    final h = hd;
    if (!h.ok) return [];
    return [
      PdfSection.table('Tablet hardness readings (N / kp)', ['Reading', 'Hardness'],
          [for (var i = 0; i < readings.length; i++) if (parseNum(readings[i]) != null) ['${i + 1}', readings[i]]]),
      PdfSection.keyValue('Hardness statistical summary', [
        ('Readings (n)', '${h.n}'),
        ('Mean (average)', fmt(h.mean)),
        ('Standard deviation (SD)', fmt(h.sd)),
        ('% RSD', '${fmt(h.rsd)} %'),
        ('Minimum', fmt(h.min)),
        ('Maximum', fmt(h.max)),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) => CalcScaffold(
        title: 'Friability & Hardness',
        description: 'Friability % and hardness statistics',
        onExample: _example,
        onClear: _clear,
        onExportPdf: _export,
        tabs: TabsBar(tabs: const ['Friability', 'Hardness'], index: tab, onChanged: (i) => setState(() => tab = i)),
        body: tab == 0 ? _friabilityInputs() : _hardnessInputs(),
        result: tab == 0 ? _friabilityResult() : _hardnessResult(),
      );

  Widget _friabilityInputs() => Section(title: 'Friability (USP <1216>)', subtitle: friabilityFormula, children: [
        NumField(label: 'Initial weight of tablets (W1)', unit: 'g', text: w1, hint: 'e.g. 6.5120', onChanged: (v) => setState(() => w1 = v)),
        const SizedBox(height: 14),
        NumField(label: 'Final weight after tumbling (W2)', unit: 'g', text: w2, hint: 'e.g. 6.4890', onChanged: (v) => setState(() => w2 = v)),
        const SizedBox(height: 14),
        NumField(label: 'Limit (NMT)', unit: '%', text: limit, onChanged: (v) => setState(() => limit = v)),
      ]);

  Widget _friabilityResult() {
    final r = fr;
    return Section(
      title: 'Result',
      child: !r.ok
          ? const Text('Enter a positive initial weight, the final weight and the limit to see the result.')
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              StatTile(label: 'Weight loss (W1 - W2)', value: fmt(r.loss, 4), unit: 'g'),
              const SizedBox(height: 10),
              StatTile(label: 'Friability', value: fmt(r.result, 3), unit: '%', verdict: r.pass! ? Verdict.pass : Verdict.fail),
              const SizedBox(height: 10),
              InfoBanner(
                r.pass! ? 'Friability is within the limit (NMT $limit %).' : 'Friability is outside the limit (NMT $limit %).',
                kind: r.pass! ? BannerKind.success : BannerKind.error,
              ),
            ]),
    );
  }

  Widget _hardnessInputs() => Section(title: 'Tablet hardness readings (N or kp)', children: [
        DataGrid(
          columns: const [GridColumn('Hardness')],
          rows: [for (final r in readings) [r]],
          indexTitle: 'Tablet',
          addLabel: 'Add tablet',
          onChanged: (rows) => setState(() => readings = [for (final r in rows) r[0]]),
        ),
      ]);

  Widget _hardnessResult() {
    final h = hd;
    return Section(
      title: 'Statistics',
      child: !h.ok
          ? const Text('Enter at least one hardness reading.')
          : KeyValueList([
              KV('Mean (average)', fmt(h.mean), bold: true),
              KV('Standard deviation (SD)', fmt(h.sd)),
              KV('% RSD', fmt(h.rsd), unit: '%'),
              KV('Readings', '${h.n}'),
              KV('Minimum', fmt(h.min)),
              KV('Maximum', fmt(h.max)),
            ]),
    );
  }
}
