import 'package:flutter/material.dart';

/// Underlined tab strip for multi-tab calculators. Keep the selected [index] in your State and switch the body yourself.
class TabsBar extends StatelessWidget {
  const TabsBar({super.key, required this.tabs, required this.index, required this.onChanged});
  final List<String> tabs;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: cs.outlineVariant))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < tabs.length; i++)
            InkWell(
              onTap: () => onChanged(i),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: i == index ? cs.onSurface.withValues(alpha: 0.07) : null,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                  border: i == index ? Border(bottom: BorderSide(color: cs.onSurface, width: 2)) : null,
                ),
                child: Text(tabs[i], style: TextStyle(fontWeight: i == index ? FontWeight.w700 : FontWeight.w400)),
              ),
            ),
        ]),
      ),
    );
  }
}
