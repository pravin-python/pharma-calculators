import 'package:flutter/material.dart';

import '../../engines/rs_shared.dart' show complies;
import '../../ui/ui.dart';

/// Number as fixed text, '-' when there is nothing to show.
String fx(num? v, int dp, [String none = '-']) => v == null || !v.isFinite ? none : v.toStringAsFixed(dp);

/// Text of an optional engine string, '-' when empty.
String sx(Object? s) => s == null || s.toString().isEmpty ? '-' : s.toString();

List<String> blanks(int n) => List<String>.filled(n, '');

/// [v] cut or padded with blanks to [n] entries.
List<String> resized(List<String> v, int n) => v.length >= n ? v.sublist(0, n) : [...v, ...blanks(n - v.length)];

/// Pass / fail chip for an engine status word ('Complies' / 'Does Not Comply'); null when nothing was judged.
Verdict? verdictOf(String? status) => status == null ? null : (status == complies ? Verdict.pass : Verdict.fail);

/// Wraps its children in a responsive grid of equal-width fields.
class FieldWrap extends StatelessWidget {
  const FieldWrap(this.children, {super.key, this.width = 180});
  final List<Widget> children;
  final double width;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 12, runSpacing: 12, children: [for (final c in children) SizedBox(width: width, child: c)]);
}

/// A "Standard injections"-style row of numbered peak-area fields.
class AreaFields extends StatelessWidget {
  const AreaFields({super.key, required this.label, required this.values, required this.onChanged});
  final String label;
  final List<String> values;
  final void Function(int index, String value) onChanged;

  @override
  Widget build(BuildContext context) => FieldWrap([
        for (var i = 0; i < values.length; i++) NumField(label: '$label ${i + 1}', text: values[i], onChanged: (v) => onChanged(i, v)),
      ], width: 130);
}

/// Pass/fail banner for an overall engine status ('Complies' ...); nothing when null.
class StatusBanner extends StatelessWidget {
  const StatusBanner(this.status, {super.key, this.detail = ''});
  final String? status;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final s = status;
    if (s == null) return const SizedBox.shrink();
    final ok = s == complies;
    return InfoBanner('${ok ? 'Complies.' : 'Does not comply.'}${detail.isEmpty ? '' : ' $detail'}', kind: ok ? BannerKind.success : BannerKind.error);
  }
}

/// A small "+ Add" / "- Remove" pair under a growing table.
class RowButtons extends StatelessWidget {
  const RowButtons({super.key, required this.addLabel, required this.onAdd, this.onRemove, this.removeLabel = 'Remove last'});
  final String addLabel;
  final VoidCallback onAdd;
  final VoidCallback? onRemove;
  final String removeLabel;

  @override
  Widget build(BuildContext context) => Row(children: [
        TextButton.icon(onPressed: onAdd, icon: const Icon(Icons.add, size: 16), label: Text(addLabel)),
        if (onRemove != null) TextButton.icon(onPressed: onRemove, icon: const Icon(Icons.remove, size: 16), label: Text(removeLabel)),
      ]);
}

/// Peak area of an imported injection as typed text (whole numbers without a decimal point).
String areaText(ImportInjection i) {
  final a = i.area;
  if (a == null) return '';
  return a == a.roundToDouble() ? a.toInt().toString() : a.toString();
}

/// Offers Undo after an import filled [count] values.
void toastFilled(BuildContext context, int count, VoidCallback undo) =>
    showToast(context, count > 0 ? 'Filled $count value${count == 1 ? '' : 's'} from the file.' : 'No matching values found in the file.',
        actionLabel: count > 0 ? 'Undo' : null, onAction: undo);
