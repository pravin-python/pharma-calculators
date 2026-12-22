/// Dialog to pick a nitrosamine from the common list or search the 304-entry FDA / EMA database.
library;

import 'package:flutter/material.dart';

import '../../engines/nitrosamine.dart';
import '../../ui/ui.dart';

/// Short name used in the calculators: the abbreviation when there is one.
String nitrosamineShortName(NitrosamineEntry e) => (e.abbr ?? '').isNotEmpty ? e.abbr! : e.name;

final _common = [for (final e in nitrosamineCatalog) if (e.limitType != 'CPCA') e];

Future<NitrosamineEntry?> showNitrosaminePicker(BuildContext context) =>
    showDialog<NitrosamineEntry>(context: context, builder: (_) => const _PickerDialog());

class _PickerDialog extends StatefulWidget {
  const _PickerDialog();
  @override
  State<_PickerDialog> createState() => _PickerDialogState();
}

class _PickerDialogState extends State<_PickerDialog> {
  int mode = 0;
  String query = '';

  @override
  Widget build(BuildContext context) {
    final found = mode == 0 ? null : searchNitrosamines(query);
    final list = mode == 0 ? _common : found!.results;
    final total = mode == 0 ? _common.length : found!.total;
    return AlertDialog(
      title: const Text('Pick from FDA database'),
      content: SizedBox(
        width: 520,
        height: 460,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TabsBar(tabs: const ['Common nitrosamines', 'FDA database'], index: mode, onChanged: (i) => setState(() => mode = i)),
          if (mode == 1)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: TextField(
                key: const ValueKey('nitro-search'),
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Search name, abbreviation or drug', isDense: true),
                onChanged: (v) => setState(() => query = v),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('No matches'))
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final e = list[i];
                      return ListTile(
                        dense: true,
                        title: Text(nitrosamineShortName(e), style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${e.name != nitrosamineShortName(e) ? '${e.name} - ' : ''}${e.source} - ${e.limitType}${e.cat == null ? '' : ' cat ${e.cat}'} - ${e.aiText}'),
                        onTap: () => Navigator.of(context).pop(e),
                      );
                    },
                  ),
          ),
          if (total > list.length) Text('Showing ${list.length} of $total; refine the search.', style: const TextStyle(fontSize: 11)),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel'))],
    );
  }
}
