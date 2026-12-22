import 'package:flutter/material.dart';

import '../ui/ui.dart';
import 'registry.dart';

/// Shown for every slug that has no line in lib/calculators/screens.dart yet.
class PlaceholderCalculator extends StatelessWidget {
  const PlaceholderCalculator(this.entry, {super.key});
  final CalculatorEntry entry;

  @override
  Widget build(BuildContext context) {
    return CalcScaffold(
      title: entry.title,
      description: entry.description,
      body: CardBox(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(entry.icon, size: 40),
              const SizedBox(height: 12),
              const Text('This calculator is being built.', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 4),
              const Text('The engine is ready; the screen will appear here soon.'),
            ]),
          ),
        ),
      ),
    );
  }
}
