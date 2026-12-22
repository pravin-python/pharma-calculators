import 'package:flutter/widgets.dart';

import '../../ui/ui.dart';

/// [DropdownField] that follows [value] when it is changed from outside (Example / Clear / Import): the kit's
/// dropdown only reads its value when it is built, so the selection is part of the widget key.
class KeyedDropdown<T> extends StatelessWidget {
  const KeyedDropdown({super.key, required this.label, required this.value, required this.items, required this.onChanged, this.itemLabel});
  final String label;
  final T? value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final String Function(T)? itemLabel;

  @override
  Widget build(BuildContext context) =>
      DropdownField<T>(key: ValueKey('$label-$value'), label: label, value: value, items: items, itemLabel: itemLabel, onChanged: onChanged);
}
