// "View protocol" dialog + PDF section conversion for the protocol document of the design engines, plus the
// shared-preferences persistence of the last form.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../engines/protocol/protocol_build.dart';
import '../../../ui/ui.dart';

/// Opens the full-screen style protocol dialog (rendered [sections]); [onExport] is the Export PDF handler.
Future<void> showProtocolDialog(BuildContext context, {required String title, required String subtitle, required List<ReportSection> sections, required VoidCallback onExport}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      key: const ValueKey('protocol-dialog'),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Column(children: [
          Container(
            color: const Color(0xFF111111),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(children: [
              IconButton(tooltip: 'Back', onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.arrow_back, color: Colors.white)),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                  Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
              IconButton(tooltip: 'Print / Export PDF', onPressed: onExport, icon: const Icon(Icons.picture_as_pdf_outlined, color: Colors.white)),
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(20), children: [
              for (final s in sections) ...[
                Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
                if (s.heads == null)
                  Column(children: [
                    for (final r in s.rows)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          SizedBox(width: 190, child: Text(r.first, style: const TextStyle(color: Colors.black54, fontSize: 13))),
                          Expanded(child: SelectableText(r.length > 1 ? r[1] : '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                        ]),
                      ),
                  ])
                else if (s.heads!.length == 1 && s.heads!.first == 'Text')
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final r in s.rows) Padding(padding: const EdgeInsets.only(bottom: 3), child: SelectableText(r.first, style: const TextStyle(fontSize: 13)))])
                else
                  ResultTable(headers: s.heads!, rows: s.rows),
              ],
            ]),
          ),
        ]),
      ),
    ),
  );
}

/// ReportSection (protocol engine) -> PdfSection.
List<PdfSection> reportToPdf(List<ReportSection> sections) => [
      for (final s in sections)
        if (s.heads == null)
          PdfSection.keyValue(s.title, [for (final r in s.rows) (r.first, r.length > 1 ? r[1] : '')])
        else if (s.heads!.length == 1 && s.heads!.first == 'Text')
          PdfSection.text(s.title, s.rows.map((r) => r.first).join('\n'))
        else
          PdfSection.table(s.title, s.heads!, s.rows),
    ];

/// Approval block of the PDF (Prepared / Reviewed / Approved by).
PdfSection approvalSection() => PdfSection.text('Approval', 'Prepared by: ____________________   Sign: ____________   Date: ___/___/______\n\nReviewed by: ____________________   Sign: ____________   Date: ___/___/______\n\nApproved by: ____________________   Sign: ____________   Date: ___/___/______');

/// Persists / restores the last form (a JSON map) in shared_preferences. All failures are swallowed
/// (no plugin in tests, corrupt data, ...).
class FormStore {
  const FormStore(this.key);
  final String key;
  Future<Map<String, dynamic>?> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString(key);
      if (s == null) return null;
      return jsonDecode(s) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(Map<String, dynamic> form) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(key, jsonEncode(form));
    } catch (_) {}
  }

  Future<void> remove() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove(key);
    } catch (_) {}
  }
}
