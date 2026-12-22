import 'package:flutter/material.dart';

import '../../../engines/protocol/protocol_build.dart';
import '../../../ui/ui.dart';
import 'rs_model.dart';
import 'rs_text.dart';

/// The whole protocol as titled tables: engine text sections + design-specific tables (stocks, solutions, steps, volume).
List<ReportSection> rsProtocolSections(RsModel m) {
  final built = m.protocol();
  final out = <ReportSection>[...protocolReportSections(built.doc, built.solutions)];
  final r = m.result;
  if (r != null) {
    final v = RsView(m.solvedReq!, r);
    out.add(ReportSection('Design - key values', [
      ['Active (API)', m.f['apiName'] ?? ''],
      ['Test concentration', '${f3(m.testConcUgMl)} ug/mL (${m.f['testEquivMg']} mg -> ${m.f['testFlaskMl']} mL)'],
      ['Working standard', '${f4(m.stdWorkUgMl)} ug/mL (${f3(m.testConcUgMl > 0 ? m.stdWorkUgMl / m.testConcUgMl * 100 : double.nan)} % of test)'],
      ['Design approach', m.approach],
      ['Stock weight range', '${m.f['minWeightMg']} - ${m.f['maxWeightMg']} mg'],
      ['Diluent', 'As per test method'],
    ]));
    out.add(ReportSection('Active and impurity profile', [
      for (var i = 0; i < m.imps.length; i++) [m.imps[i].name, m.imps[i].limit, m.imps[i].loq.isEmpty ? 'auto' : m.imps[i].loq, m.imps[i].lod.isEmpty ? 'auto' : m.imps[i].lod, f3((double.tryParse(m.imps[i].limit) ?? 0) / 100 * m.testConcUgMl)]
    ], ['Impurity', 'Limit %', 'LOQ %', 'LOD %', '100 % spec ug/mL']));
    out.add(ReportSection('Standard and stock solutions', [
      for (final e in r.updatedImpurityStocks.entries)
        ['IMP-${m.imps.indexWhere((i) => i.id == e.key) + 1}', v.impName(e.key), nm(e.value.weightMg), nm(e.value.volumeMl), nm(e.value.potencyPct), 'x${nm(e.value.makeTimes ?? 1)}']
    ], ['ID', 'Stock', 'Weigh (mg)', 'Flask (mL)', 'Potency', 'Preps']));
    out.add(ReportSection('Designed solutions', [
      for (final s in r.solutions) [s.code, s.name, v.preparedFrom(s), '${nm(s.finalVolume)} mL', f3(r.resolvedConcentrations[s.id]?['API']), 'x${nm(s.makeTimes)}']
    ], ['Code', 'Solution', 'Take', 'Flask', 'API ug/mL', 'Preps']));
    out.add(ReportSection('Step-by-step preparation', [
      for (final b in r.benchInstructions) ['${b.code} - ${b.solutionName} (${nm(b.flaskMl)} mL)', b.steps.join(' ')]
    ], ['Solution', 'Steps']));
    out.add(ReportSection('Volume sufficiency of stocks', [
      for (final x in r.materialRequirements) [x.name, nm(x.flaskVolume * x.makeTimes), f1(x.totalVolumeNeeded), x.isShortfall ? 'Shortfall' : 'OK']
    ], ['Stock / solution', 'Prepared (mL)', 'Required (mL)', 'Status']));
  }
  return out;
}

List<PdfSection> reportToPdfSections(List<ReportSection> sections) => [
      for (final s in sections)
        if (s.heads == null)
          PdfSection.keyValue(s.title, [for (final r in s.rows) (r.first, r.length > 1 ? r[1] : '')])
        else if (s.heads!.length == 1 && s.heads!.first == 'Text')
          PdfSection.text(s.title, s.rows.map((r) => r.first).join('\n'))
        else
          PdfSection.table(s.title, s.heads!, s.rows),
    ];

/// Full-screen in-app protocol page (black header, white document, PDF icon).
Future<void> showRsProtocol(BuildContext context, RsModel m, VoidCallback onExport) {
  final sections = rsProtocolSections(m);
  return Navigator.of(context).push(MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (ctx) => Scaffold(
      key: const ValueKey('rs-protocol-page'),
      backgroundColor: const Color(0xFFEFEFEF),
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Protocol', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          Text(m.f['productName'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.white70)),
        ]),
        actions: [IconButton(key: const ValueKey('rs-protocol-pdf'), tooltip: 'PDF', icon: const Icon(Icons.picture_as_pdf_outlined), onPressed: onExport)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Container(
            color: Theme.of(ctx).colorScheme.surface,
            child: ListView(padding: const EdgeInsets.all(24), children: [
              const Text('Validation Protocol - HPLC Related Substances', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const Text('Solution design as per ICH Q2(R2) & USP <41>'),
              for (final s in sections) ...[
                Padding(padding: const EdgeInsets.only(top: 16, bottom: 6), child: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
                if (s.heads == null)
                  Column(children: [for (final r in s.rows) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 200, child: Text(r.first, style: const TextStyle(fontWeight: FontWeight.w600))), Expanded(child: Text(r.length > 1 ? r[1] : ''))]))])
                else if (s.heads!.length == 1 && s.heads!.first == 'Text')
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final r in s.rows) Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(r.first, style: const TextStyle(fontSize: 13)))])
                else
                  ResultTable(headers: s.heads!, rows: s.rows),
              ],
            ]),
          ),
        ),
      ),
    ),
  ));
}
