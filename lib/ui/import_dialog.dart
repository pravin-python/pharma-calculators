import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'import_parse.dart';

/// A "What is in the file?" card in step 1. [id] is 'standards' | 'samples' | 'mixed' for the defaults; a role hint
/// of 'standards' / 'samples' forces that role onto every injection read, 'mixed' keeps the name-based guess.
class ImportChoice {
  const ImportChoice(this.id, this.title, this.subtitle);
  final String id;
  final String title;
  final String subtitle;
}

const List<ImportChoice> defaultImportChoices = [
  ImportChoice('standards', 'Standards', 'Standard injections and bracketing standards'),
  ImportChoice('samples', 'Samples', 'Sample injections of one or more batches'),
  ImportChoice('mixed', 'Mixed / not sure', 'Sorted by Sample ID, e.g. Standard_01, Assay_Sample_01'),
];

/// The 3-step Import dialog ("Import into (calculator)"): 1 what is in the file, 2 add files (csv / xlsx / txt are
/// read on the device; PDF / Word / pictures are reported as unsupported), 3 check & fill. Returns the [ImportResult]
/// when the user presses "Fill calculator", or null when cancelled.
///
/// To offer Undo after filling, keep a copy of your inputs before applying and
///   showToast(context, 'Filled N values', actionLabel: 'Undo', onAction: restore)
///
/// [pickFiles] can be injected (tests); by default the platform file picker is used.
Future<ImportResult?> showImportDialog(
  BuildContext context, {
  required String calculatorName,
  List<ImportChoice> choices = defaultImportChoices,
  Future<List<(String, Uint8List)>> Function()? pickFiles,
}) {
  return showDialog<ImportResult>(
    context: context,
    builder: (_) => _ImportDialog(calculatorName: calculatorName, choices: choices, pickFiles: pickFiles ?? _defaultPick),
  );
}

Future<List<(String, Uint8List)>> _defaultPick() async {
  final picked = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['csv', 'tsv', 'txt', 'xlsx', 'pdf', 'doc', 'docx'],
  );
  return [for (final f in picked) (f.name, await f.readAsBytes())];
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog({required this.calculatorName, required this.choices, required this.pickFiles});
  final String calculatorName;
  final List<ImportChoice> choices;
  final Future<List<(String, Uint8List)>> Function() pickFiles;
  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  int step = 0;
  String? choice;
  final files = <(String, Uint8List)>[];
  final injections = <ImportInjection>[];
  final notes = <String>[];
  bool busy = false;

  Future<void> _add() async {
    final f = await widget.pickFiles();
    if (f.isNotEmpty) setState(() => files.addAll(f));
  }

  Future<void> _read() async {
    setState(() => busy = true);
    injections.clear();
    notes.clear();
    for (final (name, bytes) in files) {
      final r = parseImportFile(name, bytes);
      if (r.kind == 'injections') {
        for (final i in r.injections) {
          if (choice == 'standards') i.role = 'standard';
          if (choice == 'samples') i.role = 'sample';
        }
        injections.addAll(r.injections);
        notes.add('$name: ${r.note}');
      } else {
        notes.add('$name: ${r.note}');
      }
    }
    setState(() {
      busy = false;
      step = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final titles = ['What & files', 'Add the files', 'Check & fill'];
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('Import into ${widget.calculatorName}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.of(context).pop()),
            ]),
            Text('Step ${step + 1} of 3 · ${titles[step]}', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6), fontSize: 12.5)),
            const SizedBox(height: 14),
            Flexible(child: SingleChildScrollView(child: _body(context))),
            const SizedBox(height: 14),
            _footer(context),
          ]),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    switch (step) {
      case 0:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('What is in the file?', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(spacing: 12, runSpacing: 12, children: [
            for (final c in widget.choices)
              InkWell(
                key: ValueKey('choice-${c.id}'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => choice = c.id),
                child: Container(
                  width: 250,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: choice == c.id ? cs.primary : cs.outlineVariant, width: choice == c.id ? 2 : 1),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(c.subtitle, style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.7))),
                  ]),
                ),
              ),
          ]),
        ]);
      case 1:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          InkWell(
            onTap: _add,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 30),
              decoration: BoxDecoration(border: Border.all(color: cs.outlineVariant), borderRadius: BorderRadius.circular(12)),
              child: Column(children: [
                const Icon(Icons.upload_file_outlined, size: 32),
                const SizedBox(height: 8),
                const Text('Drop reports, an STP or a spreadsheet here'),
                const SizedBox(height: 10),
                OutlinedButton(key: const ValueKey('choose-files'), onPressed: _add, child: const Text('Choose files')),
                const SizedBox(height: 8),
                Text('Excel (.xlsx), .csv, .txt · up to 15 MB each. PDF / Word need the server.', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          Text('Files are read on your device; nothing is uploaded or stored.', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
          const SizedBox(height: 8),
          for (var i = 0; i < files.length; i++)
            ListTile(
              dense: true,
              leading: const Icon(Icons.description_outlined),
              title: Text(files[i].$1),
              subtitle: Text('${(files[i].$2.length / 1024).toStringAsFixed(1)} KB'),
              trailing: IconButton(icon: const Icon(Icons.close, size: 16), onPressed: () => setState(() => files.removeAt(i))),
            ),
        ]);
      default:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Read ${files.length} file${files.length == 1 ? '' : 's'}', style: const TextStyle(fontWeight: FontWeight.w700)),
          for (final n in notes) Padding(padding: const EdgeInsets.only(top: 4), child: Text(n, style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.7)))),
          const SizedBox(height: 10),
          if (injections.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 22,
                columns: const [DataColumn(label: Text('Name')), DataColumn(label: Text('Role')), DataColumn(label: Text('Area'), numeric: true), DataColumn(label: Text('RT'), numeric: true), DataColumn(label: Text('Height'), numeric: true), DataColumn(label: Text(''))],
                rows: [
                  for (var i = 0; i < injections.length; i++)
                    DataRow(cells: [
                      DataCell(Text(injections[i].name)),
                      DataCell(DropdownButton<String>(
                        value: injections[i].role,
                        underline: const SizedBox.shrink(),
                        items: const [
                          DropdownMenuItem(value: 'standard', child: Text('standard')),
                          DropdownMenuItem(value: 'sample', child: Text('sample')),
                          DropdownMenuItem(value: 'blank', child: Text('blank')),
                        ],
                        onChanged: (v) => setState(() => injections[i].role = v ?? 'sample'),
                      )),
                      DataCell(Text(injections[i].area?.toString() ?? '')),
                      DataCell(Text(injections[i].rt?.toString() ?? '')),
                      DataCell(Text(injections[i].height?.toString() ?? '')),
                      DataCell(IconButton(tooltip: 'Remove', icon: const Icon(Icons.close, size: 16), onPressed: () => setState(() => injections.removeAt(i)))),
                    ]),
                ],
              ),
            )
          else
            const Text('Nothing could be read from these files.'),
          const SizedBox(height: 10),
          Text('Values go in only after you press Fill.', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
        ]);
    }
  }

  Widget _footer(BuildContext context) {
    switch (step) {
      case 0:
        return Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          const SizedBox(width: 8),
          FilledButton(key: const ValueKey('next'), onPressed: choice == null ? null : () => setState(() => step = 1), child: const Text('Next')),
        ]);
      case 1:
        return Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(onPressed: () => setState(() => step = 0), child: const Text('Back')),
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          const SizedBox(width: 8),
          FilledButton(key: const ValueKey('read'), onPressed: files.isEmpty || busy ? null : _read, child: Text(busy ? 'Reading...' : 'Read file')),
        ]);
      default:
        return Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(onPressed: () => setState(() => step = 1), child: const Text('Back')),
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          const SizedBox(width: 8),
          FilledButton(
            key: const ValueKey('fill'),
            onPressed: injections.isEmpty
                ? null
                : () => Navigator.of(context).pop(ImportResult(kind: 'injections', injections: List.of(injections), note: notes.join('\n'))),
            child: Text('Fill calculator (${injections.length} values)'),
          ),
        ]);
    }
  }
}
