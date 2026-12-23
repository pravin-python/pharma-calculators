import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/registry.dart';
import 'package:pharma_calculators/calculators/screens.dart';

void main() {
  test('every registry entry has a real screen and every screen has a registry entry', () {
    final slugs = calculators.map((c) => c.slug).toSet();
    expect(slugs.difference(screens.keys.toSet()), isEmpty, reason: 'registry entries without a screen');
    expect(screens.keys.toSet().difference(slugs), isEmpty, reason: 'screens without a registry entry');
  });
}
