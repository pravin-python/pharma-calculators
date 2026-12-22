import 'package:flutter/material.dart';

import '../../ui/ui.dart';
import 'common.dart';
import 'wire.dart';

/// Numeric (or free text, [text] true) field bound to a [Wire] path.
class WField extends StatelessWidget {
  const WField(this.wire, this.path, this.label, {super.key, this.unit, this.text = false});
  final Wire wire;
  final String path;
  final String label;
  final String? unit;
  final bool text;

  @override
  Widget build(BuildContext context) => text
      ? LabeledField(label: label, value: wire.text(path), unit: unit, onChanged: (v) => wire.set(path, v))
      : NumField(label: label, text: wire.text(path), unit: unit, onChanged: (v) => wire.set(path, v));
}

/// Dropdown bound to a [Wire] path; [options] are the stored strings.
class WChoice extends StatelessWidget {
  const WChoice(this.wire, this.path, this.label, this.options, {super.key, this.labels = const {}});
  final Wire wire;
  final String path;
  final String label;
  final List<String> options;
  final Map<String, String> labels;

  @override
  Widget build(BuildContext context) {
    final v = wire.text(path);
    return DropdownField<String>(
      label: label,
      value: options.contains(v) ? v : options.first,
      items: options,
      itemLabel: (o) => labels[o] ?? o,
      onChanged: (o) => wire.set(path, o ?? options.first),
    );
  }
}

/// Numbered row of fields for the list at [path] (peak areas and the like); the list length is the wire's.
class WCells extends StatelessWidget {
  const WCells(this.wire, this.path, this.label, {super.key});
  final Wire wire;
  final String path;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cells = wire.list(path);
    return AreaFields(
      label: label,
      values: [for (final c in cells) c.toString()],
      onChanged: (i, v) => wire.set('$path.$i', v),
    );
  }
}

/// A column of an editable [WTable]: [key] is the map key inside each row.
class WColumn {
  const WColumn(this.key, this.title, {this.flex = 1, this.numeric = true, this.choices});
  final String key;
  final String title;
  final int flex;
  final bool numeric;

  /// A dropdown instead of a text cell.
  final List<String>? choices;
}

/// Editable table over the list of row maps at [path], with Add / Remove row buttons.
class WTable extends StatelessWidget {
  const WTable(this.wire, this.path, this.columns, {super.key, this.addLabel = 'Add row', this.keepKeys = const {}});
  final Wire wire;
  final String path;
  final List<WColumn> columns;
  final String addLabel;

  /// Keys whose text a new row copies from the row above.
  final Set<String> keepKeys;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rows = wire.list(path);
    Widget head(String t, int flex, bool right) => Expanded(
        flex: flex,
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Align(alignment: right ? Alignment.centerRight : Alignment.centerLeft, child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)))));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: 140.0 * columns.length + 56,
          child: Column(children: [
            Container(
              height: 38,
              decoration: BoxDecoration(color: cs.onSurface.withValues(alpha: 0.04), border: Border(bottom: BorderSide(color: cs.outlineVariant))),
              child: Row(children: [
                const SizedBox(width: 40, child: Center(child: Text('#', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)))),
                for (final c in columns) head(c.title, c.flex, c.numeric),
              ]),
            ),
            for (var r = 0; r < rows.length; r++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  SizedBox(width: 40, child: Center(child: Text('${r + 1}'))),
                  for (final c in columns)
                    Expanded(
                      flex: c.flex,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: c.choices != null
                            ? _Choice(
                                value: wire.text('$path.$r.${c.key}'),
                                choices: c.choices!,
                                onChanged: (v) => wire.set('$path.$r.${c.key}', v))
                            : GridTextCell(
                                key: ValueKey('$path-$r-${c.key}'),
                                value: wire.text('$path.$r.${c.key}'),
                                numeric: c.numeric,
                                onChanged: (v) => wire.set('$path.$r.${c.key}', v)),
                      ),
                    ),
                ]),
              ),
          ]),
        ),
      ),
      RowButtons(
        addLabel: addLabel,
        onAdd: () => wire.addRow(path, keepKeys: keepKeys),
        onRemove: rows.length > 1 ? () => wire.removeLastRow(path) : null,
      ),
    ]);
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.value, required this.choices, required this.onChanged});
  final String value;
  final List<String> choices;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        initialValue: choices.contains(value) ? value : choices.first,
        isExpanded: true,
        decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
        items: [for (final c in choices) DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))],
        onChanged: (v) => onChanged(v ?? choices.first),
      );
}
