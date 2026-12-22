import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps a calculator screen on a wide desktop-sized surface.
Future<void> pumpScreen(WidgetTester t, Widget screen) async {
  t.view.physicalSize = const Size(1600, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: ThemeData(useMaterial3: true), home: Scaffold(body: screen)));
  await t.pumpAndSettle();
}

Future<void> tapText(WidgetTester t, String text) async {
  final f = find.text(text);
  await t.ensureVisible(f.first);
  await t.tap(f.first);
  await t.pumpAndSettle();
}
