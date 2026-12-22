// Derived views of an assay design result: names, steps, stages / flow cards, filters, PDF sections.
import '../../../engines/design/assay_design_solver.dart';
import '../../../engines/protocol/protocol_build.dart';
import '../../../ui/ui.dart' show PdfSection;
import '../common/ad_flow.dart';
import '../common/ad_protocol.dart';
import '../common/ad_widgets.dart';
import 'assay_model.dart';

const groupOrder = ['stock', 'sst', 'spec', 'lin', 'mp', 'ip', 'acc', 'range', 'rob', 'filt', 'stab', 'cu'];

const List<(String, String, List<String>)> solutionFilters = [
  ('all', 'All', []),
  ('stock', 'Stocks', ['stock']),
  ('sst', 'SST', ['sst']),
  ('spec', 'Specificity', ['spec']),
  ('lin', 'Linearity', ['lin']),
  ('prec', 'Precision', ['mp', 'ip', 'cu']),
  ('acc', 'Accuracy', ['acc', 'range']),
  ('rob', 'Robustness', ['rob']),
  ('other', 'Filter & stability', ['filt', 'stab']),
];

const List<(String, String, List<String>)> flowFilters = [
  ('all', 'All', []),
  ('stock', 'Stocks', ['stock']),
  ('sstspec', 'SST & Specificity', ['sst', 'spec']),
  ('lin', 'Linearity', ['lin']),
  ('prec', 'Precision', ['mp', 'ip', 'cu']),
  ('accrange', 'Accuracy & Range', ['acc', 'range']),
  ('other', 'Robustness & others', ['rob', 'filt', 'stab']),
];

/// id -> display name of the actives and impurities of a request map.
Map<String, String> namesOf(Map<String, dynamic> req) => {
      for (final a in req['actives'] as List) (a as Map)['id'] as String: a['name'] as String,
      for (final i in req['impurities'] as List) (i as Map)['id'] as String: i['name'] as String,
    };

List<String> stepsOf(AssayDesignResult res, DASolution s) {
  for (final b in res.benchInstructions) {
    if (b.code == s.code) return b.steps;
  }
  return const [];
}

String summaryOf(AssayDesignResult res, DASolution s) {
  for (final b in res.benchInstructions) {
    if (b.code == s.code) return b.resultingSummary;
  }
  return '';
}

/// Dilution factor between the flask of a solution and the injection (the test dilution).
double injectFactor(Map<String, dynamic> req, DASolution s) {
  if (!s.thenDilute) return 1;
  var f = 1.0;
  for (final d in req['testDilutions'] as List) {
    final to = (d as Map)['toVolumeMl'] as double;
    f *= to > 0 ? (d['aliquotMl'] as double) / to : 1;
  }
  return f;
}

String testDilText(Map<String, dynamic> req) => [for (final d in req['testDilutions'] as List) '${fmt(d['aliquotMl'], 2)} mL -> ${fmt(d['toVolumeMl'], 2)} mL'].join(', ');

List<String> usedIn(List<DASolution> all, String id) => [
      for (final s in all)
        if (s.components.any((c) => c.src == id)) s.code
    ];

/// Stage = preparation depth: weighed directly = 1, takes a stock = 2, ...
Map<String, int> stagesOf(List<DASolution> sols) {
  final byId = {for (final s in sols) s.id: s};
  final st = <String, int>{};
  int depth(DASolution s, int guard) {
    final c = st[s.id];
    if (c != null) return c;
    var d = 1;
    if (guard < 12) {
      for (final c in s.components) {
        final src = c.src == null ? null : byId[c.src];
        if (src != null) {
          final x = depth(src, guard + 1) + 1;
          if (x > d) d = x;
        }
      }
    }
    return st[s.id] = d;
  }

  for (final s in sols) {
    depth(s, 0);
  }
  return st;
}

List<FlowCardData> flowCards(Map<String, dynamic> req, AssayDesignResult res) {
  final names = namesOf(req);
  final byId = {for (final s in res.solutions) s.id: s};
  final stages = stagesOf(res.solutions);
  return [
    for (final s in res.solutions)
      FlowCardData(
        key: s.id,
        code: s.code,
        name: s.name,
        group: s.group,
        stage: stages[s.id] ?? 1,
        parents: [for (final c in s.components) if (c.src != null) c.src!],
        rows: [
          for (final c in s.components)
            if (c.matrix == 'placebo')
              ('Placebo', '${fmt(c.matrixMg, 1)} mg')
            else if (c.matrix == 'sample')
              ('Sample powder (≡ ${fmt(c.eqMg, 1)} mg API)', '${fmt(c.matrixMg, 1)} mg')
            else if (c.matrix == 'unit')
              ('Intact unit', fmt(c.units ?? 1, 0))
            else if (c.weighAnalyte != null)
              ('${names[c.weighAnalyte] ?? c.weighAnalyte} standard', '${fmt(c.weighMg, 1)} mg')
            else if (c.src != null)
              ('${byId[c.src]?.code ?? ''} | ${byId[c.src]?.name ?? ''}', '${fmt(c.vol, 2)} mL'),
        ],
        action: 'Make up to ${fmt(s.finalVolumeMl)} mL with diluent',
        repsText: s.reps > 1 ? '×${fmt(s.reps, 0)}' : null,
        footer: s.thenDilute
            ? 'Then dilute as the test preparation'
            : (usedIn(res.solutions, s.id).isNotEmpty ? 'Used in: ${usedIn(res.solutions, s.id).take(8).join(', ')}' : null),
      ),
  ];
}

String concLine(Map<String, dynamic> req, DASolution s) {
  final names = namesOf(req);
  return [for (final e in s.targets.entries) '${names[e.key] ?? e.key} ${fmt(e.value, 3)} µg/mL'].join('  ·  ');
}

/// "Resulting concentration" rows: (analyte, target in the flask, as injected).
List<(String, String, String)> concRows(Map<String, dynamic> req, DASolution s) {
  final names = namesOf(req);
  final f = injectFactor(req, s);
  return [for (final e in s.targets.entries) (names[e.key] ?? e.key, fmt(e.value, 3), fmt(e.value * f, 3))];
}

/// Report sections of the Export PDF: designed solutions, SOP, stock check, warnings, protocol and approval.
List<PdfSection> assayPdfSections(AssayDesignModel m) {
  final req = m.calcReq!;
  final res = m.result!;
  final val = (req['strengths'] as List).cast<Map>().where((s) => s['id'] == req['valStrengthId']);
  final today = DateTime.now().toIso8601String().substring(0, 10);
  final out = <PdfSection>[
    PdfSection.keyValue('Design summary', [
      ('Product', req['productName'] as String),
      ('Method type', m.api ? 'API (Drug Substance)' : 'Formulation (Drug Product)'),
      ('Protocol no.', (req['protocolNo'] as String).isEmpty ? '-' : req['protocolNo'] as String),
      if (!m.api && val.isNotEmpty) ('Validation strength', val.first['name'] as String),
      ('Designed solutions', '${res.solutions.length}'),
      ('Date', today),
    ]),
    if (res.notes.isNotEmpty) PdfSection.text('Design notes', res.notes.join('\n')),
    PdfSection.text('Preparation', 'Weigh each material into the stated flask, dissolve in diluent and dilute to volume. Concentrations are corrected for potency and conversion factor.'),
    PdfSection.table('Designed solutions', ['Code', 'Solution', 'Flask (mL)', 'Preps', 'Concentration (ug/mL)'], [
      for (final s in res.solutions) [s.code, s.name, fmt(s.finalVolumeMl), fmt(s.reps, 0), concLine(req, s).replaceAll('µg/mL', '')],
    ]),
    if (res.materialRequirements.isNotEmpty)
      PdfSection.table('Stock volume check', ['Stock', 'Prepared (mL)', 'Required (mL)', 'Uses', 'Status'], [
        for (final x in res.materialRequirements) [x.name, fmt(x.flaskVolume), fmt(x.totalVolumeNeeded, 2), '${x.usedInSolutions.length}', x.isShortfall ? 'Shortfall' : 'OK'],
      ]),
    for (final g in groupOrder)
      if (res.solutions.any((s) => s.group == g))
        for (final c in _chunks([for (final s in res.solutions) if (s.group == g) s]))
          PdfSection.text('Bench SOP - ${groupTitle[g]}', [
            for (final s in c)
              '${s.code} - ${s.name} (${fmt(s.finalVolumeMl)} mL${s.reps > 1 ? ', ${fmt(s.reps, 0)} preps' : ''})\n${[for (var i = 0; i < stepsOf(res, s).length; i++) '  ${i + 1}. ${stepsOf(res, s)[i]}'].join('\n')}',
          ].join('\n\n')),
    if (res.warnings.isNotEmpty) PdfSection.text('Design warnings', res.warnings.join('\n')),
  ];
  final proto = m.protocol;
  if (proto != null) out.addAll(reportToPdf(protocolReportSections(proto.doc, proto.solutions)));
  out.add(approvalSection());
  return out;
}

Iterable<List<DASolution>> _chunks(List<DASolution> l) sync* {
  for (var i = 0; i < l.length; i += 6) {
    yield l.sublist(i, i + 6 > l.length ? l.length : i + 6);
  }
}
