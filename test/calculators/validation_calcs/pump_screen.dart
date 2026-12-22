import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps [screen] in a wide window (as on desktop) inside a Material app.
Future<void> pumpScreen(WidgetTester t, Widget screen) async {
  t.view.physicalSize = const Size(1700, 1200);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: Scaffold(body: screen)));
  await t.pumpAndSettle();
}

/// Taps a header button ("Example", "Clear") and lets the screen settle.
Future<void> tapButton(WidgetTester t, String label) async {
  await t.tap(find.text(label));
  await t.pumpAndSettle();
}
