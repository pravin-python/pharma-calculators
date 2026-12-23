import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/app/app.dart';
import 'package:pharma_calculators/app/settings.dart';
import 'package:pharma_calculators/calculators/registry.dart';
import 'package:pharma_calculators/ui/ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppSettings> _pump(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({});
  final s = await AppSettings.load();
  t.view.physicalSize = const Size(1600, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(PharmaCalculatorsApp(settings: s));
  await t.pumpAndSettle();
  return s;
}

void main() {
  test('registry has 54 unique entries incl. 5 protocol design sheets', () {
    expect(calculators.length, 54);
    expect({for (final c in calculators) c.slug}.length, 54);
    expect(calculators.where((c) => c.category == 'Validation Protocol Design').length, 5);
  });

  testWidgets('home lists every calculator', (t) async {
    await _pump(t);
    for (final c in calculators) {
      expect(find.byKey(ValueKey('tile-${c.slug}')), findsOneWidget, reason: c.slug);
    }
    expect(find.text('Search 54 calculators'), findsOneWidget);
  });

  testWidgets('search filters and clears', (t) async {
    await _pump(t);
    await t.enterText(find.byType(TextField).first, 'karl');
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('tile-karl-fischer-water-content')), findsOneWidget);
    expect(find.byKey(const ValueKey('tile-loss-on-drying')), findsNothing);
    expect(find.textContaining('Results for'), findsOneWidget);
  });

  testWidgets('theme toggle flips dark mode', (t) async {
    final s = await _pump(t);
    expect(Theme.of(t.element(find.byType(Scaffold).first)).brightness, Brightness.light);
    await t.tap(find.byTooltip('Switch to Dark Mode'));
    await t.pumpAndSettle();
    expect(s.isDark, isTrue);
    expect(Theme.of(t.element(find.byType(Scaffold).first)).brightness, Brightness.dark);
    expect(find.byTooltip('Switch to Light Mode'), findsOneWidget);
  });

  testWidgets('open a calculator shows its screen, recents persist, favourite toggles', (t) async {
    final s = await _pump(t);
    await t.ensureVisible(find.byKey(const ValueKey('open-loss-on-drying')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('open-loss-on-drying')));
    await t.pumpAndSettle();
    expect(find.text('This calculator is being built.'), findsNothing); // every registry entry has a real screen
    expect(find.text('Loss on Drying'), findsWidgets);
    expect(s.recents.first, 'loss-on-drying');
    await t.tap(find.byTooltip('Add to favourites'));
    await t.pumpAndSettle();
    expect(s.isFavourite('loss-on-drying'), isTrue);
  });

  testWidgets('CalcScaffold buttons and fields', (t) async {
    var example = 0;
    var text = '';
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (c, set) => CalcScaffold(
            title: 'T',
            description: 'D',
            onExample: () => example++,
            onImport: () {},
            onClear: () => set(() => text = ''),
            onExportPdf: () {},
            body: NumField(label: 'Potency', text: text, unit: '%', onChanged: (v) => set(() => text = v)),
          ),
        ),
      ),
    ));
    await t.tap(find.text('Example'));
    expect(example, 1);
    await t.enterText(find.byType(TextField), '1..2');
    await t.pump();
    expect(find.text('Enter a number'), findsOneWidget);
    await t.tap(find.text('Clear'));
    await t.pump();
    expect(find.text('Enter a number'), findsNothing);
    expect(parseNum(''), isNull);
    expect(parseNum('1.5'), 1.5);
  });

  test('import parser reads csv with roles and builds a pdf', () async {
    const csv = 'Sample Name,Peak Area,Retention Time,Height\nStd_01,1000,5.1,50\nAssay_Sample_01,950.5,5.2,48\n';
    final r = parseImportFile('r.csv', Uint8List.fromList(utf8.encode(csv)));
    expect(r.kind, 'injections');
    expect(r.standards.length, 1);
    expect(r.samples.single.area, 950.5);
    expect(parseImportFile('x.pdf', Uint8List(0)).kind, 'unsupported');
    final bytes = await buildPdfBytes(title: 'Test — PDF', sections: [
      PdfSection.keyValue('KV', [('a', '1')]),
      PdfSection.table('T', ['x'], [['1']]),
      PdfSection.text('Txt', 'hello'),
    ]);
    expect(bytes.length, greaterThan(500));
  });
}
