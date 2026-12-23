import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/ui/ui.dart';

/// Pumps a calculator screen in a wide window.
Future<void> pumpScreen(WidgetTester t, Widget screen) async {
  t.view.physicalSize = const Size(1700, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: ThemeData(useMaterial3: true), home: Scaffold(body: screen)));
  await t.pumpAndSettle();
}

Future<void> tapButton(WidgetTester t, String label) async {
  await t.tap(find.widgetWithText(OutlinedButton, label));
  await t.pumpAndSettle();
}

/// Expects the [StatTile] called [label] to show [value].
void expectStat(String label, String value) {
  expect(find.descendant(of: find.widgetWithText(StatTile, label), matching: find.text(value)), findsOneWidget, reason: '$label = $value');
}

/// Reads the typed text of every input, by order of appearance.
List<String> typedTexts(WidgetTester t) => [for (final f in t.widgetList<EditableText>(find.byType(EditableText))) f.controller.text];

/// The shared scenario: Example fills the form and each [stats] tile shows the engine value; Clear removes them again.
Future<void> expectExampleThenClear(WidgetTester t, Widget screen, Map<String, String> stats, {String? overall}) async {
  await pumpScreen(t, screen);
  for (final v in stats.values) {
    expect(v, isNot('-'), reason: 'the example should produce a value');
  }
  await tapButton(t, 'Example');
  stats.forEach(expectStat);
  if (overall != null) expect(find.text(overall == 'Complies' ? 'Complies.' : 'Does not comply.'), findsOneWidget);
  await tapButton(t, 'Clear');
  stats.forEach((label, value) => expect(find.descendant(of: find.widgetWithText(StatTile, label), matching: find.text(value)), findsNothing, reason: 'cleared $label'));
  expect(find.text('Complies.'), findsNothing);
  expect(find.text('Does not comply.'), findsNothing);
}
