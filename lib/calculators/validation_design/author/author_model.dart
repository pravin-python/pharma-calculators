import 'package:flutter/foundation.dart';

import '../../../engines/protocol/protocol_build.dart';
import '../../../engines/protocol/protocol_template_data.dart';
import '../../../engines/protocol/protocol_text.dart';

/// Template framework chips: (kind, label).
const List<(String, String)> authorFrameworks = [
  ('assay', 'Assay & Potency (HPLC/UV)'),
  ('relatedSubstances', 'Related Substances & Impurities (HPLC/UPLC)'),
  ('residualSolvents', 'Residual Solvents (GC-HS)'),
  ('dissolution', 'In-Vitro Dissolution Rate (Apparatus 1/2)'),
];

String frameworkLabel(String kind) => authorFrameworks.firstWhere((f) => f.$1 == kind, orElse: () => authorFrameworks.first).$2;

/// Editable sign-off row.
class SignRow {
  SignRow(this.role, this.department, {this.name = '', this.date = '', this.signed = false});
  final String role;
  final String department;
  String name;
  String date;
  bool signed;
}

/// State of the Protocol & SOP author sheet.
class AuthorModel extends ChangeNotifier {
  AuthorModel() {
    loadDefault();
  }

  String protocolNumber = '', version = '', documentTitle = '', company = '', facility = '', dosageForm = '';
  String productName = '', activeSubstance = '', strength = '', methodId = '', supersedes = '', effectiveDate = '';
  String intendedPurpose = '', targetAnalyte = '', sampleMatrix = '', reportableUnit = '', workingRange = '', maxBias = '', maxRsd = '';
  String kind = 'assay';
  String customText = '';
  bool fromDesign = false;
  List<ProtocolSection> sections = [];
  List<TemplateCriterion> criteria = [];
  List<SequenceRow> sequence = [];
  List<SignRow> pre = [], post = [];
  List<ProtoSolution> solutions = [];

  void touch() => notifyListeners();

  static List<SequenceRow> defaultSequence() => [
        SequenceRow(1, 'BLK-01', 'Diluent Blank', 2, 'Equilibration & Interference Check'),
        SequenceRow(2, 'SST-01', 'System Suitability Standard', 6, 'System Suitability Verification (%RSD, T, N)'),
        SequenceRow(3, 'STD-01', 'Working Reference Standard (Bracket 1)', 2, 'Standard Calibration'),
        SequenceRow(4, 'PLC-01', 'Excipient Placebo Preparation', 1, 'Specificity / Placebo Interference'),
        SequenceRow(5, 'LIN-01', 'Linearity Level 80%', 1, 'Linear Dynamic Range Challenge'),
        SequenceRow(6, 'LIN-02', 'Linearity Level 100%', 1, 'Linear Dynamic Range Challenge'),
        SequenceRow(7, 'LIN-03', 'Linearity Level 120%', 1, 'Linear Dynamic Range Challenge'),
        SequenceRow(8, 'PREC-01', 'Method Precision Prep 1 (100%)', 1, 'Repeatability Precision'),
        SequenceRow(9, 'PREC-02', 'Method Precision Prep 2 (100%)', 1, 'Repeatability Precision'),
        SequenceRow(10, 'BRK-01', 'Bracketing Standard', 1, 'Detector Response Drift Check (<= 1.0%)'),
      ];

  void _defaultSigns() {
    pre = [
      SignRow('Author / Analytical Scientist', 'Analytical Method Development'),
      SignRow('Reviewed By (QC Section Lead)', 'Quality Control'),
      SignRow('Approved By (QA Manager)', 'Quality Assurance'),
    ];
    post = [
      SignRow('Executed By (QC Analyst)', 'Quality Control'),
      SignRow('Reviewed By (QC Reviewer)', 'Quality Control'),
      SignRow('Authorized By (Head of Quality)', 'Quality Assurance'),
    ];
  }

  void loadDefault() {
    protocolNumber = 'VAL-PROT-2026-001';
    version = '1.0';
    documentTitle = 'ANALYTICAL VALIDATION PROTOCOL PER ICH Q2(R2)';
    company = 'Pharmaceutical Quality Operations';
    facility = 'Analytical Development & QC Laboratory';
    dosageForm = 'Oral Tablet';
    productName = 'Paracetamol & Caffeine Tablets';
    activeSubstance = 'Paracetamol / Caffeine';
    strength = '500 mg / 65 mg';
    methodId = 'AM-HPLC-VAL-001';
    supersedes = 'New';
    effectiveDate = todayIso();
    intendedPurpose = 'Quantitative determination of Paracetamol and Caffeine in Finished Product tablets.';
    targetAnalyte = 'Paracetamol, Caffeine';
    sampleMatrix = 'Finished product tablet excipient blend.';
    reportableUnit = '% of label claim';
    workingRange = '80.0% to 120.0% of nominal concentration';
    maxBias = '+/- 1.5%';
    maxRsd = '<= 1.5%';
    kind = 'assay';
    customText = '';
    fromDesign = false;
    solutions = [];
    sequence = defaultSequence();
    _defaultSigns();
    _loadTemplate();
    notifyListeners();
  }

  void _loadTemplate() {
    final t = protocolTemplate(kind, productName);
    sections = t.sections;
    criteria = t.criteria;
  }

  /// Switch framework (reloads sections + criteria, drops the design link). Returns false if unchanged.
  bool switchFramework(String k) {
    if (k == kind) return false;
    kind = k;
    fromDesign = false;
    solutions = [];
    _loadTemplate();
    notifyListeners();
    return true;
  }

  static String? _kindOf(Object? k) => switch (k) {
        'assay' => 'assay',
        'dissolution' => 'dissolution',
        'rs' || 'relatedSubstances' => 'relatedSubstances',
        'gchs' || 'residualSolvents' => 'residualSolvents',
        _ => null,
      };

  /// Adopt a design hand-off `{kind, request}`. Returns false (state untouched) when it cannot be built.
  bool adoptDesign(Object? args) {
    try {
      if (args is! Map) return false;
      final k = args['kind'];
      final req = args['request'];
      if (req is! Map) return false;
      final dk = switch (k) {
        'rs' => DesignKind.rs,
        'gchs' => DesignKind.gchs,
        'assay' => DesignKind.assay,
        'dissolution' => DesignKind.dissolution,
        _ => null,
      };
      final pk = _kindOf(k);
      if (dk == null || pk == null) return false;
      final built = buildFromDesign(dk, Map<String, dynamic>.from(req));
      final d = built.doc;
      kind = pk;
      fromDesign = true;
      solutions = built.solutions;
      productName = d.productName;
      if (d.activeSubstance.isNotEmpty) activeSubstance = d.activeSubstance;
      if (d.strength.isNotEmpty) strength = d.strength;
      documentTitle = d.documentTitle;
      dosageForm = d.dosageForm;
      if (d.protocolNumber.isNotEmpty) protocolNumber = d.protocolNumber;
      if (d.analyticalMethodId.isNotEmpty) methodId = d.analyticalMethodId;
      effectiveDate = d.effectiveDate;
      intendedPurpose = d.atp.intendedPurpose;
      targetAnalyte = d.atp.targetAnalyte;
      sampleMatrix = d.atp.sampleMatrix;
      reportableUnit = d.atp.reportableUnit;
      workingRange = d.atp.workingRange;
      if (d.atp.maxAcceptableBias.isNotEmpty) maxBias = d.atp.maxAcceptableBias;
      if (d.atp.maxAcceptableRsd.isNotEmpty) maxRsd = d.atp.maxAcceptableRsd;
      sections = [...d.sections];
      criteria = [...d.acceptanceCriteria];
      if (d.injectionSequence.isNotEmpty) sequence = [...d.injectionSequence];
      pre = [for (final s in d.preApprovalSignoffs) SignRow(s.role, s.department)];
      post = [for (final s in d.postApprovalSignoffs) SignRow(s.role, s.department)];
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Appends [customText] as the last section. Returns false when empty.
  bool appendCustom() {
    final t = customText.trim();
    if (t.isEmpty) return false;
    sections = [
      ...sections,
      ProtocolSection('sec_custom_${DateTime.now().millisecondsSinceEpoch}', '${sections.length + 1}.0', 'Additional Requirements', t, 'custom', []),
    ];
    customText = '';
    notifyListeners();
    return true;
  }

  int get totalInjections => sequence.fold(0, (a, s) => a + s.injectionsCount.round());

  String get subtitle => '$protocolNumber · ${frameworkLabel(kind)} · ICH Q2(R2)';
}
