/// Searchable multi-select over a catalog (solvents, elements) with a group filter and quick-select buttons.
library;

import 'package:flutter/material.dart';

class PickerItem {
  const PickerItem({required this.id, required this.label, required this.group, required this.tooltip, this.search = ''});
  final String id;
  final String label;

  /// Class shown on the chip and used by the group filter.
  final String group;
  final String tooltip;

  /// Extra text matched by the search box (besides the label).
  final String search;
}

class CatalogPicker extends StatefulWidget {
  const CatalogPicker({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    required this.groups,
    this.groupLabel = _defaultGroupLabel,
    this.searchHint = 'Search',
    this.tagPrefix = '',
    this.quickActions = const [],
  });

  final List<PickerItem> items;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  final List<String> groups;
  final String Function(String) groupLabel;
  final String searchHint;

  /// Put before the group on each chip (e.g. 'C' gives "Methanol  C2").
  final String tagPrefix;

  /// Extra buttons next to "Select shown" / "Clear selection": label + the selection they produce.
  final List<(String, List<String> Function(List<String> current))> quickActions;

  static String _defaultGroupLabel(String g) => 'Class $g';

  @override
  State<CatalogPicker> createState() => _CatalogPickerState();
}

class _CatalogPickerState extends State<CatalogPicker> {
  String query = '';
  String group = 'all';

  List<PickerItem> get visible {
    final q = query.trim().toLowerCase();
    return [
      for (final i in widget.items)
        if ((group == 'all' || i.group == group) && (q.isEmpty || i.label.toLowerCase().contains(q) || i.search.toLowerCase().contains(q))) i,
    ];
  }

  void _toggle(String id) {
    final cur = List<String>.of(widget.selected);
    cur.contains(id) ? cur.remove(id) : cur.add(id);
    widget.onChanged(cur);
  }

  @override
  Widget build(BuildContext context) {
    final shown = visible;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        SizedBox(
          width: 220,
          child: TextField(
            key: const ValueKey('picker-search'),
            decoration: InputDecoration(hintText: widget.searchHint, prefixIcon: const Icon(Icons.search, size: 18), isDense: true),
            onChanged: (v) => setState(() => query = v),
          ),
        ),
        for (final g in ['all', ...widget.groups])
          ChoiceChip(label: Text(g == 'all' ? 'All' : widget.groupLabel(g)), selected: group == g, onSelected: (_) => setState(() => group = g)),
        OutlinedButton(
          onPressed: () => widget.onChanged({...widget.selected, for (final i in shown) i.id}.toList()),
          child: const Text('Select shown'),
        ),
        for (final (label, make) in widget.quickActions) OutlinedButton(onPressed: () => widget.onChanged(make(widget.selected)), child: Text(label)),
        OutlinedButton(onPressed: () => widget.onChanged(const []), child: const Text('Clear selection')),
      ]),
      const SizedBox(height: 12),
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 220),
        child: SingleChildScrollView(
          child: shown.isEmpty
              ? const Padding(padding: EdgeInsets.all(8), child: Text('No match.'))
              : Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final i in shown)
                    Tooltip(
                      message: i.tooltip,
                      child: FilterChip(
                        key: ValueKey('pick-${i.id}'),
                        label: Text('${i.label}  ${widget.tagPrefix}${i.group}', style: const TextStyle(fontSize: 12)),
                        selected: widget.selected.contains(i.id),
                        onSelected: (_) => _toggle(i.id),
                      ),
                    ),
                ]),
        ),
      ),
    ]);
  }
}
