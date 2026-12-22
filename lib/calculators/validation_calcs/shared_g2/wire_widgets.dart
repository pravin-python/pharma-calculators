/// Input widgets bound to a [Wire] path.
library;

import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'wire.dart';

/// Responsive wrap of fixed-width fields.
class FieldWrap extends StatelessWidget {
  const FieldWrap(this.children, {super.key, this.width = 180});
  final List<Widget> children;
  final double width;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 12, runSpacing: 12, children: [for (final c in children) SizedBox(width: width, child: c)]);
}

/// Numeric (or free text, [text] true) field bound to a wire path.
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

/// Dropdown bound to a wire path; [options] are the stored strings, [labels] their display text.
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

/// Numbered row of numeric fields for the string list at [path] (peak areas and the like).
class WCells extends StatelessWidget {
  const WCells(this.wire, this.path, this.label, {super.key});
  final Wire wire;
  final String path;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cells = wire.list(path);
    return FieldWrap([
      for (var i = 0; i < cells.length; i++) NumField(label: '$label ${i + 1}', text: cells[i].toString(), onChanged: (v) => wire.set('$path.$i', v)),
    ], width: 130);
  }
}

/// A column of a [WTable]; [key] is a sub-path inside each row ('name', 'areas.0').
class WColumn {
  const WColumn(this.key, this.title, {this.width = 110, this.numeric = true});
  final String key;
  final String title;
  final double width;

  /// false = free text (names).
  final bool numeric;
}

/// Editable table over the list of rows at [path]. With [growable] it has Add / Remove row buttons.
class WTable extends StatelessWidget {
  const WTable(this.wire, this.path, this.columns, {super.key, this.growable = false, this.addLabel = 'Add row', this.keepKeys = const {}, this.minRows = 1});
  final Wire wire;
  final String path;
  final List<WColumn> columns;
  final bool growable;
  final String addLabel;
  final int minRows;

  /// Keys whose text a new row copies from the row above.
  final Set<String> keepKeys;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rows = wire.list(path);
    const head = TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5);
    final width = 44.0 + columns.fold<double>(0, (a, c) => a + c.width);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: width,
          child: Column(children: [
            Container(
              height: 38,
              decoration: BoxDecoration(color: cs.onSurface.withValues(alpha: 0.04), border: Border(bottom: BorderSide(color: cs.outlineVariant))),
              child: Row(children: [
                const SizedBox(width: 44, child: Center(child: Text('#', style: head))),
                for (final c in columns) SizedBox(width: c.width, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text(c.title, style: head, overflow: TextOverflow.ellipsis))),
              ]),
            ),
            for (var r = 0; r < rows.length; r++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  SizedBox(width: 44, child: Center(child: Text('${r + 1}'))),
                  for (final c in columns)
                    SizedBox(
                      width: c.width,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: GridTextCell(
                          key: ValueKey('$path-$r-${c.key}'),
                          value: wire.text('$path.$r.${c.key}'),
                          numeric: c.numeric,
                          onChanged: (v) => wire.set('$path.$r.${c.key}', v),
                        ),
                      ),
                    ),
                ]),
              ),
          ]),
        ),
      ),
      if (growable)
        Row(children: [
          TextButton.icon(onPressed: () => wire.addRow(path, keepKeys: keepKeys), icon: const Icon(Icons.add, size: 16), label: Text(addLabel)),
          if (rows.length > minRows) TextButton.icon(onPressed: () => wire.removeLastRow(path, min: minRows), icon: const Icon(Icons.remove, size: 16), label: const Text('Remove last')),
        ]),
    ]);
  }
}
