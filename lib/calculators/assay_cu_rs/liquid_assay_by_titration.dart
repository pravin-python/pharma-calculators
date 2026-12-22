/// Liquid Assay by Titration: % assay of a liquid by direct or back titration, per batch of replicate burette
/// readings, with sample weight / density, aliquot, label claim and the average / SD / %RSD (engine: liquidTitration).
library;

import 'package:flutter/material.dart';

import '../../engines/liquid_titration.dart';
import '../../ui/ui.dart';
import 'common.dart';

const _formula = '% Assay = dV x factor x (actual M / theoretical M) x (dilution / aliquot) / (sample wt / density) x LC volume / label claim x 100';
const _diffNote = {TitrationMethod.directTitration: 'dV = B.R. - Blank', TitrationMethod.backTitration: 'dV = Blank - B.R.'};

class _Batch {
  _Batch(this.name, int n) : readings = blanks(n);
  String name;
  final Map<String, String> f = {for (final k in _fields.keys) k: ''};
  List<String> readings;
}

/// Field key -> (label, unit).
const _fields = <String, (String, String)>{
  'blank': ('Blank reading', 'mL'),
  'factor': ('Factor', 'mg/mL'),
  'theoM': ('Theoretical molarity', 'M'),
  'actualM': ('Actual molarity', 'M'),
  'sampleWt': ('Sample wt', 'g'),
  'density': ('Weight / mL', 'g/mL'),
  'dilution': ('Dilution volume', 'mL'),
  'mlTaken': ('Aliquot taken', 'mL'),
  'lc': ('Label claim', 'mg'),
  'claimVol': ('LC per X mL', 'mL'),
};

class LiquidAssayByTitration extends StatefulWidget {
  const LiquidAssayByTitration({super.key});

  @override
  State<LiquidAssayByTitration> createState() => _State();
}

class _State extends State<LiquidAssayByTitration> {
  static const _replicates = 3;
  TitrationMethod method = TitrationMethod.directTitration;
  List<_Batch> batches = [_Batch('Batch 1', _replicates)];

  LiquidTitrationResult _calc(_Batch b) {
    double? n(String k) => parseNum(b.f[k]);
    return liquidTitration(LiquidTitrationInput(
      method: method,
      blank: n('blank'),
      factor: n('factor'),
      dilution: n('dilution'),
      mlTaken: n('mlTaken'),
      theoM: n('theoM'),
      actualM: n('actualM'),
      sampleWt: n('sampleWt'),
      density: n('density'),
      lc: n('lc'),
      claimVol: n('claimVol'),
      readings: [for (final r in b.readings) parseNum(r)],
    ));
  }

  void _example() => setState(() {
        final back = method == TitrationMethod.backTitration;
        batches = [
          _Batch('Batch 1', _replicates)
            ..f.addAll({'blank': back ? '24.70' : '0', 'factor': '2.916', 'theoM': '0.05', 'actualM': '0.05', 'sampleWt': '5.7', 'density': '1.14', 'dilution': '200', 'mlTaken': '5', 'lc': '400', 'claimVol': '5'})
            ..readings = (back ? ['20.80', '20.75', '20.78'] : ['3.90', '3.95', '3.92']),
        ];
      });

  void _clear() => setState(() => batches = [_Batch('Batch 1', _replicates)]);

  Future<void> _export(List<LiquidTitrationResult> res) => exportPdf(context, title: 'Liquid Assay by Titration Report', sections: [
        PdfSection.text('Method', '${method == TitrationMethod.directTitration ? 'Direct' : 'Back'} titration: ${_diffNote[method]}.\n$_formula'),
        for (var i = 0; i < batches.length; i++) ...[
          PdfSection.keyValue(batches[i].name, [for (final e in _fields.entries) ('${e.value.$1} (${e.value.$2})', sx(batches[i].f[e.key]))]),
          PdfSection.table('${batches[i].name} - replicates', ['Set', 'B.R. (mL)', 'dV', 'Assay (mg/mL)', '% Assay'], [
            for (var j = 0; j < res[i].sets.length; j++)
              ['SET-${j + 1}', sx(batches[i].readings[j]), fx(res[i].sets[j].diff, 3), res[i].sets[j].pct > 0 ? fx(res[i].sets[j].mgPerMl, 3) : '-', res[i].sets[j].pct > 0 ? fx(res[i].sets[j].pct, 2) : '-'],
            ['Average / SD / % RSD', '', '', '', res[i].avg > 0 ? '${fx(res[i].avg, 2)} / ${fx(res[i].sd, 3)} / ${fx(res[i].rsd, 2)}' : '-'],
          ]),
        ],
      ]);

  @override
  Widget build(BuildContext context) {
    final res = [for (final b in batches) _calc(b)];
    return CalcScaffold(
      title: 'Liquid Assay by Titration',
      description: 'Assay of liquids by volume or weight, with density',
      onExample: _example,
      onClear: _clear,
      onExportPdf: () => _export(res),
      tabs: TabsBar(
        tabs: const ['Direct titration', 'Back titration'],
        index: method.index,
        onChanged: (i) => setState(() => method = TitrationMethod.values[i]),
      ),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${_diffNote[method]}  |  $_formula', style: const TextStyle(fontSize: 12)),
        for (var bi = 0; bi < batches.length; bi++) ...[const SizedBox(height: 14), _batchCard(bi, res[bi])],
        const SizedBox(height: 8),
        TextButton.icon(onPressed: () => setState(() => batches.add(_Batch('Batch ${batches.length + 1}', _replicates))), icon: const Icon(Icons.add, size: 16), label: const Text('Add batch')),
      ]),
      result: Section(title: 'Batch averages', children: [
        for (var i = 0; i < res.length; i++)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: StatTile(label: '${batches[i].name} average', value: res[i].avg > 0 ? fx(res[i].avg, 2) : '-', unit: res[i].avg > 0 ? '%' : null)),
      ]),
    );
  }

  Widget _batchCard(int bi, LiquidTitrationResult r) {
    final b = batches[bi];
    return Section(
      title: b.name,
      subtitle: r.avg > 0 ? 'Average % assay ${fx(r.avg, 2)} | SD ${fx(r.sd, 3)} | % RSD ${fx(r.rsd, 2)}' : 'Awaiting readings',
      trailing: TextButton.icon(onPressed: batches.length <= 1 ? null : () => setState(() => batches.removeAt(bi)), icon: const Icon(Icons.delete_outline, size: 16), label: const Text('Delete batch')),
      children: [
        FieldWrap([
          for (final e in _fields.entries) NumField(label: e.value.$1, unit: e.value.$2, text: b.f[e.key]!, onChanged: (v) => setState(() => b.f[e.key] = v)),
        ]),
        const SizedBox(height: 14),
        for (var ri = 0; ri < b.readings.length; ri++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              SizedBox(width: 60, child: Padding(padding: const EdgeInsets.only(bottom: 14), child: Text('SET-${ri + 1}', style: const TextStyle(fontWeight: FontWeight.w700)))),
              Expanded(flex: 2, child: NumField(label: 'B.R.', unit: 'mL', text: b.readings[ri], onChanged: (v) => setState(() => b.readings[ri] = v))),
              const SizedBox(width: 12),
              Expanded(child: _calcCell('dV', parseNum(b.readings[ri]) == null ? '-' : fx(r.sets[ri].diff, 3))),
              Expanded(child: _calcCell('mg/mL', r.sets[ri].pct > 0 ? fx(r.sets[ri].mgPerMl, 3) : '-')),
              Expanded(child: _calcCell('% Assay', r.sets[ri].pct > 0 ? fx(r.sets[ri].pct, 2) : '-', bold: true)),
            ]),
          ),
        RowButtons(addLabel: 'Add replicate', onAdd: () => setState(() => b.readings.add('')), onRemove: b.readings.length > 1 ? () => setState(() => b.readings.removeLast()) : null),
      ],
    );
  }

  Widget _calcCell(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.only(left: 8, bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
        ]),
      );
}
