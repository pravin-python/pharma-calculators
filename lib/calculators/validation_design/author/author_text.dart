import '../../../engines/design/js_compat.dart' show jsNum;
import '../../../engines/protocol/protocol_build.dart' show solutionGroupLabel;
import '../../../engines/protocol/protocol_text.dart';
import '../../../ui/ui.dart';
import 'author_model.dart';

/// One rendered line of protocol text.
class MdLine {
  const MdLine(this.kind, this.text);

  /// 'h' heading, 'b' bullet, 'b2' indented bullet, 'n' numbered, 'p' paragraph.
  final String kind;
  final String text;
}

/// Markdown-ish text -> lines (`**` and backticks stripped, [[DESIGN]] removed).
List<MdLine> parseMd(String md) {
  final out = <MdLine>[];
  for (final raw in md.replaceAll(designMarker, '').split('\n')) {
    final line = raw.replaceAll('**', '').replaceAll('`', '').trimRight();
    if (line.trim().isEmpty) continue;
    final indented = line.startsWith(RegExp(r'\s+'));
    final t = line.trim();
    final h = RegExp(r'^#{1,6}\s+(.*)$').firstMatch(t);
    final n = RegExp(r'^(\d+)[.)]\s+(.*)$').firstMatch(t);
    if (h != null) {
      out.add(MdLine('h', h.group(1)!));
    } else if (t.startsWith(RegExp(r'[-*•]\s'))) {
      out.add(MdLine(indented ? 'b2' : 'b', t.substring(2).trim()));
    } else if (n != null) {
      out.add(MdLine('n', '${n.group(1)}.  ${n.group(2)}'));
    } else {
      out.add(MdLine('p', t));
    }
  }
  return out;
}

String _plain(MdLine l) => switch (l.kind) {
      'h' => l.text.toUpperCase(),
      'b' => '- ${l.text}',
      'b2' => '    - ${l.text}',
      _ => l.text,
    };

/// Solutions of the attached design as markdown bullets (replaces the [[DESIGN]] marker for display / export).
String designListMd(List<ProtoSolution> sols) {
  if (sols.isEmpty) return '';
  return [
    '### Solutions to prepare',
    for (final s in sols) '- **${s.code}**  ${s.name} (${solutionGroupLabel(s)}${s.reps > 1 ? ', ${jsNum(s.reps)} preparations' : ''})',
  ].join('\n');
}

/// Section text ready for display: the design marker is replaced by the solutions list.
String sectionDisplayMd(ProtocolSection s, AuthorModel m) {
  if (!s.contentMarkdown.contains(designMarker)) return s.contentMarkdown;
  final parts = s.contentMarkdown.split(designMarker);
  return '${parts.first}\n${m.fromDesign ? designListMd(m.solutions) : ''}\n${parts.sublist(1).join()}';
}

/// "Copy as Markdown" text.
String authorMarkdown(AuthorModel m) {
  final b = StringBuffer()
    ..writeln('# ${m.documentTitle}')
    ..writeln('**Protocol No:** ${m.protocolNumber} | **Version:** ${m.version}')
    ..writeln('**Product:** ${m.productName} | **Active:** ${m.activeSubstance}')
    ..writeln('**Method ID:** ${m.methodId} | **Effective Date:** ${m.effectiveDate}')
    ..writeln()
    ..writeln('## Analytical Target Profile (ATP)')
    ..writeln('- Intended Purpose: ${m.intendedPurpose}')
    ..writeln('- Working Range: ${m.workingRange}')
    ..writeln('- Max Acceptable Bias: ${m.maxBias}')
    ..writeln('- Max Acceptable %RSD: ${m.maxRsd}')
    ..writeln()
    ..writeln('## Acceptance Criteria Matrix');
  for (final c in m.criteria) {
    b.writeln('- **${c.parameter}** (${c.metric}): `${c.specification}` [Ref: ${c.regulatoryBasis}]');
  }
  b
    ..writeln()
    ..writeln('## Autosampler Sequence Plan');
  for (var i = 0; i < m.sequence.length; i++) {
    final s = m.sequence[i];
    b.writeln('${i + 1}. [${s.vialId}] ${s.sampleDescription} (${jsNum(s.injectionsCount)} inj) - ${s.purpose}');
  }
  for (final s in m.sections) {
    b
      ..writeln()
      ..writeln('## ${s.sectionNumber} ${s.title}')
      ..writeln(sectionDisplayMd(s, m).replaceAll(designMarker, ''));
  }
  return b.toString();
}

/// PDF file name: PDF title from the sanitised protocol number.
String authorPdfTitle(AuthorModel m) {
  final base = m.protocolNumber.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_');
  return '${base.isEmpty ? 'Validation' : base}_Protocol';
}

List<List<String>> _signRows(List<SignRow> rows) => [
      for (final s in rows) [s.role, s.name.isEmpty ? '' : s.name, s.department, '', s.date],
    ];

/// The protocol as PDF sections.
List<PdfSection> authorPdfSections(AuthorModel m) {
  final out = <PdfSection>[
    PdfSection.keyValue(frameworkLabel(m.kind), [
      ('Document title', m.documentTitle),
      ('Protocol No.', m.protocolNumber),
      ('Version', m.version),
      ('Product', m.productName),
      ('Active substance', m.activeSubstance),
      ('Dosage form', m.dosageForm),
      ('Strength', m.strength),
      ('Method ID', m.methodId),
      ('Effective date', m.effectiveDate),
      ('Company', m.company),
      ('Supersedes', m.supersedes),
    ]),
    PdfSection.table('Protocol Approval (before execution)', ['Role', 'Name', 'Department', 'Signature', 'Date'], _signRows(m.pre)),
  ];
  for (final s in m.sections) {
    out.add(PdfSection.text('${s.sectionNumber} ${s.title}', parseMd(sectionDisplayMd(s, m)).map(_plain).join('\n')));
    if (s.id == 'sec_2_atp') {
      final rows = <List<String>>[
        ['Intended purpose', m.intendedPurpose],
        ['Target analyte(s)', m.targetAnalyte],
        ['Sample matrix', m.sampleMatrix],
        ['Reportable unit', m.reportableUnit],
        ['Working range', m.workingRange],
        ['Maximum bias', m.maxBias],
        ['Maximum %RSD', m.maxRsd],
      ].where((r) => r[1].isNotEmpty).toList();
      out.add(PdfSection.table('Analytical target profile', ['Attribute', 'Requirement'], rows));
    }
    if (s.id == 'sec_4_acceptance') {
      out.add(PdfSection.table('Acceptance criteria', ['Parameter', 'Evaluation', 'Acceptance criteria', 'Reference'],
          [for (final c in m.criteria) [c.parameter, c.metric, c.specification, c.regulatoryBasis]]));
    }
    if (s.id == 'sec_6_sequence') {
      out.add(PdfSection.table('Injection sequence', ['#', 'Solution', 'Description', 'Inj.', 'Purpose'],
          [for (var i = 0; i < m.sequence.length; i++) ['${i + 1}', m.sequence[i].vialId, m.sequence[i].sampleDescription, jsNum(m.sequence[i].injectionsCount), m.sequence[i].purpose]]));
    }
  }
  out.add(PdfSection.table('Post-Execution Review & Authorization', ['Role', 'Name', 'Department', 'Signature', 'Date'], _signRows(m.post)));
  return out;
}
