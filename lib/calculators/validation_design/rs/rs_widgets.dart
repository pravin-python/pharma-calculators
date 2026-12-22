import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'rs_text.dart';

/// Responsive wrap of fixed-width fields.
class RsGrid extends StatelessWidget {
  const RsGrid({super.key, required this.children, this.width = 220});
  final List<Widget> children;
  final double width;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 14, runSpacing: 12, children: [for (final c in children) SizedBox(width: width, child: c)]);
}

/// Small coloured code pill (S1, L3, IMP-2 ...).
class RsCode extends StatelessWidget {
  const RsCode(this.code, {super.key, this.color = const Color(0xFF455A64)});
  final String code;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), border: Border.all(color: color.withValues(alpha: 0.5)), borderRadius: BorderRadius.circular(6)),
        child: Text(code, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
      );
}

/// OK / Shortfall / Manual style status pill.
class RsStatus extends StatelessWidget {
  const RsStatus(this.text, {super.key, this.ok = true, this.amber = false});
  final String text;
  final bool ok;
  final bool amber;
  @override
  Widget build(BuildContext context) {
    final c = amber ? const Color(0xFFE65100) : (ok ? const Color(0xFF2E7D32) : const Color(0xFFC62828));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

/// Filter pills (single select).
class RsPills extends StatelessWidget {
  const RsPills({super.key, required this.items, required this.value, required this.onChanged});
  final List<(String, String)> items;
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 6, children: [
        for (final i in items) ChoiceChip(key: ValueKey('pill-${i.$1}'), label: Text(i.$2), selected: value == i.$1, onSelected: (_) => onChanged(i.$1)),
      ]);
}

/// "No design yet" placeholder with a Calculate button.
class RsEmpty extends StatelessWidget {
  const RsEmpty({super.key, required this.title, required this.onCalculate});
  final String title;
  final VoidCallback onCalculate;
  @override
  Widget build(BuildContext context) => Section(
        title: title,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Center(
            child: Column(children: [
              const Icon(Icons.science_outlined, size: 40),
              const SizedBox(height: 8),
              const Text('No design yet', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 4),
              const Text('Fill in the sample, impurities and parameters on the Design tab, then press Calculate.', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: onCalculate, child: const Text('Calculate')),
            ]),
          ),
        ),
      );
}

/// Numbered list of text lines.
class RsNumbered extends StatelessWidget {
  const RsNumbered(this.lines, {super.key});
  final List<String> lines;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < lines.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 24, child: Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.w600))),
              Expanded(child: Text(lines[i])),
            ]),
          ),
      ]);
}

/// Group colour of a solution code for flow / table accents.
Color rsColorOf(String group) => rsGroupColor[group] ?? const Color(0xFF455A64);
