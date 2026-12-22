// Purpose : Validation-protocol text generator (the /v1/protocol/{assay,dissolution,rs,gchs} endpoints): static section
//           templates + the solutions of a design -> sections, injection sequence, acceptance criteria, ATP, sign-offs.
//           Pure string templating; the "[[DESIGN]]" marker of section 6 is kept in the text like the original.
// Corpus  : corpus/{assay,diss,rs,gchs}_protocol.json (4 x 40 = 160 captured protocol responses, mojibake repaired).
// Result  : 160/160 protocols identical (all sections, criteria, injection sequence, signoffs, ATP) when built from the
//           live design's solution list; identical to the TypeScript port on all 160 also from the ported design lists.
//
// Pure Dart. Counts are doubles (JSON numbers) and are always printed with jsNum (JS String(number)).

import '../design/js_compat.dart';
import 'protocol_template_data.dart';

/// The part of a designed solution the protocol text needs.
class ProtoSolution {
  ProtoSolution({required this.code, required this.name, required this.group, required this.role, this.reps = 1, this.makeTimes, this.level});

  /// From a design solution JSON (assay/diss/gchs/rs live shapes).
  factory ProtoSolution.fromJson(Map j) => ProtoSolution(
        code: js(j['code']),
        name: js(j['name']),
        group: (j['group'] as String?) ?? '',
        role: js(j['role']),
        reps: jdn(j['reps']) ?? 1,
        makeTimes: jdn(j['makeTimes']),
        level: j['level'],
      );

  final String code;
  final String name;
  final String group;
  final String role;
  final double reps;
  final double? makeTimes;

  /// String, number or null.
  final Object? level;

  String get levelText => level == null ? 'null' : (level is num ? jsNum(level as num) : level.toString());
}

class SequenceRow {
  SequenceRow(this.sequenceOrder, this.vialId, this.sampleDescription, this.injectionsCount, this.purpose);
  final int sequenceOrder;
  final String vialId;
  final String sampleDescription;
  final double injectionsCount;
  final String purpose;
  Map<String, dynamic> toJson() => {
        'sequenceOrder': sequenceOrder,
        'vialId': vialId,
        'sampleDescription': sampleDescription,
        'injectionsCount': injectionsCount,
        'purpose': purpose,
      };
}

class Signoff {
  Signoff(this.role, this.department);
  final String role;
  final String department;
  Map<String, dynamic> toJson() => {'role': role, 'name': '', 'designation': '', 'department': department, 'date': '', 'status': 'Pending'};
}

class ProtocolSection {
  ProtocolSection(this.id, this.sectionNumber, this.title, this.contentMarkdown, this.status, this.regulatoryReferences);
  final String id;
  final String sectionNumber;
  final String title;
  final String contentMarkdown;
  final String status;
  final List<String> regulatoryReferences;
  Map<String, dynamic> toJson() => {
        'id': id,
        'sectionNumber': sectionNumber,
        'title': title,
        'contentMarkdown': contentMarkdown,
        'status': status,
        'regulatoryReferences': regulatoryReferences,
      };
}

class Atp {
  Atp(this.intendedPurpose, this.targetAnalyte, this.sampleMatrix, this.reportableUnit, this.workingRange, this.maxAcceptableBias, this.maxAcceptableRsd);
  final String intendedPurpose;
  final String targetAnalyte;
  final String sampleMatrix;
  final String reportableUnit;
  final String workingRange;
  final String maxAcceptableBias;
  final String maxAcceptableRsd;
  Map<String, dynamic> toJson() => {
        'intendedPurpose': intendedPurpose,
        'targetAnalyte': targetAnalyte,
        'sampleMatrix': sampleMatrix,
        'reportableUnit': reportableUnit,
        'workingRange': workingRange,
        'maxAcceptableBias': maxAcceptableBias,
        'maxAcceptableRsd': maxAcceptableRsd,
      };
}

class ProtocolDoc {
  ProtocolDoc({
    required this.documentTitle,
    required this.productName,
    required this.activeSubstance,
    required this.dosageForm,
    required this.strength,
    required this.methodType,
    required this.effectiveDate,
    required this.atp,
    required this.sections,
    required this.acceptanceCriteria,
    required this.injectionSequence,
    required this.preApprovalSignoffs,
    required this.postApprovalSignoffs,
    required this.calculationParameters,
  });
  String protocolNumber = '';
  final String documentTitle;
  final String companyName = 'Pharmaceutical Quality Operations';
  final String facilityLocation = 'Analytical Development & QC Laboratory';
  final String productName;
  final String activeSubstance;
  final String dosageForm;
  final String strength;
  String analyticalMethodId = '';
  final String methodType;
  final String effectiveDate;
  final String supersedes = 'New';
  final String version = '1.0';
  final Atp atp;
  final List<ProtocolSection> sections;
  final List<TemplateCriterion> acceptanceCriteria;
  final List<SequenceRow> injectionSequence;
  final List<Signoff> preApprovalSignoffs;
  final List<Signoff> postApprovalSignoffs;
  final Map<String, Object> calculationParameters;

  Map<String, dynamic> toJson() => {
        'protocolNumber': protocolNumber,
        'documentTitle': documentTitle,
        'companyName': companyName,
        'facilityLocation': facilityLocation,
        'productName': productName,
        'activeSubstance': activeSubstance,
        'dosageForm': dosageForm,
        'strength': strength,
        'analyticalMethodId': analyticalMethodId,
        'methodType': methodType,
        'effectiveDate': effectiveDate,
        'supersedes': supersedes,
        'version': version,
        'atp': atp.toJson(),
        'sections': sections.map((s) => s.toJson()).toList(),
        'acceptanceCriteria': acceptanceCriteria
            .map((c) => {
                  'id': c.id,
                  'parameter': c.parameter,
                  'metric': c.metric,
                  'specification': c.specification,
                  'regulatoryBasis': c.regulatoryBasis,
                  'mandatory': c.mandatory,
                })
            .toList(),
        'injectionSequence': injectionSequence.map((s) => s.toJson()).toList(),
        'preApprovalSignoffs': preApprovalSignoffs.map((s) => s.toJson()).toList(),
        'postApprovalSignoffs': postApprovalSignoffs.map((s) => s.toJson()).toList(),
        'calculationParameters': calculationParameters,
      };
}

const String designMarker = '[[DESIGN]]';

const Map<String, String> _purpose = {
  'sst': 'System suitability / system precision',
  'spec': 'Specificity',
  'lin': 'Linearity',
  'mp': 'Method precision',
  'ip': 'Intermediate precision',
  'acc': 'Accuracy (recovery)',
  'range': 'Range',
  'cu': 'Content uniformity',
  'rob': 'Robustness',
  'filt': 'Filter study',
  'stab': 'Solution stability',
  'loq': 'LOQ and LOD',
};

class _Block {
  const _Block(this.group, this.title, this.text);
  final String group;
  final String title;
  final String text;
}

/// The procedure line of every "Validation parameters" block, per protocol type (order = order in the section).
const Map<String, List<_Block>> _blocks = {
  'assay': [
    _Block('sst', 'System suitability / system precision', 'Inject the diluent blank, then the standard preparations: the first standard six times (%RSD of area), the others in duplicate (similarity factor). Proceed only when system suitability complies.'),
    _Block('spec', 'Specificity', 'Inject blank, placebo and the specificity solutions. Check that no peak interferes with any active and record peak purity.'),
    _Block('lin', 'Linearity', 'Inject each level in duplicate. Plot mean area against concentration for each active; report slope, intercept, correlation coefficient and residuals.'),
    _Block('mp', 'Method precision', 'Assay each preparation (duplicate injections) against the working standard; report the assay of each and the %RSD.'),
    _Block('ip', 'Intermediate precision', 'A second analyst, on a different day and instrument, repeats the preparations; compare with method precision.'),
    _Block('acc', 'Accuracy (recovery)', 'Inject each spiked preparation in duplicate; calculate % recovery of each active at each level.'),
    _Block('range', 'Range', 'Confirm precision at the lowest and highest levels of the range.'),
    _Block('rob', 'Robustness', 'Inject the solution under each deliberately changed condition (flow, temperature, pH, organic ratio as per the test method); record assay and system suitability.'),
    _Block('filt', 'Filter study', 'Compare the centrifuged solution with each filter (after discarding the stated volume); report the difference.'),
    _Block('stab', 'Solution stability', 'Store the standard and test solutions at bench / refrigerated conditions and inject initially and at each time point.'),
    _Block('cu', 'Content uniformity', 'Assay each single-unit preparation.'),
  ],
  'dissolution': [
    _Block('sst', 'System suitability / system precision', 'Inject the medium blank, then the standard preparations: the first standard six times (%RSD), the others in duplicate (similarity). Proceed only when system suitability complies.'),
    _Block('spec', 'Specificity', 'Analyse medium blank and placebo in medium; check that no peak / absorbance interferes with any active.'),
    _Block('lin', 'Linearity', 'Analyse each level; plot response against concentration for each active and report slope, intercept, correlation coefficient and residuals.'),
    _Block('mp', 'Method precision', 'Run the dissolution test on each vessel as per the test method; report % dissolved of each vessel and the %RSD.'),
    _Block('ip', 'Intermediate precision', 'A second analyst, on a different day and dissolution bath / instrument, repeats the test; compare with method precision.'),
    _Block('acc', 'Accuracy (recovery)', 'Run each spiked vessel (active + placebo) as per the test method; calculate % recovery at each level.'),
    _Block('range', 'Range', 'Confirm precision at the lowest and highest levels of the range.'),
    _Block('rob', 'Robustness', 'Run the test under each deliberately changed dissolution / chromatographic condition; compare % dissolved.'),
    _Block('filt', 'Filter study', 'Compare the centrifuged sample with each filter (after discarding the stated volume); report the difference.'),
    _Block('stab', 'Solution stability', 'Store the standard and sample solutions and analyse initially and at each time point.'),
  ],
  'residualSolvents': [
    _Block('sst', 'System suitability / system precision', 'Inject the blank vial, then the standard vials. Check resolution of the closest solvent pair and %RSD of each solvent area. Proceed only when system suitability complies.'),
    _Block('spec', 'Specificity', 'Inject blank, placebo / unspiked sample and the individual solvent vials; record the retention time of each solvent and check for interference.'),
    _Block('loq', 'LOQ and LOD', 'Inject the LOQ and LOD vials; record S/N of each solvent and %RSD of area at LOQ.'),
    _Block('lin', 'Linearity', 'Inject each level; plot area against concentration for each solvent and report slope, intercept, correlation coefficient and residuals.'),
    _Block('mp', 'Method precision', 'Analyse each sample preparation; report the content (ppm) of each solvent and the %RSD.'),
    _Block('ip', 'Intermediate precision', 'A second analyst, on a different day and instrument, repeats the preparations; compare with method precision.'),
    _Block('acc', 'Accuracy (recovery)', 'Analyse the spiked preparations and the unspiked sample; calculate % recovery of each solvent at each level after subtracting the unspiked content.'),
    _Block('range', 'Range', 'Confirm precision at the lowest and highest levels of the range.'),
    _Block('rob', 'Robustness', 'Inject the solution under each deliberately changed condition (oven / incubation temperature, equilibration time, flow as per the test method).'),
    _Block('stab', 'Solution stability', 'Keep the standard and spiked sample vials and inject initially and at each time point.'),
  ],
};

/// "A, B, C" for up to four codes; "A to E (5 solutions)" for five or more.
String codeList(List<String> codes) {
  if (codes.length >= 5) return '${codes.first} to ${codes.last} (${codes.length} solutions)';
  return codes.join(', ');
}

bool _isInjected(String kind, ProtoSolution s) {
  if (s.group == 'stock') return false;
  if (kind == 'assay') {
    if (s.role == 'stdStock') return false;
    if (s.group == 'cu' && RegExp(r'-STK$').hasMatch(s.code)) return false;
  }
  return true;
}

class GchsVials {
  GchsVials(this.specBlanks, this.loqVials, this.lodVials);
  final double specBlanks;
  final double loqVials;
  final double lodVials;
}

String _prepSuffix(ProtoSolution s) => s.reps > 1 ? ' (${jsNum(s.reps)} preparations)' : '';

List<SequenceRow> _buildSequence(String kind, List<ProtoSolution> sols, double sstVials, GchsVials? vials) {
  final rows = <SequenceRow>[];
  final blank = kind == 'assay' ? 'Diluent blank' : kind == 'dissolution' ? 'Dissolution medium blank' : 'Blank vial (diluent)';
  rows.add(SequenceRow(1, 'BLANK', blank, 1, 'Baseline / interference check'));
  var firstStd = true;
  int rank(String g) {
    final i = _blocks[kind]!.indexWhere((b) => b.group == g);
    return i < 0 ? 999 : i;
  }

  final idx = List<int>.generate(sols.length, (i) => i);
  idx.sort((a, b) {
    final c = rank(sols[a].group) - rank(sols[b].group);
    return c != 0 ? c : a - b;
  });
  for (final si in idx) {
    final s = sols[si];
    if (!_isInjected(kind, s)) continue;
    String desc;
    double count;
    if (kind == 'assay') {
      if (s.group == 'sst' && firstStd) {
        count = 6;
        desc = '${s.name} (6 injections each)';
      } else if (s.reps > 1) {
        count = s.reps * 2;
        desc = '${s.name} (${jsNum(s.reps)} preparations × 2 injections each)';
      } else {
        count = 2;
        desc = '${s.name} (2 injections each)';
      }
    } else if (kind == 'dissolution') {
      if (s.group == 'sst') {
        count = firstStd ? 6 : 2;
        desc = '${s.name} (${jsNum(count)} injections each)';
      } else {
        count = jsMax([1, s.reps]);
        desc = '${s.name}${_prepSuffix(s)}';
      }
    } else if (s.group == 'sst') {
      final isFinal = RegExp(r'^Standard solution', caseSensitive: false).hasMatch(s.name);
      count = isFinal ? sstVials : 1;
      desc = isFinal ? '${s.name} (${jsNum(sstVials)} vials each)' : s.name;
    } else if (vials != null && ((s.group == 'spec' && s.role == 'blank') || (s.group == 'loq' && (s.role == 'loq' || s.role == 'lod')))) {
      count = s.group == 'spec' ? vials.specBlanks : s.role == 'loq' ? vials.loqVials : vials.lodVials;
      desc = count > 1 ? '${s.name} (${jsNum(count)} vials each)' : s.name;
    } else {
      final n = jsMax([1, s.reps, s.makeTimes ?? 1]);
      count = n;
      desc = n > 1 ? '${s.name} (${jsNum(n)} preparations)' : s.name;
    }
    if (s.group == 'sst') firstStd = false;
    rows.add(SequenceRow(rows.length + 1, s.code, desc, count, _purpose[s.group] ?? s.group));
  }
  rows.add(SequenceRow(rows.length + 1, 'STD', kind == 'residualSolvents' ? 'Bracketing standard vial' : 'Bracketing standard', 1, 'Response drift check'));
  return rows;
}

String _buildValidationSection(String kind, String intro, List<ProtoSolution> sols) {
  var out = intro;
  final injected = sols.where((s) => _isInjected(kind, s)).toList();
  var any = false;
  for (final b in _blocks[kind]!) {
    final codes = injected.where((s) => s.group == b.group).map((s) => s.code).toList();
    if (codes.isEmpty) continue;
    if (!any) out += '\n';
    any = true;
    out += '#### ${b.title}\n- Solutions: ${codeList(codes)}.\n- ${b.text}\n';
  }
  return out;
}

final List<Signoff> preSignoffs = [
  Signoff('Prepared By (Analytical Chemist)', 'Analytical Development'),
  Signoff('Reviewed By (QC / AD Lead)', 'Quality Control'),
  Signoff('Approved By (QA)', 'Quality Assurance'),
];
final List<Signoff> postSignoffs = [
  Signoff('Executed By (Analyst)', 'Quality Control'),
  Signoff('Verified By (Reviewer)', 'Quality Control'),
  Signoff('Authorized By (QA)', 'Quality Assurance'),
];

/// Replace the @@PRODUCT@@ marker of a template text.
String fillProduct(String text, String productName) => text.split('@@PRODUCT@@').join(productName);

/// The static sections and criteria for a type + product (starting point of the SOP author).
({List<ProtocolSection> sections, List<TemplateCriterion> criteria}) protocolTemplate(String kind, String productName) {
  final t = protocolTemplates[kind]!;
  return (
    sections: [for (final s in t.sections) ProtocolSection(s.id, s.sectionNumber, s.title, fillProduct(s.contentMarkdown, productName), s.status, [...s.regulatoryReferences])],
    criteria: [...t.criteria],
  );
}

class ProtocolContext {
  ProtocolContext({
    required this.productName,
    required this.activeSubstance,
    required this.strength,
    required this.workingRange,
    required this.atp,
    required this.documentTitle,
    required this.dosageForm,
    required this.calculationParameters,
    this.sstVials,
    this.vials,
    this.sectionsOverride,
    this.sequenceOverride,
  });
  final String productName;
  final String activeSubstance;
  final String strength;
  final String workingRange;
  final Atp atp;
  final String documentTitle;
  final String dosageForm;
  final Map<String, Object> calculationParameters;
  final double? sstVials;
  final GchsVials? vials;
  final Map<String, String>? sectionsOverride;
  final List<SequenceRow>? sequenceOverride;
}

/// Assemble a full protocol document. [today] is the effective date (YYYY-MM-DD).
ProtocolDoc buildProtocol(String kind, ProtocolContext ctx, List<ProtoSolution> sols, String today) {
  final tpl = protocolTemplate(kind, ctx.productName);
  final sections = <ProtocolSection>[];
  for (final s in tpl.sections) {
    var text = s.contentMarkdown;
    if (ctx.sectionsOverride != null && ctx.sectionsOverride!.containsKey(s.sectionNumber)) {
      text = ctx.sectionsOverride![s.sectionNumber]!;
    } else if (s.sectionNumber == '1.0') {
      text = text.replaceFirst('the active substance(s)', ctx.activeSubstance);
    } else if (s.sectionNumber == '6.0') {
      text = preparationIntro[kind]!;
    } else if (s.sectionNumber == '7.0' && kind != 'relatedSubstances') {
      text = _buildValidationSection(kind, text, sols);
    }
    sections.add(ProtocolSection(s.id, s.sectionNumber, s.title, text, s.status, s.regulatoryReferences));
  }
  final sequence = ctx.sequenceOverride ?? (kind == 'relatedSubstances' ? <SequenceRow>[] : _buildSequence(kind, sols, ctx.sstVials ?? 6, ctx.vials));
  return ProtocolDoc(
    documentTitle: ctx.documentTitle,
    productName: ctx.productName,
    activeSubstance: ctx.activeSubstance,
    dosageForm: ctx.dosageForm,
    strength: ctx.strength,
    methodType: kind,
    effectiveDate: today,
    atp: ctx.atp,
    sections: sections,
    acceptanceCriteria: tpl.criteria,
    injectionSequence: sequence,
    preApprovalSignoffs: [...preSignoffs],
    postApprovalSignoffs: [...postSignoffs],
    calculationParameters: ctx.calculationParameters,
  );
}

const String _note = 'As per the acceptance criteria in Section 7';

// ------------------------------------------------------------------------------------------------ inputs

abstract class AssayProtocolInput {
  String get productName;
  List<String> get activeNames;
  List<({String id, String name})> get strengths;
  String get valStrengthId;
  List<double> get linLevels;
}

abstract class DissolutionProtocolInput {
  String get productName;
  List<String> get activeNames;
  List<({String id, String name})> get strengths;
  String get valStrengthId;
  String get linLevelsStr;
}

abstract class GchsProtocolInput {
  String get productName;
  List<String> get solventNames;
  String get linLevelsStr;
  bool get loqOn;
  double get sstVials;
  double get specBlanks;
  double get loqVials;
  double get lodVials;
}

abstract class RsProtocolInput {
  String get productName;
  List<String> get impurityNames;
  bool get sysPrecOn;
  double get sysPrecInj;
  List<double> get linLevels;
  double get recReps;
  double get mpReps;
  double get mpPct;
}

String _strengthName(List<({String id, String name})> strengths, String id) {
  for (final s in strengths) {
    if (s.id == id) return s.name;
  }
  return '';
}

ProtocolContext assayContext(AssayProtocolInput req, int solutionCount) {
  final actives = req.activeNames.join(' / ');
  final strength = _strengthName(req.strengths, req.valStrengthId);
  final lv = req.linLevels;
  final range = lv.isNotEmpty ? '${jsNum(jsMin(lv))}% to ${jsNum(jsMax(lv))}% of the nominal test concentration' : '';
  return ProtocolContext(
    productName: req.productName,
    activeSubstance: actives,
    strength: strength,
    workingRange: range,
    documentTitle: 'Analytical Method Validation Protocol — Assay of ${req.productName}',
    dosageForm: 'Drug Product',
    atp: Atp('Quantitative determination of $actives in ${req.productName}.', actives, '$strength drug product and placebo.', '% of label claim', range, _note, _note),
    calculationParameters: {'totalSolutions': solutionCount, 'validationStrength': strength},
  );
}

List<double> _levels(String s) => s.split(RegExp(r'[,\s]+')).map(jsNumber).where((n) => n.isFinite && n > 0).toList();

ProtocolContext dissolutionContext(DissolutionProtocolInput req, int solutionCount) {
  final actives = req.activeNames.join(' / ');
  final strength = _strengthName(req.strengths, req.valStrengthId);
  final lv = _levels(req.linLevelsStr);
  final range = lv.isNotEmpty ? '${jsNum(jsMin(lv))}% to ${jsNum(jsMax(lv))}% of label claim' : '';
  return ProtocolContext(
    productName: req.productName,
    activeSubstance: actives,
    strength: strength,
    workingRange: range,
    documentTitle: 'Analytical Method Validation Protocol — Dissolution of ${req.productName}',
    dosageForm: 'Solid Oral Dosage Form',
    atp: Atp('Determination of the amount of $actives dissolved from ${req.productName}.', actives, 'Dissolution medium with dissolved product and excipients.', '% of label claim dissolved', range, _note, _note),
    calculationParameters: {'totalSolutions': solutionCount, 'strength': strength},
  );
}

ProtocolContext gchsContext(GchsProtocolInput req, int solutionCount) {
  final names = req.solventNames.join(', ');
  final lv = _levels(req.linLevelsStr);
  final lo = req.loqOn || lv.isEmpty ? 'LOQ' : '${jsNum(jsMin(lv))}%';
  final range = '$lo to ${lv.isNotEmpty ? '${jsNum(jsMax(lv))}%' : '100%'} of each ICH Q3C limit';
  return ProtocolContext(
    productName: req.productName,
    activeSubstance: names,
    strength: '',
    workingRange: range,
    documentTitle: 'Analytical Method Validation Protocol — Residual Solvents in ${req.productName} by GC-HS',
    dosageForm: 'Drug Substance / Drug Product',
    sstVials: req.sstVials,
    vials: GchsVials(req.specBlanks, req.loqVials, req.lodVials),
    atp: Atp('Quantitative determination of residual solvents ($names) in ${req.productName} by headspace GC, as per ICH Q3C.', names, 'Sample in headspace diluent.', 'ppm (µg of solvent per g of sample)', range, _note, _note),
    calculationParameters: {'totalSolvents': req.solventNames.length, 'solventsList': names},
  );
}

// ------------------------------------------------------------------------------------------------ related substances

String _rsCodes(List<String> codes) => codes.length >= 4 ? '${codes.first} to ${codes.last}' : codes.join(', ');

const List<String> _rsRoleOrder = ['loqSol', 'lodSol', 'linLevel', 'recLevel', 'spike', 'indivSol'];

String rsValidationSection(String intro, RsProtocolInput req, List<ProtoSolution> sols) {
  List<ProtoSolution> by(String role) => sols.where((s) => s.role == role).toList();
  final lod = by('lodSol');
  final loq = by('loqSol');
  final lin = by('linLevel');
  final rec = by('recLevel');
  final mp = by('spike');
  final indiv = by('indivSol');
  var out = '$intro\n';
  out += req.sysPrecOn
      ? '#### System suitability and system precision\n- Inject the diluent blank and the working standard solution as per the test method (${jsNum(req.sysPrecInj)} replicate injections; calculate %RSD of area). Proceed only when system suitability complies.\n'
      : '#### System suitability\n- Inject the diluent blank and the working standard solution as per the test method. Proceed only when system suitability complies.\n';
  out +=
      '#### Specificity\n- Inject blank, placebo${indiv.isNotEmpty ? ', individual impurity solutions (${_rsCodes(indiv.map((s) => s.code).toList())})' : ''}. Check that no peak from blank or placebo interferes with API or any impurity, and record retention time / RRT of each impurity.\n';
  if (loq.isNotEmpty || lod.isNotEmpty) {
    out += '#### LOQ and LOD\n- Inject the LOQ solution (${loq.map((s) => s.code).join(', ')}) six times and each LOD solution (${_rsCodes(lod.map((s) => s.code).toList())}) three times. Record S/N of each peak and %RSD of area at LOQ.\n';
  }
  if (lin.isNotEmpty) {
    out +=
        '#### Linearity\n- Inject each linearity level (${_rsCodes(lin.map((s) => s.code).toList())}) in triplicate (${[...(loq.isNotEmpty ? ['LOQ'] : <String>[]), ...lin.map((s) => '${s.levelText}%')].join(', ')} of specification). Plot mean area against concentration for API and each impurity; report slope, intercept, correlation coefficient and residuals. Calculate RRF of each impurity from the slopes.\n';
  }
  if (rec.isNotEmpty) {
    final levels = rec.where((s) => s.levelText != 'LOQ').map((s) => '${s.levelText}%').toList();
    out +=
        '#### Accuracy (recovery)\n- Prepare spiked test samples at ${levels.join(', ')} of specification (${_rsCodes(rec.map((s) => s.code).toList())}), ${jsNum(req.recReps)} preparations each. Inject each preparation and the unspiked test sample. Calculate % recovery of each impurity after subtracting the amount present in the unspiked test.\n';
  }
  if (mp.isNotEmpty) {
    out +=
        '#### Method precision (repeatability)\n- Prepare ${jsNum(req.mpReps)} spiked test preparations at ${jsNum(req.mpPct)}% of specification (${mp.map((s) => s.code).join(', ')}). Calculate the content of each impurity and %RSD of the ${jsNum(req.mpReps)} results.\n';
  }
  return out;
}

List<SequenceRow> rsSequence(RsProtocolInput req, List<ProtoSolution> sols) {
  final rows = <SequenceRow>[];
  void add(String vialId, String desc, double n, String purpose) => rows.add(SequenceRow(rows.length + 1, vialId, desc, n, purpose));
  add('BLANK', 'Diluent blank', 1, 'Baseline / interference check');
  add(
    'STD',
    req.sysPrecOn ? 'Working standard solution (system suitability / system precision)' : 'Working standard solution (system suitability)',
    req.sysPrecInj,
    req.sysPrecOn ? 'System suitability and system precision (%RSD of area)' : 'System suitability as per test method',
  );
  add('PLACEBO', 'Placebo solution', 1, 'Specificity: placebo interference');
  if (sols.any((x) => x.role == 'recLevel' || x.role == 'spike')) {
    add('TEST', 'Test sample solution (unspiked)', 1, 'Impurities already present, used to correct recovery / precision');
  }
  for (final role in _rsRoleOrder) {
    for (final s in sols.where((x) => x.role == role)) {
      if (role == 'loqSol') {
        add(s.code, s.name, 6, 'LOQ: S/N and precision at LOQ');
      } else if (role == 'lodSol') {
        add(s.code, s.name, 3, 'LOD: S/N at LOD');
      } else if (role == 'linLevel') {
        add(s.code, s.name, 3, 'Linearity');
      } else if (role == 'recLevel') {
        add(s.code, '${s.name} (${jsNum(req.recReps)} preparations × 1)', req.recReps, 'Accuracy / recovery');
      } else if (role == 'spike') {
        add(s.code, '${s.name} (${jsNum(req.mpReps)} preparations × 1)', req.mpReps, 'Method precision');
      } else {
        add(s.code, s.name, 1, 'Specificity: identification (RT / RRT)');
      }
    }
  }
  add('STD', 'Bracketing standard', 1, 'Response drift check');
  return rows;
}

ProtocolContext rsContext(RsProtocolInput req, List<ProtoSolution> sols, int solutionCount) {
  final names = ['API', ...req.impurityNames].join(', ');
  final hi = req.linLevels.isNotEmpty ? jsMax(req.linLevels) : 100.0;
  final range = 'LOQ to ${jsNum(hi)}% of the specification limit of each impurity';
  return ProtocolContext(
    productName: req.productName,
    activeSubstance: 'API',
    strength: '',
    workingRange: range,
    documentTitle: 'Analytical Method Validation Protocol — Related Substances of ${req.productName} by HPLC',
    dosageForm: 'Drug Product',
    atp: Atp('Quantitative determination of specified and unspecified impurities in ${req.productName} by HPLC.', names, 'Drug product (test sample) and placebo.', '% w/w of API (relative to the test concentration)', range, _note, _note),
    calculationParameters: {'totalSolutions': solutionCount, 'activeName': 'API'},
    sectionsOverride: {
      '7.0': rsValidationSection(protocolTemplates['relatedSubstances']!.sections[6].contentMarkdown, req, sols),
      '6.0': preparationIntro['relatedSubstances']!,
    },
    sequenceOverride: rsSequence(req, sols),
  );
}
