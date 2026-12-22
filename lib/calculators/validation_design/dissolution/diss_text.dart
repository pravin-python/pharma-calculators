// Derived views of a dissolution design result: preparation steps, flow cards, filters, PDF sections.
import '../../../engines/design/diss_design_solver.dart';
import '../../../engines/protocol/protocol_build.dart';
import '../../../ui/ui.dart' show PdfSection;
import '../common/ad_flow.dart';
import '../common/ad_protocol.dart';
import '../common/ad_widgets.dart';
import 'diss_model.dart';

const List<(String, String, List<String>)> dissFilters = [
  ('all', 'All', []),
  ('sst', 'SST & Specificity', ['sst', 'spec']),
  ('lin', 'Linearity', ['lin']),
  ('prec', 'Precision', ['mp', 'ip']),
  ('acc', 'Accuracy & Range', ['acc', 'range']),
  ('rob', 'Robustness, filter & stability', ['rob', 'filt', 'stab']),
];

const stageNames = ['', 'Weigh & dissolve', 'First dilution', 'Second dilution', 'Third dilution', 'Fourth dilution'];

({String code, String name}) sourceOf(DissDesignResult r, String id) {
  final raw = r.rawStocks[id];
  if (raw != null) return (code: raw.code, name: raw.name);
  final s = r.solutions[id];
  return s == null ? (code: id, name: id) : (code: s.code, name: s.name);
}

String _actName(Map<String, dynamic> req, String? id) => [for (final a in req['actives'] as List) if (a['id'] == id) a['name'] as String].firstOrNull ?? '';
String _strName(Map<String, dynamic> req, String? id) => [for (final a in req['strengths'] as List) if (a['id'] == id) a['name'] as String].firstOrNull ?? '';

List<String> stockSteps(Map<String, dynamic> req, DissRawStock st) => [
      for (final a in req['actives'] as List) 'Weigh ${fmt(st.weights[a['id']] ?? 0)} mg ${a['name']} into a ${fmt(st.volumeMl)} mL flask.',
      'Dissolve in medium, make up to ${fmt(st.volumeMl)} mL with medium and mix.',
    ];

List<String> solutionSteps(Map<String, dynamic> req, DissDesignResult r, DissSolution s) {
  final out = <String>[];
  final d = req['diss'] as Map;
  if (!s.vessel) {
    final weighs = s.components.where((c) => c.weigh != null).toList();
    if (weighs.isNotEmpty) {
      for (final c in weighs) {
        out.add('Weigh ${fmt(c.mg)} mg ${_actName(req, c.weigh)} into a ${fmt(s.finalVolume)} mL flask.');
      }
      out.add('Dissolve in medium, make up to ${fmt(s.finalVolume)} mL with medium and mix.');
    } else {
      for (final c in s.components) {
        final src = sourceOf(r, c.src ?? '');
        out.add('Pipette ${fmt(c.vol)} mL${c.pipette != null && c.pipette!.isNotEmpty ? ' (${c.pipette})' : ''} of ${src.name} (${src.code}) into a ${fmt(s.finalVolume)} mL flask.');
      }
      out.add('Make up to ${fmt(s.finalVolume)} mL with medium and mix.');
    }
    if (s.prepNote != null && s.prepNote!.isNotEmpty) out.add('Note: ${s.prepNote}');
    return out;
  }
  out.add('Fill a dissolution vessel with ${fmt(s.finalVolume)} mL ${d['medium']}.');
  for (final c in s.components) {
    if (c.matrix == 'placebo') {
      out.add('Add ${fmt(c.mg)} mg placebo (${_strName(req, c.strengthId)}) into the vessel.');
    } else if (c.matrix == 'unit') {
      out.add('Drop ${c.units == 1 ? '1 unit' : '${fmt(c.units, 0)} units'} of ${_strName(req, c.strengthId)} into the vessel.');
    } else if (c.weigh != null) {
      out.add('Weigh ${fmt(c.mg)} mg ${_actName(req, c.weigh)} into the vessel.');
    } else if (c.src != null) {
      final src = sourceOf(r, c.src!);
      out.add('Pipette ${fmt(c.vol)} mL${c.pipette != null && c.pipette!.isNotEmpty ? ' (${c.pipette})' : ''} of ${src.name} (${src.code}) into the vessel.');
    }
  }
  out.add('Run: ${d['apparatus']}, ${fmt(d['rpm'] as num)} rpm, ${fmt(d['timeMin'] as num)} min.');
  if (s.note.isNotEmpty) out.add('${s.note[0].toUpperCase()}${s.note.substring(1)}.');
  if (s.prepNote != null && s.prepNote!.isNotEmpty) out.add('Note: ${s.prepNote}');
  if (s.reps > 1) out.add('Use ${fmt(s.reps, 0)} vessels.');
  return out;
}

bool withinTol(double conc, double? target, double tol) => target == null || target == 0 || ((conc - target).abs() / target) * 100 <= tol + 1e-9;

String containerText(DissSolution s) => s.vessel ? '${fmt(s.finalVolume)} mL vessel' : '${fmt(s.finalVolume)} mL flask';
String prepCountText(DissSolution s) {
  final n = s.reps * s.makeTimes;
  return s.vessel ? '${fmt(n, 0)} vessel${n == 1 ? '' : 's'}' : '${fmt(n, 0)} prep${n == 1 ? '' : 's'}';
}

List<FlowCardData> flowCards(Map<String, dynamic> req, DissDesignResult r, List<DissSolution> sols) {
  final cards = <FlowCardData>[];
  final stageOf = <String, int>{};
  final usedIn = <String, List<String>>{};
  for (final s in sols) {
    for (final c in s.components) {
      if (c.src != null) (usedIn[c.src!] ??= []).add(s.code);
    }
  }
  String used(String id) => (usedIn[id] ?? const []).isEmpty ? '' : 'Used in: ${usedIn[id]!.take(8).join(', ')}${usedIn[id]!.length > 8 ? ' …' : ''}';
  for (final st in r.rawStocks.values) {
    stageOf[st.id] = 1;
    cards.add(FlowCardData(
      key: st.id, code: st.code, name: st.name, group: 'stock', stage: 1, alwaysShow: true,
      rows: [for (final a in req['actives'] as List) ((a as Map)['name'] as String, '${fmt(st.weights[a['id']] ?? 0)} mg')],
      action: 'Make up to ${fmt(st.volumeMl)} mL with diluent',
      footer: used(st.id).isEmpty ? null : used(st.id),
    ));
  }
  for (final s in sols) {
    final parents = [for (final c in s.components) if (c.src != null) c.src!];
    final stage = s.vessel || parents.isEmpty ? 1 : 1 + parents.map((p) => stageOf[p] ?? 1).reduce((a, b) => a > b ? a : b);
    stageOf[s.id] = stage;
    final rows = <(String, String)>[];
    for (final c in s.components) {
      if (s.vessel) {
        if (c.matrix == 'placebo') {
          rows.add(('Placebo', '${fmt(c.mg)} mg'));
        } else if (c.matrix == 'unit') {
          rows.add((_strName(req, c.strengthId), '${fmt(c.units, 0)} unit${c.units == 1 ? '' : 's'}'));
        } else if (c.weigh != null) {
          rows.add((_actName(req, c.weigh), '${fmt(c.mg)} mg'));
        } else if (c.src != null) {
          rows.add(('${sourceOf(r, c.src!).code}  ${sourceOf(r, c.src!).name}', '${fmt(c.vol)} mL'));
        }
      } else if (parents.isNotEmpty) {
        rows.add(('${sourceOf(r, c.src ?? '').code}  ${sourceOf(r, c.src ?? '').name}', '${fmt(c.vol)} mL'));
      } else {
        rows.add((_actName(req, c.weigh), '${fmt(c.mg)} mg'));
      }
    }
    final withdraw = s.note;
    cards.add(FlowCardData(
      key: s.id, code: s.code, name: s.name, group: s.group, stage: stage, parents: parents, rows: rows,
      action: s.vessel ? 'In ${fmt(s.finalVolume)} mL medium; $withdraw' : 'Make up to ${fmt(s.finalVolume)} mL${parents.isNotEmpty ? ' flask' : ''} with diluent',
      repsText: s.vessel && s.reps > 1 ? '×${fmt(s.reps, 0)}' : null,
      footer: used(s.id).isEmpty ? null : used(s.id),
    ));
  }
  return cards;
}

String concText(Map<String, dynamic> req, DissSolution s) => [
      for (final a in req['actives'] as List)
        if (s.concentrations[a['id']] != null) '${a['name']}: ${fmt(s.concentrations[a['id']], 4)}'
    ].join('  ');

/// Export PDF sections: summary, stocks, solutions with steps, volume check, materials, protocol, approval.
List<PdfSection> dissPdfSections(DissDesignModel m, {List<String> groups = const []}) {
  final req = m.calcReq!;
  final r = m.result!;
  final sols = [for (final s in m.solutions) if (groups.isEmpty || groups.contains(s.group)) s];
  final val = _strName(req, req['valStrengthId'] as String?);
  final d = req['diss'] as Map;
  final sm = r.summary;
  final out = <PdfSection>[
    PdfSection.keyValue('Design summary', [
      ('Product', req['productName'] as String),
      ('Protocol no.', (req['protocolNo'] as String).isEmpty ? '-' : req['protocolNo'] as String),
      ('Validation strength', val),
      ('Medium', '${fmt(d['mediumVolumeMl'] as num)} mL ${d['medium']}'),
      ('Apparatus', '${d['apparatus']}, ${fmt(d['rpm'] as num)} rpm, ${fmt(d['timeMin'] as num)} min, Q = ${fmt(d['qPct'] as num)}%'),
      ('Solutions', '${r.solutions.length}'),
      ('Vessels / runs', '${fmt(sm.totalVessels, 0)} vessels, ${fmt(sm.totalRuns, 0)} runs'),
      ('Date', DateTime.now().toIso8601String().substring(0, 10)),
    ]),
    if (r.notes.isNotEmpty) PdfSection.text('Design notes', r.notes.join('\n')),
    if (groups.isEmpty)
      PdfSection.table('Stocks to weigh', ['Code', 'Stock', 'Volume (mL)', 'Preps'], [
        for (final st in r.rawStocks.values) [st.code, st.name, fmt(st.volumeMl), fmt(st.makeTimes, 0)],
      ]),
    PdfSection.table('Designed solutions', ['Code', 'Solution', 'Container', 'Count', 'Concentration (ug/mL)'], [
      for (final s in sols) [s.code, s.name, containerText(s), prepCountText(s), concText(req, s)],
    ]),
    ..._stepSections([
      if (groups.isEmpty)
        for (final st in r.rawStocks.values) ('${st.code} - ${st.name}', stockSteps(req, st)),
      for (final s in sols) ('${s.code} - ${s.name}', solutionSteps(req, r, s)),
    ]),
    if (r.volumeCheck.isNotEmpty)
      PdfSection.table('Stock volume check', ['Stock', 'Made (mL)', 'Needed (mL)', 'Status'], [
        for (final v in r.volumeCheck) [v.code, fmt(v.madeMl), fmt(v.needMl, 1), v.isShort ? 'Short by ${fmt(v.needMl - v.madeMl, 1)} mL' : 'OK'],
      ]),
    if (groups.isEmpty && r.standardMaterials.isNotEmpty)
      PdfSection.table('Material requirements', ['Active', 'Used for', 'Weigh (mg)', 'Preps', 'Total (mg)'], [
        for (final x in r.standardMaterials) [x.activeName, x.usage, x.weighMg == null ? '-' : fmt(x.weighMg), fmt(x.nPreps, 0), fmt(x.totalMg)],
      ]),
    if (r.warnings.isNotEmpty) PdfSection.text('Design warnings', r.warnings.join('\n')),
  ];
  final proto = m.protocol;
  if (groups.isEmpty && proto != null) out.addAll(reportToPdf(protocolReportSections(proto.doc, proto.solutions)));
  out.add(approvalSection());
  return out;
}

/// Preparation steps as PDF text sections (6 solutions per section so a section never exceeds a page).
List<PdfSection> _stepSections(List<(String, List<String>)> items) => [
      for (var i = 0; i < items.length; i += 6)
        PdfSection.text(
          'Preparation steps${items.length > 6 ? ' (${i ~/ 6 + 1}/${(items.length / 6).ceil()})' : ''}',
          [for (final (t, st) in items.skip(i).take(6)) '$t\n${[for (var k = 0; k < st.length; k++) '  ${k + 1}. ${st[k]}'].join('\n')}'].join('\n\n'),
        ),
    ];
