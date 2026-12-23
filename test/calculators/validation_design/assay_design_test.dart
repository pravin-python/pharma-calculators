import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_design/assay/assay_model.dart';
import 'package:pharma_calculators/calculators/validation_design/assay/assay_screen.dart';
import 'package:pharma_calculators/calculators/validation_design/assay/assay_text.dart';
import 'package:pharma_calculators/engines/design/assay_design_solver.dart';
import 'package:pharma_calculators/engines/protocol/protocol_design_examples.dart';
import 'package:pharma_calculators/calculators/validation_design/common/ad_pdf.dart';
import 'package:pharma_calculators/ui/ui.dart';

Future<void> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(1400, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const MaterialApp(home: Scaffold(body: AssayValidationDesignScreen(persist: false))));
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  test('form round-trips to the captured example request', () {
    final m = AssayDesignModel();
    final req = m.toRequest();
    final solver = solveAssayDesign(AssayDesignRequest.fromJson(req));
    final ref = solveAssayDesign(AssayDesignRequest.fromJson(assayDesignExample()));
    expect(solver.solutions.length, ref.solutions.length);
    expect([for (final s in solver.solutions) s.code], [for (final s in ref.solutions) s.code]);
    expect(m.validate(), isEmpty);
  });

  test('API example and cleared form', () {
    final m = AssayDesignModel()..loadExample(asApi: true);
    expect(m.validate(), isEmpty);
    expect(m.calculate(), isTrue);
    m.clear();
    expect(m.validate(), isNotEmpty);
    expect(m.calculated, isFalse);
  });

  test('pinning a flask volume re-solves and reset restores', () {
    final m = AssayDesignModel();
    expect(m.calculate(), isTrue);
    final code = m.result!.solutions.firstWhere((s) => s.group == 'mp').code;
    final before = m.result!.solutions.firstWhere((s) => s.code == code).finalVolumeMl;
    m.pin(code, 'flask', '200');
    expect(m.result!.solutions.firstWhere((s) => s.code == code).finalVolumeMl, 200);
    expect(m.isPinned(code), isTrue);
    m.resetOverrides();
    expect(m.result!.solutions.firstWhere((s) => s.code == code).finalVolumeMl, before);
  });

  test('pdf sections build into a pdf', () async {
    final m = AssayDesignModel()..calculate();
    final bytes = await buildDesignPdf(title: 'Assay', sections: assayPdfSections(m));
    expect(bytes.length, greaterThan(2000));
  });

  testWidgets('example, calculate, tabs, protocol, clear', (t) async {
    await _pump(t);
    final st = t.state<State<AssayValidationDesignScreen>>(find.byType(AssayValidationDesignScreen));
    expect(st, isNotNull);
    // example then calculate
    await _tap(t, find.text('Example'));
    final expected = solveAssayDesign(AssayDesignRequest.fromJson(assayDesignExample())).solutions.length;
    await _tap(t, find.text('Calculate'));
    expect(find.text('$expected designed solutions'), findsOneWidget);
    // every tab
    for (final label in assayTabLabels) {
      await _tap(t, find.descendant(of: find.byType(TabsBar), matching: find.text(label)));
      expect(t.takeException(), isNull, reason: label);
    }
    // flow sub tab
    await _tap(t, find.text('Preparation flow').first);
    expect(find.text('Stage 1 · Weigh & dissolve'), findsOneWidget);
    // protocol
    await _tap(t, find.text('View protocol'));
    expect(find.byKey(const ValueKey('protocol-dialog')), findsOneWidget);
    expect(find.text('Document control'), findsOneWidget);
    await _tap(t, find.byTooltip('Back'));
    // clear
    await _tap(t, find.text('Clear'));
    await _tap(t, find.descendant(of: find.byType(TabsBar), matching: find.text('Designed solutions')));
    expect(find.text('Not calculated yet'), findsWidgets);
  });

  testWidgets('API mode hides strengths; validation errors shown', (t) async {
    await _pump(t);
    await _tap(t, find.text('API (Drug Substance)'));
    expect(find.text('Dosage Strengths & Validation Target'), findsNothing);
    await _tap(t, find.text('Clear'));
    await _tap(t, find.text('Calculate'));
    expect(find.textContaining('Please complete'), findsOneWidget);
  });

  testWidgets('narrow layout has no overflow', (t) async {
    t.view.physicalSize = const Size(520, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: AssayValidationDesignScreen(persist: false))));
    await t.pumpAndSettle();
    await _tap(t, find.text('Calculate'));
    for (final label in assayTabLabels) {
      await _tap(t, find.descendant(of: find.byType(TabsBar), matching: find.text(label)));
      expect(t.takeException(), isNull, reason: label);
    }
  });
}
