import '../../../engines/protocol/protocol_build.dart';
import '../../../engines/protocol/protocol_text.dart';
import '../../../ui/ui.dart';
import 'gchs_model.dart';
import 'gchs_widgets.dart';

String gchsPdfTitle(GchsModel m) =>
    'GCHS Validation ${m.productName.trim().isEmpty ? 'Design' : m.productName.trim()}';

/// Report sections of the calculated design (null result -> empty list).
List<PdfSection> gchsPdfSections(GchsModel m) {
  final r = m.result;
  if (r == null) return const [];
  String f(double v) => gFmt(double.parse(v.toStringAsFixed(3)));
  return [
    PdfSection.keyValue('Design', [
      ('Product', m.productName),
      ('Protocol no.', m.protocolNo),
      ('Solutions', '${r.solutions.length}'),
      ('Stocks', '${r.rawStocks.length}'),
      ('Total sample (g)', r.summary.totalSampleG.toStringAsFixed(2)),
      ('Total vials', gFmt(r.summary.totalVials)),
      ('Approx. diluent (mL)', gFmt(r.summary.approxDiluentMl)),
    ]),
    PdfSection.table('Solvents', ['Solvent', 'Class', 'Limit ppm', 'Purity %'], [for (final s in m.valid) [s.name, s.cls, s.limit, s.purity]]),
    PdfSection.table('Stocks to weigh', ['Code', 'Stock', 'Flask mL', 'Preparation'], [
      for (final k in r.rawStocks.values) [k.code, k.name, gFmt(k.volumeMl), gchsStockSteps(m, k).join(' ')]
    ]),
    PdfSection.table('Designed solutions', ['Code', 'Solution', 'Volume mL', 'Preps', 'Vials'], [
      for (final s in r.orderedSolutions()) [s.code, s.name, gFmt(s.finalVolume), gFmt(s.reps), gFmt(s.vials)]
    ]),
    for (final s in r.orderedSolutions()) PdfSection.text('${s.code}  ${s.name}', [for (var i = 0; i < gchsSteps(m, r, s).length; i++) '${i + 1}. ${gchsSteps(m, r, s)[i]}'].join('\n')),
    PdfSection.table('Solvent material requirements', ['Solvent', 'Total mg', 'Usage'], [
      for (final x in r.solventMaterials) [x.solventName, f(x.totalMg), '${x.usage} ${gFmt(x.weighMg)} mg x ${gFmt(x.nPreps)}']
    ]),
    PdfSection.table('Stock volume check', ['Stock', 'Needed mL', 'Made mL', 'Status'], [
      for (final v in r.volumeCheck) ['${v.code} ${v.name}', f(v.needMl), f(v.madeMl), v.isShort ? 'Short' : 'Sufficient']
    ]),
    if (r.warnings.isNotEmpty) PdfSection.text('Warnings', r.warnings.join('\n')),
  ];
}

/// Converts the protocol tables into PDF sections.
List<PdfSection> protocolPdfSections(ProtocolDoc doc, List<ProtoSolution> sols) => [
      for (final s in protocolReportSections(doc, sols))
        s.heads == null ? PdfSection.keyValue(s.title, [for (final r in s.rows) (r[0], r.length > 1 ? r[1] : '')]) : PdfSection.table(s.title, s.heads!, s.rows),
    ];
