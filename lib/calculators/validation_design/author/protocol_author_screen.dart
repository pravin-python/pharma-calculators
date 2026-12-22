import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../ui/ui.dart';
import 'author_model.dart';
import 'author_tabs_a.dart';
import 'author_tabs_b.dart';
import 'author_text.dart';

/// ICH Q2(R2) Validation Protocol & SOP author. Open with
/// `Navigator.pushNamed(context, '/c/protocol-author', arguments: {'kind': 'rs', 'request': <design request json>})`
/// to build the protocol from a design (kind: rs | gchs | assay | dissolution).
class ProtocolAuthorScreen extends StatefulWidget {
  const ProtocolAuthorScreen({super.key});

  @override
  State<ProtocolAuthorScreen> createState() => _ProtocolAuthorScreenState();
}

class _ProtocolAuthorScreenState extends State<ProtocolAuthorScreen> {
  final AuthorModel m = AuthorModel();
  int tab = 0;
  bool _argsRead = false;

  static const _tabs = ['Header & ATP', 'Acceptance criteria', 'Protocol text', 'Sequence plan', 'Sign-off & reference'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argsRead) return;
    _argsRead = true;
    try {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args != null) m.adoptDesign(args);
    } catch (_) {}
  }

  @override
  void dispose() {
    m.dispose();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: authorMarkdown(m)));
    if (mounted) showToast(context, 'Protocol Markdown copied to clipboard!');
  }

  Future<void> _pdf() async {
    try {
      await exportPdf(context, title: authorPdfTitle(m), sections: authorPdfSections(m));
    } catch (e) {
      if (mounted) showToast(context, 'Could not create the PDF: $e');
    }
  }

  void _preview() {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860, maxHeight: 720),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
              child: Row(children: [
                const Expanded(child: Text('Protocol preview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                IconButton(tooltip: 'Close', onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close)),
              ]),
            ),
            const Divider(height: 1),
            Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: _PreviewBody(m))),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: m,
        builder: (context, _) => CalcScaffold(
          title: 'Validation protocol author',
          description: m.subtitle,
          clearLabel: 'Reset',
          onClear: () {
            m.loadDefault();
            setState(() => tab = 0);
          },
          onExportPdf: _pdf,
          extraActions: [
            if (Navigator.of(context).canPop()) OutlinedButton.icon(onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back, size: 16), label: const Text('Back')),
            OutlinedButton.icon(onPressed: _preview, icon: const Icon(Icons.visibility_outlined, size: 16), label: const Text('Preview')),
            OutlinedButton.icon(onPressed: _copy, icon: const Icon(Icons.copy, size: 16), label: const Text('Copy as Markdown')),
          ],
          tabs: TabsBar(tabs: _tabs, index: tab, onChanged: (i) => setState(() => tab = i)),
          body: switch (tab) {
            0 => AuthorHeaderTab(m),
            1 => AuthorAcceptanceTab(m),
            2 => AuthorTextTab(m),
            3 => AuthorSequenceTab(m),
            _ => AuthorSignoffTab(m),
          },
        ),
      );
}

class _PreviewBody extends StatelessWidget {
  const _PreviewBody(this.m);
  final AuthorModel m;

  @override
  Widget build(BuildContext context) {
    final secs = authorPdfSections(m);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(m.documentTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      Text('${frameworkLabel(m.kind)} · ICH Q2(R2)'),
      const SizedBox(height: 12),
      for (final s in secs) ...[
        Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
        switch (s.kind) {
          PdfSectionKind.keyValue => KeyValueList([for (final p in s.pairs) KV(p.$1, p.$2)]),
          PdfSectionKind.table => ResultTable(headers: s.headers, rows: s.rows),
          PdfSectionKind.text => MdView(parseMd(s.body)),
        },
      ],
    ]);
  }
}
