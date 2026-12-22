/// Shared three-weighing screen behind Loss on Drying and Residue on Ignition: empty crucible (W1), crucible +
/// sample (W2) and a third weighing (W3) after drying or ignition. The two calculators differ only in the
/// W3 label, the formula and the derived weights, described by a [CrucibleKind].
library;

import 'package:flutter/material.dart';

import '../../engines/weighing.dart';
import '../../ui/ui.dart';
import '../common/format.dart';

class CrucibleKind {
  const CrucibleKind({
    required this.name,
    required this.description,
    required this.w3Label,
    required this.formula,
    required this.example,
    required this.compute,
    required this.derivedRows,
  });
  final String name;
  final String description;
  final String w3Label;
  final String formula;

  /// Example W1, W2, W3.
  final (String, String, String) example;
  final WeighingResult Function(double? w1, double? w2, double? w3) compute;

  /// Label / value pairs of the derived weights (g) shown above the result.
  final List<(String, double?)> Function(WeighingResult r) derivedRows;
}

class CrucibleWeighingScreen extends StatefulWidget {
  const CrucibleWeighingScreen(this.kind, {super.key});
  final CrucibleKind kind;
  @override
  State<CrucibleWeighingScreen> createState() => _CrucibleWeighingScreenState();
}

class _CrucibleWeighingScreenState extends State<CrucibleWeighingScreen> {
  String w1 = '', w2 = '', w3 = '';

  CrucibleKind get k => widget.kind;
  bool get _allEntered => w1.isNotEmpty && w2.isNotEmpty && w3.isNotEmpty;
  WeighingResult get _r => k.compute(parseNum(w1), parseNum(w2), parseNum(w3));

  void _example() => setState(() {
        w1 = k.example.$1;
        w2 = k.example.$2;
        w3 = k.example.$3;
      });
  void _clear() => setState(() => w1 = w2 = w3 = '');

  void _export() {
    final r = _r;
    if (!r.ok) {
      showToast(context, 'Enter the three weighings to export.');
      return;
    }
    exportPdf(context, title: '${k.name} Report', sections: [
      PdfSection.keyValue('Measurements', [
        ('Empty crucible weight (W1)', '$w1 g'),
        ('Crucible + sample weight (W2)', '$w2 g'),
        ('${k.w3Label} weight (W3)', '$w3 g'),
        for (final (l, v) in k.derivedRows(r)) (l, '${fmt(v, 4)} g'),
      ]),
      PdfSection.keyValue('Result', [(k.name, '${fmt(r.result, 3)} %')]),
      PdfSection.text('Formula', k.formula),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final r = _r;
    return CalcScaffold(
      title: k.name,
      description: k.description,
      onExample: _example,
      onClear: _clear,
      onExportPdf: r.ok ? _export : null,
      body: Section(title: 'Crucible & sample weights', subtitle: k.formula, child: Column(children: [
        NumField(label: 'Empty crucible weight (W1)', unit: 'g', text: w1, hint: 'e.g. 24.5120', onChanged: (v) => setState(() => w1 = v)),
        const SizedBox(height: 14),
        NumField(label: 'Crucible + sample weight (W2)', unit: 'g', text: w2, hint: 'e.g. 25.5120', onChanged: (v) => setState(() => w2 = v)),
        const SizedBox(height: 14),
        NumField(label: '${k.w3Label} (W3)', unit: 'g', text: w3, hint: 'e.g. 25.4820', onChanged: (v) => setState(() => w3 = v)),
      ])),
      result: Section(title: 'Result', child: _result(r)),
    );
  }

  Widget _result(WeighingResult r) {
    if (r.ok) {
      return Column(children: [
        KeyValueList([for (final (l, v) in k.derivedRows(r)) KV(l, fmt(v, 4), unit: 'g')]),
        const SizedBox(height: 12),
        StatTile(label: '${k.name} (% w/w basis)', value: fmt(r.result, 3), unit: '%'),
      ]);
    }
    if (_allEntered) return InfoBanner(r.message ?? '', kind: BannerKind.error);
    return const Text('Enter the three weighings to see the result.');
  }
}
