import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shows [screen] on a desktop-size surface (tall, so nothing is scrolled out of the widget tree).
Future<void> pumpScreen(WidgetTester t, Widget screen) async {
  t.view.physicalSize = const Size(1600, 3200);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: Scaffold(body: screen)));
  await t.pumpAndSettle();
}

Future<void> tapButton(WidgetTester t, String label) async {
  await t.tap(find.text(label));
  await t.pumpAndSettle();
}

/// All text typed into the screen's text fields, in order.
List<String> fieldTexts(WidgetTester t) => [for (final f in t.widgetList<TextField>(find.byType(TextField))) f.controller?.text ?? ''];
