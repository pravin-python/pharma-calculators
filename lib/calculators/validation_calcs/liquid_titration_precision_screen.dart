/// Method precision of a liquid assay by titration: six replicate burette readings of one sample preparation with
/// the blank, titrant factor, molarity ratio and aliquot factor. Direct titration reads dV = B.R. - Blank, back
/// titration dV = Blank - B.R. Engine: liquidTitration.
library;

import 'package:flutter/material.dart';

import '../../engines/liquid_titration.dart';
import '../../ui/ui.dart';
import 'shared_g2/format.dart';
import 'shared_g2/result_widgets.dart';
import 'shared_g2/wire.dart';
import 'shared_g2/wire_widgets.dart';

const _formula = '% Assay = dV x factor x (actual M / theoretical M) x (dilution / aliquot) / (sample wt / density) x LC volume / label claim x 100';

const _replicates = 6;

Map<String, dynamic> _form(String blank, List<String> readings, {String factor = '', String theoM = '', String actualM = '', String sampleWt = '', String density = '', String dilution = '', String mlTaken = '', String lc = '', String claimVol = ''}) => {
      'blank': blank,
      'factor': factor,
      'theoM': theoM,
      'actualM': actualM,
      'sampleWt': sampleWt,
      'density': density,
      'dilution': dilution,
      'mlTaken': mlTaken,
      'lc': lc,
      'claimVol': claimVol,
      'readings': readings,
    };

Map<String, dynamic> _exampleForm(TitrationMethod m) => _form(
      m == TitrationMethod.backTitration ? '24.70' : '0',
      m == TitrationMethod.backTitration ? ['20.80', '20.75', '20.78', '20.82', '20.77', '20.79'] : ['3.90', '3.95', '3.92', '3.88', '3.94', '3.91'],
      factor: '2.916',
      theoM: '0.05',
      actualM: '0.05',
      sampleWt: '5.7',
      density: '1.14',
      dilution: '200',
      mlTaken: '5',
      lc: '400',
      claimVol: '5',
    );

class LiquidTitrationPrecisionScreen extends StatefulWidget {
  const LiquidTitrationPrecisionScreen({super.key, required this.method});
  final TitrationMethod method;

  @override
  State<LiquidTitrationPrecisionScreen> createState() => _State();
}

class _State extends State<LiquidTitrationPrecisionScreen> {
  late final Wire wire = Wire(_exampleForm(widget.method), blank: _form('', List.filled(_replicates, '')));

  bool get _back => widget.method == TitrationMethod.backTitration;
  String get _diffNote => _back ? 'dV = Blank - B.R.' : 'dV = B.R. - Blank';

  @override
  void initState() {
    super.initState();
    wire.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    wire.removeListener(_refresh);
    wire.dispose();
    super.dispose();
  }

  LiquidTitrationResult get _result {
    double? n(String k) => parseNum(wire.text(k));
    return liquidTitration(LiquidTitrationInput(
      method: widget.method,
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
      readings: [for (final v in wire.list('readings')) parseNum(v.toString())],
    ));
  }

  void _example() {
    wire.loadExample();
    showToast(context, 'Example data loaded and calculated.');
  }

  List<List<String>> _setRows(LiquidTitrationResult r) => [
        for (var i = 0; i < r.sets.length; i++)
          [
            'SET-${i + 1}',
            sx(wire.text('readings.$i')),
            parseNum(wire.text('readings.$i')) == null ? '-' : fx(r.sets[i].diff, 3),
            r.sets[i].pct > 0 ? fx(r.sets[i].mgPerMl, 3) : '-',
            r.sets[i].pct > 0 ? fx(r.sets[i].pct, 2) : '-',
          ],
      ];

  Future<void> _export(LiquidTitrationResult r) async {
    if (r.avg <= 0) {
      showToast(context, 'Nothing to export yet - enter the preparation and the burette readings.');
      return;
    }
    String t(String k, [String none = '-']) => wire.text(k).isEmpty ? none : wire.text(k);
    await exportPdf(context, title: 'Liquid Assay by ${_back ? 'Back ' : ''}Titration - Method Precision', sections: [
      PdfSection.keyValue('Preparation ($_diffNote)', [
        ('Blank reading (mL)', t('blank', '0')),
        ('Factor (mg/mL)', t('factor')),
        ('Theoretical / actual molarity (M)', '${t('theoM', '0.05')} / ${t('actualM', '0.05')}'),
        ('Sample wt (g) / density (g/mL)', '${t('sampleWt')} / ${t('density')}'),
        ('Dilution / aliquot (mL)', '${t('dilution')} / ${t('mlTaken')}'),
        ('Label claim (mg) per (mL)', '${t('lc')} per ${t('claimVol')}'),
      ]),
      PdfSection.table('Replicates', ['Set', 'B.R. (mL)', 'dV', 'Assay (mg/mL)', '% Assay'], _setRows(r)),
      PdfSection.keyValue('Precision', [('Average % assay', fx(r.avg, 2)), ('SD', fx(r.sd, 3)), ('% RSD', fx(r.rsd, 2))]),
      PdfSection.text('Formula', _formula),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return CalcScaffold(
      title: 'Method Precision - Liquid Assay by ${_back ? 'Back ' : ''}Titration',
      description: _back ? 'Six-replicate liquid back-titration precision (Blank - Burette)' : 'Six-replicate liquid titration precision with blank, molarity ratio and aliquot factor',
      onExample: _example,
      onClear: wire.clear,
      onExportPdf: () => _export(r),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Section(title: 'Preparation', subtitle: '$_diffNote  |  $_formula', children: [
          FieldWrap([
            WField(wire, 'blank', 'Blank reading (optional)', unit: 'mL'),
            WField(wire, 'factor', 'Factor', unit: 'mg/mL'),
            WField(wire, 'theoM', 'Theoretical molarity (optional)', unit: 'M'),
            WField(wire, 'actualM', 'Actual molarity (optional)', unit: 'M'),
            WField(wire, 'sampleWt', 'Sample wt', unit: 'g'),
            WField(wire, 'density', 'Weight / mL', unit: 'g/mL'),
            WField(wire, 'dilution', 'Dilution volume', unit: 'mL'),
            WField(wire, 'mlTaken', 'Aliquot taken', unit: 'mL'),
            WField(wire, 'lc', 'Label claim', unit: 'mg'),
            WField(wire, 'claimVol', 'LC per X mL', unit: 'mL'),
          ], width: 200),
        ]),
        gap,
        Section(title: 'Burette readings', subtitle: 'One reading per replicate preparation.', children: [
          WCells(wire, 'readings', 'SET'),
        ]),
      ]),
      result: Section(title: 'Result', subtitle: r.avg > 0 ? null : 'Awaiting readings', children: [
        ResultTable(headers: const ['Set', 'B.R. (mL)', 'dV', 'Assay (mg/mL)', '% Assay'], rows: _setRows(r)),
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          SizedBox(width: 160, child: StatTile(label: 'Average % assay', value: r.avg > 0 ? fx(r.avg, 2) : '-', unit: r.avg > 0 ? '%' : null)),
          SizedBox(width: 160, child: StatTile(label: 'SD', value: r.avg > 0 ? fx(r.sd, 3) : '-')),
          SizedBox(width: 160, child: StatTile(label: '% RSD', value: r.avg > 0 ? fx(r.rsd, 2) : '-')),
        ]),
      ]),
    );
  }
}
