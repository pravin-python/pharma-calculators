// Shared building blocks of the Assay and Dissolution validation-design sheets (collapsible cards, chip rows,
// step / level editors, empty state, sticky calculate bar, group colours, small helpers).
import 'package:flutter/material.dart';

import '../../../engines/design/js_compat.dart' show trimNum;
import '../../../ui/ui.dart';

/// Number text without trailing zeros (`dp` decimals max), '-' when null.
String fmt(num? x, [int dp = 3]) => x == null || !x.isFinite ? '-' : trimNum(x, dp);

/// Positive numbers of a comma / space separated list.
List<double> parseList(String s) => [
      for (final t in s.split(RegExp(r'[,;\s]+'))) if (parseNum(t) case final n? when n > 0) n,
    ];

double numOr(String? s, double d) => parseNum(s) ?? d;

/// Reads a string field of a form map.
String sv(Map m, String k) => (m[k] ?? '').toString();

const Map<String, String> groupTitle = {
  'stock': 'Standard & Stock Solutions',
  'sst': 'System Suitability',
  'spec': 'Specificity',
  'lin': 'Linearity',
  'mp': 'Method Precision',
  'ip': 'Intermediate Precision',
  'acc': 'Accuracy',
  'range': 'Range',
  'rob': 'Robustness',
  'filt': 'Filter Study',
  'stab': 'Solution Stability',
  'cu': 'Content Uniformity',
};
const Map<String, String> groupShort = {
  'stock': 'Stock / Standard',
  'sst': 'System suitability',
  'spec': 'Specificity',
  'lin': 'Linearity',
  'mp': 'Method precision',
  'ip': 'Intermediate precision',
  'acc': 'Accuracy',
  'range': 'Range',
  'rob': 'Robustness',
  'filt': 'Filter study',
  'stab': 'Solution stability',
  'cu': 'Content uniformity',
};
const Map<String, Color> _groupColor = {
  'stock': Color(0xFF546E7A),
  'sst': Color(0xFF00897B),
  'spec': Color(0xFF7B1FA2),
  'lin': Color(0xFF1565C0),
  'mp': Color(0xFFEF6C00),
  'ip': Color(0xFFD84315),
  'acc': Color(0xFF2E7D32),
  'range': Color(0xFF388E3C),
  'rob': Color(0xFFC2185B),
  'filt': Color(0xFF00838F),
  'stab': Color(0xFF6A1B9A),
  'cu': Color(0xFF689F38),
};
Color groupColor(String g) => _groupColor[g] ?? const Color(0xFF455A64);

/// Small coloured code chip ("STD-STK-1").
class CodeChip extends StatelessWidget {
  const CodeChip(this.code, {super.key, this.group = 'stock'});
  final String code;
  final String group;
  @override
  Widget build(BuildContext context) {
    final c = groupColor(group);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6), border: Border.all(color: c.withValues(alpha: 0.4))),
      child: Text(code, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c, fontFamily: 'monospace')),
    );
  }
}

/// Card with a clickable header (title, optional subtitle / badge) and a body that shows when [open].
class Collapsible extends StatelessWidget {
  const Collapsible({super.key, required this.title, required this.open, required this.onToggle, required this.child, this.subtitle, this.badge, this.leading});
  final String title;
  final String? subtitle;
  final String? badge;
  final Widget? leading;
  final bool open;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(children: [
              if (leading != null) ...[leading!, const SizedBox(width: 10)],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                  if (subtitle != null) Text(subtitle!, style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
                ]),
              ),
              if (badge != null)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: cs.onSurface.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(20)),
                  child: Text(badge!, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                ),
              Icon(open ? Icons.expand_less : Icons.expand_more, color: cs.onSurface.withValues(alpha: 0.5)),
            ]),
          ),
        ),
        if (open) ...[
          Divider(height: 1, color: cs.outlineVariant),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ]),
    );
  }
}

/// Fields side by side (2 columns when wide enough, 1 otherwise). [cols] = max columns.
class FieldGrid extends StatelessWidget {
  const FieldGrid({super.key, required this.children, this.cols = 2, this.minWidth = 200});
  final List<Widget> children;
  final int cols;
  final double minWidth;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        var n = cols;
        while (n > 1 && (c.maxWidth - 12.0 * (n - 1)) / n < minWidth) {
          n--;
        }
        final w = (c.maxWidth - 12.0 * (n - 1)) / n;
        return Wrap(spacing: 12, runSpacing: 12, children: [for (final ch in children) SizedBox(width: w, child: ch)]);
      });
}

/// Single-select chip row ("All | Stocks | ...").
class ChipRow extends StatelessWidget {
  const ChipRow({super.key, required this.options, required this.value, required this.onChanged});
  final List<(String id, String label)> options;
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (id, label) in options) ChoiceChip(label: Text(label), selected: value == id, onSelected: (_) => onChanged(id)),
      ]);
}

/// Parameter card: checkbox + title + description, body visible when [on].
class ParamCard extends StatelessWidget {
  const ParamCard({super.key, required this.title, required this.subtitle, required this.on, required this.onChanged, this.icon = Icons.science_outlined, this.body});
  final String title;
  final String subtitle;
  final bool on;
  final ValueChanged<bool> onChanged;
  final IconData icon;
  final Widget? body;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          InkWell(
            onTap: () => onChanged(!on),
            child: Row(children: [
              Checkbox(value: on, onChanged: (v) => onChanged(v ?? false)),
              Icon(icon, size: 18, color: cs.onSurface.withValues(alpha: 0.6)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
                ]),
              ),
            ]),
          ),
          if (on && body != null) Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 4), child: body),
        ]),
      ),
    );
  }
}

/// Editable "Aliquot (mL) -> Into flask (mL)" rows. [steps] is a list of {aliquot, to} string maps.
class DilutionStepsEditor extends StatelessWidget {
  const DilutionStepsEditor({super.key, required this.steps, required this.onChanged, required this.onAdd, required this.onRemove, this.aliquotKey = 'aliquot', this.toKey = 'to'});
  final List<Map<String, dynamic>> steps;
  final void Function(Map<String, dynamic> step, String key, String value) onChanged;
  final VoidCallback onAdd;
  final void Function(int index) onRemove;
  final String aliquotKey;
  final String toKey;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < steps.length; i++)
          Padding(
            key: ObjectKey(steps[i]),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              CircleAvatar(radius: 12, child: Text('${i + 1}', style: const TextStyle(fontSize: 11))),
              const SizedBox(width: 10),
              Expanded(child: NumField(label: 'Aliquot (mL)', text: sv(steps[i], aliquotKey), onChanged: (v) => onChanged(steps[i], aliquotKey, v))),
              const Padding(padding: EdgeInsets.fromLTRB(8, 0, 8, 12), child: Icon(Icons.arrow_forward, size: 16)),
              Expanded(child: NumField(label: 'Into flask (mL)', text: sv(steps[i], toKey), onChanged: (v) => onChanged(steps[i], toKey, v))),
              IconButton(tooltip: 'Remove', onPressed: () => onRemove(i), icon: const Icon(Icons.delete_outline, color: Color(0xFFC62828))),
            ]),
          ),
        TextButton.icon(onPressed: onAdd, icon: const Icon(Icons.add, size: 16), label: const Text('Add dilution step')),
      ]);
}

/// Editable list of % levels with a prefix chip (L-1 / A-1).
class LevelsEditor extends StatelessWidget {
  const LevelsEditor({super.key, required this.title, required this.prefix, required this.noun, required this.addLabel, required this.levels, required this.onChanged, required this.onAdd, required this.onRemove});
  final String title;
  final String prefix;
  final String noun;
  final String addLabel;
  final List<String> levels;
  final void Function(int index, String value) onChanged;
  final VoidCallback onAdd;
  final void Function(int index) onRemove;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
        Text('${levels.length} levels', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
      ]),
      const SizedBox(height: 8),
      for (var i = 0; i < levels.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            SizedBox(width: 44, child: CodeChip('$prefix-${i + 1}', group: 'lin')),
            const SizedBox(width: 8),
            Expanded(child: Text(noun, style: TextStyle(color: cs.onSurface.withValues(alpha: 0.7)))),
            SizedBox(width: 130, child: LabeledField(label: '', value: levels[i], unit: '%', onChanged: (v) => onChanged(i, v))),
            IconButton(tooltip: 'Remove', onPressed: () => onRemove(i), icon: const Icon(Icons.delete_outline, color: Color(0xFFC62828))),
          ]),
        ),
      TextButton.icon(onPressed: onAdd, icon: const Icon(Icons.add, size: 16), label: Text(addLabel)),
    ]);
  }
}

/// "Not calculated yet" empty state.
class EmptyDesign extends StatelessWidget {
  const EmptyDesign({super.key, required this.onGo});
  final VoidCallback onGo;
  @override
  Widget build(BuildContext context) => CardBox(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(children: [
            const Icon(Icons.science_outlined, size: 38),
            const SizedBox(height: 10),
            const Text('Not calculated yet', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            const Text('1  Enter preparations'),
            const Text('2  Select validation parameters'),
            const Text('3  Check glassware, then Calculate'),
            const SizedBox(height: 16),
            FilledButton(onPressed: onGo, child: const Text('Go to Glassware')),
          ]),
        ),
      );
}

/// Bar under the input tabs: summary text + Calculate button.
class CalcBar extends StatelessWidget {
  const CalcBar({super.key, required this.summary, required this.sub, required this.onCalculate, this.calculated = false});
  final String summary;
  final String sub;
  final VoidCallback onCalculate;
  final bool calculated;
  @override
  Widget build(BuildContext context) => CardBox(
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(summary, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(sub, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
            ]),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF111111), foregroundColor: Colors.white),
            onPressed: onCalculate,
            icon: const Icon(Icons.play_arrow, size: 18),
            label: Text(calculated ? 'Recalculate' : 'Calculate'),
          ),
        ]),
      );
}

/// Numbered list of text lines.
class NumberedLines extends StatelessWidget {
  const NumberedLines(this.lines, {super.key});
  final List<String> lines;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < lines.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 24, child: Text('${i + 1}.', style: const TextStyle(fontSize: 13))),
              Expanded(child: Text(lines[i], style: const TextStyle(fontSize: 13))),
            ]),
          ),
      ]);
}

/// Warning + note boxes of a design result.
class NotesBlock extends StatelessWidget {
  const NotesBlock({super.key, required this.warnings, required this.notes});
  final List<String> warnings;
  final List<String> notes;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (notes.isNotEmpty) ...[InfoBanner(notes.join('\n')), const SizedBox(height: 10)],
        if (warnings.isNotEmpty) ...[InfoBanner('Warnings\n${warnings.join('\n')}', kind: BannerKind.warning), const SizedBox(height: 10)],
      ]);
}
