/// Label / value rows whose values may be long text (catalogue names, salts): the value wraps instead of
/// overflowing, unlike the kit's one-line `KeyValueList`.
library;

import 'package:flutter/material.dart';

class DetailRows extends StatelessWidget {
  const DetailRows(this.items, {super.key});
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) Divider(height: 1, color: cs.outlineVariant),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 2, child: Text(items[i].$1, style: TextStyle(color: cs.onSurface.withValues(alpha: 0.75)))),
            Expanded(flex: 3, child: Text(items[i].$2, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
        ),
      ],
    ]);
  }
}
