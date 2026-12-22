import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

export '../pump.dart';

/// The text of every input field on screen, in order.
List<String> fieldTexts(WidgetTester t) => [for (final f in t.widgetList<TextField>(find.byType(TextField))) f.controller?.text ?? ''];

/// Taps the header button labelled [label] (Example / Clear / ...).
Future<void> tapButton(WidgetTester t, String label) async {
  await t.tap(find.widgetWithText(OutlinedButton, label));
  await t.pumpAndSettle();
}
