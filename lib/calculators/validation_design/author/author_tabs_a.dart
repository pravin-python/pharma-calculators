import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'author_model.dart';
import 'author_text.dart';

Widget _grid(List<Widget> kids, {int span2 = -1}) => LayoutBuilder(builder: (context, c) {
      final two = c.maxWidth >= 640;
      final w = two ? (c.maxWidth - 16) / 2 : c.maxWidth;
      return Wrap(spacing: 16, runSpacing: 14, children: [
        for (var i = 0; i < kids.length; i++) SizedBox(width: i == span2 ? c.maxWidth : w, child: kids[i]),
      ]);
    });

/// Tab 1: Header & ATP.
class AuthorHeaderTab extends StatelessWidget {
  const AuthorHeaderTab(this.m, {super.key});
  final AuthorModel m;

  @override
  Widget build(BuildContext context) {
    Widget f(String label, String v, void Function(String) set, {int lines = 1}) =>
        LabeledField(label: label, value: v, maxLines: lines, onChanged: (x) {
          set(x);
          m.touch();
        });
    return Column(children: [
      Section(
        title: 'Document identification',
        subtitle: 'Header information for cGMP document control',
        child: _grid([
          f('Protocol number', m.protocolNumber, (x) => m.protocolNumber = x),
          f('Document version', m.version, (x) => m.version = x),
          f('Document title', m.documentTitle, (x) => m.documentTitle = x),
          f('Drug product name', m.productName, (x) => m.productName = x),
          f('Active substance(s)', m.activeSubstance, (x) => m.activeSubstance = x),
          f('Strength / dose', m.strength, (x) => m.strength = x),
          f('Method SOP ID', m.methodId, (x) => m.methodId = x),
        ], span2: 2),
      ),
      const SizedBox(height: 16),
      Section(
        title: 'Analytical target profile (ICH Q14)',
        subtitle: 'Purpose, sample matrix, working range and performance envelope',
        child: _grid([
          f('Intended purpose', m.intendedPurpose, (x) => m.intendedPurpose = x, lines: 2),
          f('Sample matrix', m.sampleMatrix, (x) => m.sampleMatrix = x),
          f('Reportable unit', m.reportableUnit, (x) => m.reportableUnit = x),
          f('Validation range', m.workingRange, (x) => m.workingRange = x),
          f('Maximum tolerable bias', m.maxBias, (x) => m.maxBias = x),
          f('Maximum precision (% RSD)', m.maxRsd, (x) => m.maxRsd = x),
        ], span2: 0),
      ),
    ]);
  }
}

/// Tab 2: Acceptance criteria.
class AuthorAcceptanceTab extends StatelessWidget {
  const AuthorAcceptanceTab(this.m, {super.key});
  final AuthorModel m;

  @override
  Widget build(BuildContext context) => Section(
        title: 'Acceptance criteria (ICH Q2(R2))',
        subtitle: 'Typical limits with their ICH / USP basis · edit to match your SOP',
        trailing: Chip(label: Text('${m.criteria.length}')),
        child: m.criteria.isEmpty
            ? const Padding(padding: EdgeInsets.all(12), child: Text('No criteria yet. Choose a template framework on the Sign-off tab.'))
            : ResultTable(headers: const ['Parameter', 'Metric', 'Specification', 'Regulatory basis', 'Mandatory'], rows: [
                for (final c in m.criteria) [c.parameter, c.metric, c.specification, c.regulatoryBasis, c.mandatory ? 'Yes' : 'Optional'],
              ]),
      );
}

/// Tab 3: Protocol text.
class AuthorTextTab extends StatelessWidget {
  const AuthorTextTab(this.m, {super.key});
  final AuthorModel m;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InfoBanner(
          m.fromDesign
              ? 'Built from your design. Section 6 includes your calculator design: stocks, every validation solution with its approximate concentration and step-by-step preparation, and the stock volume check.'
              : 'General text only. This protocol was not created from a calculator design, so Section 6 has general text only. Open a validation calculator and choose Author ICH Q2(R2) protocol to include your preparations.',
          kind: m.fromDesign ? BannerKind.success : BannerKind.info,
        ),
        const SizedBox(height: 14),
        for (final s in m.sections) ...[
          Section(
            title: '${s.sectionNumber}  ${s.title}',
            trailing: s.regulatoryReferences.isEmpty ? null : Text(s.regulatoryReferences.join(' · '), style: const TextStyle(fontSize: 12)),
            child: MdView(parseMd(sectionDisplayMd(s, m))),
          ),
          const SizedBox(height: 12),
        ],
      ]);
}

/// Renders parsed markdown lines.
class MdView extends StatelessWidget {
  const MdView(this.lines, {super.key});
  final List<MdLine> lines;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final l in lines)
          Padding(
            padding: EdgeInsets.only(top: l.kind == 'h' ? 8 : 3, left: l.kind == 'b2' ? 28 : (l.kind == 'b' ? 12 : 0)),
            child: Text(
              switch (l.kind) { 'b' => '•  ${l.text}', 'b2' => '–  ${l.text}', _ => l.text },
              style: TextStyle(fontSize: l.kind == 'h' ? 13.5 : 13, fontWeight: l.kind == 'h' ? FontWeight.w700 : FontWeight.w400, height: 1.4),
            ),
          ),
      ]);
}
