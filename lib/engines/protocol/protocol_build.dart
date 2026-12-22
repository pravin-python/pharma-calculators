// Purpose : One call from a design request to a protocol document (design structure + protocol text), plus the conversion
//           of a protocol into titled report tables (for PDF/print layers). Shared by the four design sheets and the
//           SOP author.
// Corpus  : protocols of corpus/{assay,diss,rs,gchs}_protocol.json via protocol_text / protocol_design.
// Result  : output identical to the TypeScript port (see protocol_build_test); text engine 160/160 vs live responses.
//
// Pure Dart (no Flutter types): [ReportSection] is a plain data class.

import '../design/js_compat.dart';
import 'protocol_design.dart';
import 'protocol_template_data.dart';
import 'protocol_text.dart';

enum DesignKind { assay, dissolution, rs, gchs }

class BuiltProtocol {
  BuiltProtocol(this.solutions, this.doc);
  final List<DesignSolution> solutions;
  final ProtocolDoc doc;
}

/// `new Date().toISOString().slice(0, 10)` (UTC).
String todayIso() => DateTime.now().toUtc().toIso8601String().substring(0, 10);

/// Design the solutions of the request (the design request JSON) and generate the protocol text for them.
BuiltProtocol buildFromDesign(DesignKind kind, Map<String, dynamic> req, [String? today]) {
  final t = today ?? todayIso();
  switch (kind) {
    case DesignKind.assay:
      final r = AssayRequest.fromJson(req);
      final s = designAssay(r);
      return BuiltProtocol(s, buildProtocol('assay', assayContext(r, s.length), s, t));
    case DesignKind.dissolution:
      final r = DissRequest.fromJson(req);
      final s = designDiss(r);
      return BuiltProtocol(s, buildProtocol('dissolution', dissolutionContext(r, s.length), s, t));
    case DesignKind.rs:
      final r = RsRequest.fromJson(req);
      final s = designRs(r);
      return BuiltProtocol(s, buildProtocol('relatedSubstances', rsContext(r, s, s.length), s, t));
    case DesignKind.gchs:
      final r = GchsRequest.fromJson(req);
      final s = designGchs(r);
      return BuiltProtocol(s, buildProtocol('residualSolvents', gchsContext(r, s.length), s, t));
  }
}

const Map<String, String> _groupLabel = {
  'sst': 'System suitability',
  'spec': 'Specificity',
  'lin': 'Linearity',
  'mp': 'Method precision',
  'ip': 'Intermediate precision',
  'acc': 'Accuracy',
  'range': 'Range',
  'cu': 'Content uniformity',
  'rob': 'Robustness',
  'filt': 'Filter study',
  'stab': 'Solution stability',
  'loq': 'LOQ / LOD',
  'stock': 'Stock',
};
const Map<String, String> _roleLabel = {
  'loqSol': 'LOQ',
  'lodSol': 'LOD',
  'linLevel': 'Linearity',
  'recLevel': 'Accuracy / recovery',
  'spike': 'Method precision',
  'indivSol': 'Specificity',
};

String solutionGroupLabel(ProtoSolution s) => _groupLabel[s.group] ?? _roleLabel[s.role] ?? (s.group.isNotEmpty ? s.group : s.role);

/// Markdown-ish protocol text -> display lines (bold markers removed, headings and bullets made plain).
List<String> markdownLines(String md) {
  final out = <String>[];
  for (final raw in md.split('\n')) {
    final line = raw.replaceAll('**', '').replaceFirst(RegExp(r'\s+$'), '');
    if (line.trim().isEmpty) continue;
    if (line.startsWith('#### ')) {
      out.add(line.substring(5).toUpperCase());
    } else if (line.startsWith('- ')) {
      out.add('• ${line.substring(2)}');
    } else {
      out.add(line);
    }
  }
  return out;
}

/// A titled table (heads == null: label/value rows).
class ReportSection {
  ReportSection(this.title, this.rows, [this.heads]);
  final String title;
  final List<String>? heads;
  final List<List<String>> rows;
}

const int _chunk = 16;

List<ReportSection> _chunked(String title, List<String> heads, List<List<String>> rows) {
  if (rows.length <= _chunk) return [ReportSection(title, rows, heads)];
  final out = <ReportSection>[];
  final n = (rows.length / _chunk).ceil();
  for (var i = 0; i < rows.length; i += _chunk) {
    final end = i + _chunk < rows.length ? i + _chunk : rows.length;
    out.add(ReportSection('$title (${i ~/ _chunk + 1}/$n)', rows.sublist(i, end), heads));
  }
  return out;
}

/// The whole protocol as titled tables.
List<ReportSection> protocolReportSections(ProtocolDoc doc, List<ProtoSolution> solutions) {
  final out = <ReportSection>[];
  String dash(String s) => s.isNotEmpty ? s : '—';
  out.add(ReportSection('Document control', [
    ['Protocol No.', dash(doc.protocolNumber)],
    ['Title', doc.documentTitle],
    ['Product', doc.productName],
    ['Active substance', dash(doc.activeSubstance)],
    ['Dosage form', doc.dosageForm],
    ['Strength', dash(doc.strength)],
    ['Analytical method ID', dash(doc.analyticalMethodId)],
    ['Version', doc.version],
    ['Effective date', doc.effectiveDate],
    ['Supersedes', doc.supersedes],
  ]));
  out.add(ReportSection('Analytical target profile', [
    ['Intended purpose', doc.atp.intendedPurpose],
    ['Target analyte', doc.atp.targetAnalyte],
    ['Sample matrix', doc.atp.sampleMatrix],
    ['Reportable unit', doc.atp.reportableUnit],
    ['Working range', doc.atp.workingRange],
  ]));
  for (final sec in doc.sections) {
    final title = '${sec.sectionNumber}  ${sec.title}';
    final parts = sec.contentMarkdown.split(designMarker);
    final before = markdownLines(parts[0]);
    if (before.isNotEmpty) out.addAll(_chunked(title, ['Text'], before.map((l) => [l]).toList()));
    if (parts.length > 1) {
      if (solutions.isNotEmpty) {
        out.addAll(_chunked('${sec.sectionNumber}  Solutions to prepare', ['Code', 'Solution', 'Study', 'Replicates'],
            solutions.map((s) => [s.code, s.name, solutionGroupLabel(s), jsNum(s.reps)]).toList()));
      }
      final after = markdownLines(parts.sublist(1).join(''));
      if (after.isNotEmpty) out.addAll(_chunked('$title (continued)', ['Text'], after.map((l) => [l]).toList()));
    }
    if (sec.sectionNumber == '8.0' && doc.injectionSequence.isNotEmpty) {
      out.addAll(_chunked('Injection sequence', ['#', 'Vial', 'Description', 'Injections', 'Purpose'],
          doc.injectionSequence.map((r) => ['${r.sequenceOrder}', r.vialId, r.sampleDescription, jsNum(r.injectionsCount), r.purpose]).toList()));
    }
    if (sec.sectionNumber == '7.0') {
      out.addAll(_chunked('Acceptance criteria', ['Parameter', 'Metric', 'Specification', 'Basis'],
          doc.acceptanceCriteria.map((TemplateCriterion c) => [c.parameter, c.metric, c.specification, c.regulatoryBasis]).toList()));
    }
  }
  ReportSection sign(String title, List<Signoff> list) => ReportSection(title, list.map((s) => [s.role, '', '', '']).toList(), ['Role', 'Name', 'Designation', 'Date']);
  out.add(sign('Pre-execution approval', doc.preApprovalSignoffs));
  out.add(sign('Post-execution review & authorization', doc.postApprovalSignoffs));
  return out;
}
