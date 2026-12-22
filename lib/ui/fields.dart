import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engines/js_compat_b.dart' show parseCell;

/// Parses a typed cell like the engines do: String/num in, `double?` out; '' / non-numeric / non-finite -> null.
double? parseNum(Object? v) => parseCell(v);

/// Text field that keeps its controller in sync with an externally held [value] (so "Example"/"Clear"/Import
/// can overwrite what is typed) without fighting the cursor while the user types.
class _SyncedField extends StatefulWidget {
  const _SyncedField({
    required this.value,
    required this.onChanged,
    this.label,
    this.unit,
    this.hint,
    this.error,
    this.enabled = true,
    this.numeric = false,
    this.maxLines = 1,
    this.dense = false,
  });
  final String value;
  final ValueChanged<String> onChanged;
  final String? label;
  final String? unit;
  final String? hint;
  final String? error;
  final bool enabled;
  final bool numeric;
  final int maxLines;
  final bool dense;

  @override
  State<_SyncedField> createState() => _SyncedFieldState();
}

class _SyncedFieldState extends State<_SyncedField> {
  late final TextEditingController _c = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(_SyncedField old) {
    super.didUpdateWidget(old);
    if (widget.value != _c.text) {
      _c.value = TextEditingValue(text: widget.value, selection: TextSelection.collapsed(offset: widget.value.length));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final field = TextField(
      controller: _c,
      enabled: widget.enabled,
      maxLines: widget.maxLines,
            keyboardType: widget.numeric ? const TextInputType.numberWithOptions(decimal: true, signed: true) : null,
      inputFormatters: widget.numeric ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9eE+\-.,]'))] : null,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: widget.hint,
        errorText: widget.error,
        suffixText: widget.unit,
        suffixStyle: TextStyle(color: cs.onSurface.withValues(alpha: 0.6)),
        contentPadding: widget.dense ? const EdgeInsets.symmetric(horizontal: 8, vertical: 8) : null,
      ),
    );
    if (widget.label == null) return field;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(widget.label!, style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.75))),
      const SizedBox(height: 6),
      field,
    ]);
  }
}

/// Labelled text input (label above, optional unit suffix, error text). The text is held by you: pass [value]
/// and update it in [onChanged].
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.value, required this.onChanged, this.unit, this.hint, this.error, this.enabled = true, this.maxLines = 1});
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? unit;
  final String? hint;
  final String? error;
  final bool enabled;
  final int maxLines;

  @override
  Widget build(BuildContext context) => _SyncedField(
        label: label, value: value, onChanged: onChanged, unit: unit, hint: hint, error: error, enabled: enabled, maxLines: maxLines);
}

/// Labelled numeric input. Holds the raw text ([text]) and reports it; convert with [parseNum] (same rules as
/// the engines: empty / garbage = null). Only digits, sign, '.', ',' and 'e' can be typed.
///
///   NumField(label: 'Potency', unit: '%', text: potency, onChanged: (v) => setState(() => potency = v))
///   final p = parseNum(potency); // double?
class NumField extends StatelessWidget {
  const NumField({super.key, required this.label, required this.text, required this.onChanged, this.unit, this.hint, this.error, this.enabled = true});
  final String label;
  final String text;
  final ValueChanged<String> onChanged;
  final String? unit;
  final String? hint;

  /// Explicit error; when null and the text is non-empty but not a number, "Enter a number" is shown.
  final String? error;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final bad = error ?? (text.trim().isNotEmpty && parseNum(text) == null ? 'Enter a number' : null);
    return _SyncedField(label: label, value: text, onChanged: onChanged, unit: unit, hint: hint, error: bad, enabled: enabled, numeric: true);
  }
}

/// Labelled dropdown. [items] are the option strings; [value] must be one of them (or null).
class DropdownField<T> extends StatelessWidget {
  const DropdownField({super.key, required this.label, required this.value, required this.items, required this.onChanged, this.itemLabel, this.enabled = true});
  final String label;
  final T? value;
  final List<T> items;
  final ValueChanged<T?> onChanged;

  /// Text for an item (defaults to toString()).
  final String Function(T)? itemLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(label, style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.75))),
      const SizedBox(height: 6),
      DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        items: [for (final i in items) DropdownMenuItem<T>(value: i, child: Text(itemLabel?.call(i) ?? '$i'))],
        onChanged: enabled ? onChanged : null,
      ),
    ]);
  }
}

/// Label + switch on one row.
class SwitchField extends StatelessWidget {
  const SwitchField({super.key, required this.label, required this.value, required this.onChanged, this.subtitle});
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(label),
        subtitle: subtitle == null ? null : Text(subtitle!),
        value: value,
        onChanged: onChanged,
      );
}

/// Used by [DataGrid]: a bare text cell (no label).
class GridTextCell extends StatelessWidget {
  const GridTextCell({super.key, required this.value, required this.onChanged, this.numeric = true, this.enabled = true});
  final String value;
  final ValueChanged<String> onChanged;
  final bool numeric;
  final bool enabled;
  @override
  Widget build(BuildContext context) => _SyncedField(value: value, onChanged: onChanged, numeric: numeric, enabled: enabled, dense: true);
}
