import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_design/rs/rs_model.dart';
import 'package:pharma_calculators/calculators/validation_design/rs/rs_pdf.dart';
import 'package:pharma_calculators/calculators/validation_design/rs/rs_protocol_view.dart';
import 'package:pharma_calculators/calculators/validation_design/rs/rs_screen.dart';
import 'package:pharma_calculators/engines/design/rs_design_solver.dart';
import 'package:pharma_calculators/engines/protocol/protocol_build.dart';
import 'package:pharma_calculators/engines/protocol/protocol_design_examples.dart';
import 'package:pharma_calculators/ui/ui.dart';

Future<void> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(1500, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const MaterialApp(home: Scaffold(body: RsValidationScreen())));
  await t.pumpAndSettle();
}

const _tabs = ['Design', 'Impurity stocks', 'Bench SOP', 'Volume check', 'Flow chart'];

Future<void> _visitTabs(WidgetTester t, {bool calculated = false}) async {
  for (final tab in _tabs) {
    await t.tap(find.textContaining(tab).first);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: tab);
  }
}

void main() {
  final engine = solveRs(RsRequest.fromJson(rsDesignExample()));

  test('model result equals the engine output; protocol and pdf build', () async {
    final m = RsModel();
    expect(m.calculate(), isTrue);
    expect(m.result!.solutions.length, engine.solutions.length);
    expect(m.result!.materialRequirements.length, engine.materialRequirements.length);
    expect(m.result!.benchInstructions.length, engine.benchInstructions.length);
    expect(m.protocol().solutions.length, buildFromDesign(DesignKind.rs, rsDesignExample()).solutions.length);
    final pdf = await buildPdfBytes(title: rsPdfTitle(m), sections: rsPdfSections(m));
    expect(pdf.length, greaterThan(1000));
    final pp = await buildPdfBytes(title: 'p', sections: reportToPdfSections(rsProtocolSections(m)));
    expect(pp.length, greaterThan(1000));
    m.dispose();
  });

  test('manual stock edit and invalid input', () {
    final m = RsModel();
    m.calculate();
    final id = m.imps.first.id;
    m.setManual(id, weight: '9.5');
    expect(m.calculate(), isTrue);
    expect(m.result!.updatedImpurityStocks[id]!.weightMg, 9.5);
    m.setF('testFlaskMl', '');
    expect(m.calculate(), isFalse);
    expect(m.error, isNotNull);
    m.dispose();
  });

  testWidgets('every tab, calculate, protocol, clear', (t) async {
    await _pump(t);
    await _visitTabs(t);
    await t.tap(find.text('Design').first);
    await t.pumpAndSettle();
    expect(find.text('Not calculated'), findsOneWidget);
    await t.tap(find.text('Example').first);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('rs-calc')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Up to date'), findsOneWidget);
    expect(find.text('Recalculate'), findsOneWidget);
    expect(find.textContaining('Showing 12 of ${engine.solutions.length} solutions'), findsOneWidget);
    expect(find.text('Impurity stocks (${engine.updatedImpurityStocks.length})'), findsOneWidget);
    expect(find.text('Bench SOP (${engine.solutions.length})'), findsOneWidget);
    await _visitTabs(t, calculated: true);
    expect(find.byKey(const ValueKey('flow-canvas')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('flow-canvas')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);

    // expand a row on the design tab
    await t.tap(find.text('Design').first);
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('show-all')));
    await t.tap(find.byKey(const ValueKey('show-all')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('sol-row-L1')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('sol-row-L1')));
    await t.pumpAndSettle();
    expect(find.text('HOW TO PREPARE'), findsOneWidget);

    // edit marks the design out of date
    await t.enterText(find.byKey(const ValueKey('imp-0-limit')).first.evaluate().isEmpty ? find.byType(TextField).first : find.descendant(of: find.byKey(const ValueKey('imp-0-limit')), matching: find.byType(TextField)), '0.2');
    await t.pumpAndSettle();
    expect(find.text('Out of date'), findsOneWidget);

    // protocol opens
    await t.ensureVisible(find.byKey(const ValueKey('rs-export')));
    await t.tap(find.byKey(const ValueKey('rs-export')));
    await t.pumpAndSettle();
    await t.tap(find.text('Validation protocol'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('rs-protocol-page')), findsOneWidget);
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    await t.pumpAndSettle();

    // clear resets
    await t.ensureVisible(find.text('Clear').first);
    await t.tap(find.text('Clear').first);
    await t.pumpAndSettle();
    expect(find.text('Not calculated'), findsOneWidget);
    await t.tap(find.text('Bench SOP').first);
    await t.pumpAndSettle();
    expect(find.text('No design yet'), findsOneWidget);
  });
}
