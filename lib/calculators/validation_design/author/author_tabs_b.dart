import 'package:flutter/material.dart';

import '../../../engines/design/js_compat.dart' show jsNum;
import '../../../ui/ui.dart';
import 'author_model.dart';

/// Tab 4: Sequence plan.
class AuthorSequenceTab extends StatelessWidget {
  const AuthorSequenceTab(this.m, {super.key});
  final AuthorModel m;

  @override
  Widget build(BuildContext context) => Section(
        title: 'Injection sequence',
        subtitle: '${m.totalInjections} injections · bracket standards, blanks and challenge samples',
        trailing: Chip(label: Text('${m.sequence.length}')),
        child: ResultTable(headers: const ['Seq', 'Vial ID', 'Description', 'Injections', 'Purpose'], rows: [
          for (var i = 0; i < m.sequence.length; i++)
            ['${i + 1}', m.sequence[i].vialId, m.sequence[i].sampleDescription, jsNum(m.sequence[i].injectionsCount), m.sequence[i].purpose],
        ]),
      );
}

/// Tab 5: Sign-off & reference.
class AuthorSignoffTab extends StatelessWidget {
  const AuthorSignoffTab(this.m, {super.key});
  final AuthorModel m;

  Widget _sign(String title, List<SignRow> rows) => Section(
        title: title,
        child: Column(children: [
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LayoutBuilder(builder: (context, c) {
                final narrow = c.maxWidth < 640;
                final name = LabeledField(label: 'Name', value: r.name, onChanged: (v) => _set(r, name: v));
                final date = LabeledField(label: 'Date', value: r.date, hint: 'YYYY-MM-DD', onChanged: (v) => _set(r, date: v));
                final role = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.role, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(r.department, style: const TextStyle(fontSize: 12)),
                ]);
                final chip = VerdictChip(r.signed ? Verdict.pass : Verdict.warn, label: r.signed ? 'Signed' : 'Pending');
                if (narrow) {
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: role), chip]), const SizedBox(height: 6), name, const SizedBox(height: 6), date]);
                }
                return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(flex: 3, child: role),
                  const SizedBox(width: 12),
                  Expanded(flex: 3, child: name),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: date),
                  const SizedBox(width: 12),
                  SizedBox(width: 80, child: chip),
                ]);
              }),
            ),
        ]),
      );

  void _set(SignRow r, {String? name, String? date}) {
    if (name != null) r.name = name;
    if (date != null) r.date = date;
    r.signed = r.name.trim().isNotEmpty && r.date.trim().isNotEmpty;
    m.touch();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Section(
          title: 'Template framework',
          subtitle: 'Re-aligns the acceptance criteria and narratives',
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final f in authorFrameworks)
              ChoiceChip(
                key: ValueKey('fw-${f.$1}'),
                label: Text(f.$2),
                selected: m.kind == f.$1,
                onSelected: (_) {
                  if (m.switchFramework(f.$1)) showToast(context, 'Switched protocol framework to ${f.$2}');
                },
              ),
          ]),
        ),
        const SizedBox(height: 16),
        Section(
          title: 'Custom reference text',
          subtitle: 'Your own protocol text or SOP clauses · added as the last section',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LabeledField(
              label: 'Custom text',
              value: m.customText,
              maxLines: 5,
              hint: 'Paste your own protocol text, acceptance rules or notes…',
              onChanged: (v) => m.customText = v,
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () {
                if (m.appendCustom()) showToast(context, 'Added as the last section.');
              },
              child: const Text('Append to protocol'),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        _sign('Pre-approval sign-off', m.pre),
        const SizedBox(height: 16),
        _sign('Post-validation sign-off', m.post),
      ]);
}
