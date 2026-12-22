import 'package:flutter/material.dart';

/// A rounded bordered card. Use for any grouped content.
class CardBox extends StatelessWidget {
  const CardBox({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: padding, child: child));
}

/// A titled card: header row (bold [title], optional [subtitle] / [trailing] on the right) above [child].
/// [children] is a shortcut for a column body.
class Section extends StatelessWidget {
  const Section({super.key, required this.title, this.subtitle, this.trailing, this.child, this.children = const [], this.padding = const EdgeInsets.all(16)});
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? child;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                if (subtitle case final st?) Text(st, style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
              ]),
            ),
            if (trailing != null) trailing!,
          ]),
        ),
        Divider(height: 1, color: cs.outlineVariant),
        Padding(
          padding: padding,
          child: child ?? Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      ]),
    );
  }
}
