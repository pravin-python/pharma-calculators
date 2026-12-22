/// Assay by Titration (Solid): % assay of a solid per sample, in batches, from the titrant volume, blank,
/// titrant factor and the actual / theoretical molarity (engine: titrationAssay).
library;

import 'package:flutter/material.dart';

import '../../engines/titration.dart';
import '../../ui/ui.dart';
import 'common.dart';

const _formula = '% Assay = (actual M / theoretical M) x (V - blank) / weight x factor x 100';

class _Sample {
  _Sample([this.wt = '', this.reading = '']);
  String wt, reading;
}

class _Batch {
  _Batch(int n, {this.factor = '', this.blank = ''}) : samples = List.generate(n, (_) => _Sample());
  String factor, blank;
  List<_Sample> samples;
}

class AssayByTitrationSolid extends StatefulWidget {
  const AssayByTitrationSolid({super.key});

  @override
  State<AssayByTitrationSolid> createState() => _State();
}

class _State extends State<AssayByTitrationSolid> {
  static const _defaultSamples = 2;
  String actualM = '', theoM = '';
  int perBatch = _defaultSamples;
  List<_Batch> batches = [_Batch(_defaultSamples)];

  List<TitrationBatchResult> get _results => titrationAssay(
        parseNum(actualM),
        parseNum(theoM),
        [
          for (final b in batches)
            TitrationBatch(factor: parseNum(b.factor), blank: parseNum(b.blank), samples: [for (final s in b.samples) TitrationSample(wt: parseNum(s.wt), reading: parseNum(s.reading))]),
        ],
      );

  void _example() => setState(() {
        actualM = '0.1012';
        theoM = '0.1';
        perBatch = 2;
        batches = [
          _Batch(2, factor: '4.004', blank: '0.05')
            ..samples = [_Sample('25.12', '6.28'), _Sample('24.98', '6.24')],
        ];
      });

  void _clear() => setState(() {
        actualM = theoM = '';
        perBatch = _defaultSamples;
        batches = [_Batch(_defaultSamples)];
      });

  /// Changing "samples per batch" resizes every batch and keeps what was typed.
  void _resize(String text) {
    final n = (parseNum(text) ?? 1).round().clamp(1, 12);
    setState(() {
      perBatch = n;
      for (final b in batches) {
        b.samples = [for (var i = 0; i < n; i++) i < b.samples.length ? b.samples[i] : _Sample()];
      }
    });
  }

  Future<void> _export(List<TitrationBatchResult> res) => exportPdf(context, title: 'Assay (Titration) Report', sections: [
        PdfSection.keyValue('Configuration', [('Actual molarity (M)', sx(actualM)), ('Theoretical molarity (M)', sx(theoM)), ('Samples per batch', '$perBatch'), ('Formula', _formula)]),
        for (var i = 0; i < batches.length; i++)
          PdfSection.table('Batch ${i + 1} (Factor ${sx(batches[i].factor)} mg/mL, Blank ${batches[i].blank.isEmpty ? '0' : batches[i].blank} mL)', ['Sample', 'Wt (mg)', 'Vol (mL)', '% Assay'], [
            for (var j = 0; j < batches[i].samples.length; j++) ['SET-${j + 1}', sx(batches[i].samples[j].wt), sx(batches[i].samples[j].reading), sx(res[i].results[j])],
            ['Average % Assay', '', '', sx(res[i].avg)],
          ]),
      ]);

  @override
  Widget build(BuildContext context) {
    final res = _results;
    return CalcScaffold(
      title: 'Assay by Titration (Solid)',
      description: 'Titrant factor, blank and % assay of solids',
      onExample: _example,
      onClear: _clear,
      onExportPdf: () => _export(res),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(title: 'Configuration', subtitle: _formula, children: [
          FieldWrap([
            NumField(label: 'Actual molarity', unit: 'M', text: actualM, onChanged: (v) => setState(() => actualM = v)),
            NumField(label: 'Theoretical molarity', unit: 'M', text: theoM, onChanged: (v) => setState(() => theoM = v)),
            NumField(label: 'Samples per batch', text: '$perBatch', onChanged: _resize),
          ]),
        ]),
        for (var bi = 0; bi < batches.length; bi++) ...[
          const SizedBox(height: 14),
          _batchCard(bi, res[bi]),
        ],
        const SizedBox(height: 8),
        TextButton.icon(onPressed: () => setState(() => batches.add(_Batch(perBatch))), icon: const Icon(Icons.add, size: 16), label: const Text('Add another batch')),
      ]),
      result: Section(title: 'Batch averages', children: [
        for (var i = 0; i < res.length; i++) Padding(padding: const EdgeInsets.only(bottom: 8), child: StatTile(label: 'Batch ${i + 1} average', value: res[i].avg.isEmpty ? '-' : res[i].avg, unit: res[i].avg.isEmpty ? null : '%')),
      ]),
    );
  }

  Widget _batchCard(int bi, TitrationBatchResult r) {
    final b = batches[bi];
    return Section(
      title: 'Batch ${bi + 1}',
      subtitle: r.avg.isEmpty ? 'Average % Assay: -' : 'Average % Assay: ${r.avg} %',
      trailing: TextButton.icon(onPressed: batches.length <= 1 ? null : () => setState(() => batches.removeAt(bi)), icon: const Icon(Icons.delete_outline, size: 16), label: const Text('Delete batch')),
      children: [
        FieldWrap([
          NumField(label: 'Factor', unit: 'mg/mL', text: b.factor, onChanged: (v) => setState(() => b.factor = v)),
          NumField(label: 'Blank', unit: 'mL', text: b.blank, onChanged: (v) => setState(() => b.blank = v)),
        ]),
        const SizedBox(height: 12),
        for (var si = 0; si < b.samples.length; si++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              SizedBox(width: 60, child: Padding(padding: const EdgeInsets.only(bottom: 14), child: Text('SET-${si + 1}', style: const TextStyle(fontWeight: FontWeight.w700)))),
              Expanded(child: NumField(label: 'Wt', unit: 'mg', text: b.samples[si].wt, onChanged: (v) => setState(() => b.samples[si].wt = v))),
              const SizedBox(width: 12),
              Expanded(child: NumField(label: 'Vol', unit: 'mL', text: b.samples[si].reading, onChanged: (v) => setState(() => b.samples[si].reading = v))),
              const SizedBox(width: 12),
              SizedBox(width: 90, child: Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(r.results[si].isEmpty ? '-' : '${r.results[si]} %', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)))),
            ]),
          ),
      ],
    );
  }
}
