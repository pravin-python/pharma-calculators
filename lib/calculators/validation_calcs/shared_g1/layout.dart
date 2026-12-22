/// Small layout helpers: a responsive grid of fields and the text-grid plumbing used by the replicate tables.
library;

import 'package:flutter/material.dart';

/// Lays [children] out in [columns] equal columns (fewer on narrow screens).
class FieldGrid extends StatelessWidget {
  const FieldGrid({super.key, required this.children, this.columns = 3});
  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        const gap = 12.0;
        final cols = c.maxWidth < 420 ? 1 : (c.maxWidth < 620 ? columns.clamp(1, 2) : columns);
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(spacing: gap, runSpacing: 12, children: [for (final ch in children) SizedBox(width: w, child: ch)]);
      });
}

/// A vertical gap between cards.
const Widget cardGap = SizedBox(height: 16);

/// A fresh list of [n] empty cells.
List<String> blankCells(int n) => List<String>.filled(n, '');

/// Resizes [cells] to [n] entries (cut or padded with '').
List<String> resized(List<String> cells, int n) => [...cells.take(n), ...List<String>.filled(n > cells.length ? n - cells.length : 0, '')];

/// Keeps only the first [n] (input) columns of every grid row, dropping the computed columns.
List<List<String>> inputColumns(List<List<String>> rows, int n) => [
      for (final r in rows) [for (var i = 0; i < n; i++) i < r.length ? r[i] : ''],
    ];

/// Gives a wide table (such as a [DataGrid]) at least [minWidth] and scrolls it sideways on narrow screens.
class WideScroll extends StatelessWidget {
  const WideScroll({super.key, required this.child, this.minWidth = 760});
  final Widget child;
  final double minWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => c.maxWidth >= minWidth
            ? child
            : SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: minWidth, child: child)),
      );
}
