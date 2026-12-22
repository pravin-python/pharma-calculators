import 'package:flutter/material.dart';

import '../../../engines/protocol/protocol_build.dart';
import '../../../ui/ui.dart';
import 'gchs_model.dart';
import 'gchs_pdf.dart';

/// In-app protocol viewer (the "View protocol" dialog).
Future<void> showGchsProtocol(BuildContext context, GchsModel m) async {
  final BuiltProtocol built;
  try {
    built = m.protocol();
  } catch (e) {
    showToast(context, 'The protocol could not be written.');
    return;
  }
  final secs = protocolReportSections(built.doc, built.solutions);
  await showDialog<void>(
    context: context,
    builder: (ctx) => Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: Text('Protocol - ${m.productName}'),
          actions: [
            TextButton.icon(
                key: const ValueKey('gchs-protocol-pdf'),
                onPressed: () => exportPdf(ctx, title: 'GCHS Validation Protocol', sections: protocolPdfSections(built.doc, built.solutions)),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Export PDF')),
            IconButton(tooltip: 'Close', icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final s in secs)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Section(
                  title: s.title,
                  child: s.heads == null
                      ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          for (final r in s.rows)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Expanded(flex: 2, child: Text(r[0])),
                                Expanded(flex: 5, child: Text(r.length > 1 ? r[1] : '', style: const TextStyle(fontWeight: FontWeight.w600))),
                              ]),
                            ),
                        ])
                      : s.heads!.length == 1
                          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final r in s.rows) Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(r[0]))])
                          : ResultTable(headers: s.heads!, rows: s.rows),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
