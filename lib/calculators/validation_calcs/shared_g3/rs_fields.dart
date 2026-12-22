/// Inputs bound to the screen's [RsWire] by path, plus the editable tables the related-substances screens use.
library;

import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'rs_wire.dart';

/// Numeric input bound to [path].
class WNum extends StatelessWidget {
  const WNum(this.label, this.path, {super.key, this.unit});
  final String label;
  final String path;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final w = WireScope.of(context);
    return NumField(label: label, unit: unit, text: w.text(path), onChanged: (x) => w.set(path, x));
  }
}

/// Free-text input bound to [path].
class WText extends StatelessWidget {
  const WText(this.label, this.path, {super.key, this.hint});
  final String label;
  final String path;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final w = WireScope.of(context);
    return LabeledField(label: label, hint: hint, value: w.text(path), onChanged: (x) => w.set(path, x));
  }
}

/// Dropdown bound to [path]; [options] maps the stored value to its label.
class WSelect extends StatelessWidget {
  const WSelect(this.label, this.path, this.options, {super.key});
  final String label;
  final String path;
  final Map<String, String> options;

  @override
  Widget build(BuildContext context) {
    final w = WireScope.of(context);
    final cur = w.text(path);
    return DropdownField<String>(
      label: label,
      value: options.containsKey(cur) ? cur : options.keys.first,
      items: options.keys.toList(),
      itemLabel: (k) => options[k]!,
      onChanged: (x) => w.set(path, x ?? options.keys.first),
    );
  }
}

/// A responsive grid of fields: [columns] wide on a desktop, fewer when narrow.
class FieldGrid extends StatelessWidget {
  const FieldGrid(this.children, {super.key, this.columns = 4});
  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final n = c.maxWidth < 420 ? 1 : (c.maxWidth < 620 ? (columns > 2 ? 2 : columns) : columns);
        const gap = 12.0;
        final w = (c.maxWidth - gap * (n - 1)) / n;
        return Wrap(spacing: gap, runSpacing: gap, children: [for (final f in children) SizedBox(width: w, child: f)]);
      });
}

/// A row of boxes bound to path.0 ... path.N (peak areas and the like).
class WCells extends StatelessWidget {
  const WCells(this.label, this.path, {super.key, this.hint});
  final String label;
  final String path;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final w = WireScope.of(context);
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(hint == null ? label : '$label ($hint)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: cs.onSurface.withValues(alpha: 0.75))),
      const SizedBox(height: 6),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < w.count(path); i++)
          SizedBox(width: 92, child: GridTextCell(key: ValueKey('$path.$i'), value: w.text('$path.$i'), onChanged: (x) => w.set('$path.$i', x))),
      ]),
    ]);
  }
}

/// One column of a [WGrid]: [key] is the sub-path inside a row ('areas.0', 'sampleWt').
class RsCol {
  const RsCol(this.key, this.label, {this.w = 76, this.numeric = true});
  final String key;
  final String label;
  final double w;
  final bool numeric;
}

/// Editable table over the list of rows at [path]; one input per column. With [addRow] the last row can be
/// duplicated (blank) or removed, never below [minRows].
class WGrid extends StatelessWidget {
  const WGrid({super.key, required this.path, required this.cols, this.addRow = false, this.minRows = 1});
  final String path;
  final List<RsCol> cols;
  final bool addRow;
  final int minRows;

  @override
  Widget build(BuildContext context) {
    final w = WireScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final n = w.count(path);
    final head = TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cs.onSurface.withValues(alpha: 0.55));
    Widget cell(double width, Widget child) => SizedBox(width: width, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2), child: child));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            cell(30, Text('#', style: head)),
            for (final c in cols) cell(c.w, Text(c.label, style: head, overflow: TextOverflow.ellipsis)),
          ]),
          for (var i = 0; i < n; i++)
            Row(children: [
              cell(30, Text('${i + 1}', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.5)))),
              for (final c in cols)
                cell(c.w, GridTextCell(key: ValueKey('$path.$i.${c.key}'), numeric: c.numeric, value: w.text('$path.$i.${c.key}'), onChanged: (x) => w.set('$path.$i.${c.key}', x))),
            ]),
        ]),
      ),
      if (addRow)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            TextButton.icon(onPressed: () => w.addRow(path), icon: const Icon(Icons.add, size: 16), label: const Text('Row')),
            TextButton.icon(onPressed: n <= minRows ? null : () => w.removeRow(path), icon: const Icon(Icons.remove, size: 16), label: const Text('Row')),
          ]),
        ),
    ]);
  }
}
