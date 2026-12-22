import '../../../ui/ui.dart';
import 'rs_model.dart';
import 'rs_text.dart';

String rsPdfTitle(RsModel m) => 'RS Validation Design - ${m.f['productName']}';

/// The design report (the "PDF report" export item). Requires a calculated design.
List<PdfSection> rsPdfSections(RsModel m) {
  final r = m.result!;
  final v = RsView(m.solvedReq!, r);
  return [
    PdfSection.keyValue('Design', [
      ('Product', m.f['productName'] ?? ''),
      ('Active (API)', m.f['apiName'] ?? ''),
      ('Approach', m.approach),
      ('Test solution', '${f3(m.testConcUgMl)} ug/mL'),
      ('Working standard', '${f4(m.stdWorkUgMl)} ug/mL'),
      ('Solutions designed', '${r.solutions.length}'),
      ('Impurity stocks', '${r.updatedImpurityStocks.length}'),
    ]),
    PdfSection.table('Impurities', ['Impurity', 'Limit %', 'LOQ %', 'LOD %', 'At limit ug/mL'], [
      for (final i in m.imps) [i.name, i.limit, i.loq.isEmpty ? 'auto' : i.loq, i.lod.isEmpty ? 'auto' : i.lod, f3((double.tryParse(i.limit) ?? 0) / 100 * m.testConcUgMl)]
    ]),
    PdfSection.table('Impurity stocks', ['ID', 'Stock', 'Weigh (mg)', 'Flask (mL)', 'Flasks'], [
      for (final e in r.updatedImpurityStocks.entries) ['IMP-${m.imps.indexWhere((i) => i.id == e.key) + 1}', v.impName(e.key), nm(e.value.weightMg), nm(e.value.volumeMl), 'x${nm(e.value.makeTimes ?? 1)}']
    ]),
    PdfSection.table('Designed solutions', ['Code', 'Solution', 'Prepared from', 'Flask', 'API ug/mL', 'Preps', 'U (k=2) %'], [
      for (final s in r.solutions) [s.code, s.name, v.preparedFrom(s), nm(s.finalVolume), f3(r.resolvedConcentrations[s.id]?['API']), nm(s.makeTimes), f2(v.uOf(s))]
    ]),
    for (final b in r.benchInstructions)
      PdfSection.text('Bench SOP - ${b.code} ${b.solutionName} (${nm(b.flaskMl)} mL)', '${[for (var i = 0; i < b.steps.length; i++) '${i + 1}. ${b.steps[i]}'].join('\n')}\n${b.resultingSummary}'),
    PdfSection.table('Volume check', ['Material', 'Needed (mL)', 'Flask (mL)', 'Flasks', 'Status'], [
      for (final x in r.materialRequirements) [x.name, f1(x.totalVolumeNeeded), nm(x.flaskVolume), 'x${nm(x.makeTimes)}', x.isShortfall ? 'Shortfall' : 'OK']
    ]),
    for (var i = 0; i < r.warnings.length; i += 10) PdfSection.text(i == 0 ? 'Warnings' : 'Warnings (cont.)', r.warnings.skip(i).take(10).join('\n')),
    for (var i = 0; i < r.notes.length; i += 10) PdfSection.text(i == 0 ? 'Notes' : 'Notes (cont.)', r.notes.skip(i).take(10).join('\n')),
  ];
}

/// Flow chart print: stage-by-stage list.
List<PdfSection> rsFlowPdfSections(RsModel m) {
  final r = m.result!;
  final v = RsView(m.solvedReq!, r);
  final stages = <int, List<List<String>>>{};
  for (final s in r.solutions) {
    stages.putIfAbsent(v.depth[s.id] ?? 2, () => []).add([s.code, s.name, nm(s.finalVolume), v.preparedFrom(s)]);
  }
  final keys = stages.keys.toList()..sort();
  return [for (final k in keys) PdfSection.table('Stage $k', ['Code', 'Solution', 'Flask (mL)', 'Prepared from'], stages[k]!)];
}
