import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_design/dissolution/diss_model.dart';
import 'package:pharma_calculators/calculators/validation_design/dissolution/diss_screen.dart';
import 'package:pharma_calculators/calculators/validation_design/dissolution/diss_text.dart';
import 'package:pharma_calculators/engines/design/diss_design_solver.dart';
import 'package:pharma_calculators/engines/protocol/protocol_design_examples.dart';
import 'package:pharma_calculators/calculators/validation_design/common/ad_pdf.dart';
import 'package:pharma_calculators/ui/ui.dart';

Future<void> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(1400, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const MaterialApp(home: Scaffold(body: DissolutionValidationDesignScreen(persist: false))));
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
    final m = DissDesignModel();
    final ref = solveDissDesign(DissDesignRequest.fromJson(dissolutionDesignExample()));
    final got = solveDissDesign(DissDesignRequest.fromJson(m.toRequest()));
    expect(got.solutions.length, ref.solutions.length);
    expect(got.rawStocks.length, ref.rawStocks.length);
    expect(m.validate(), isEmpty);
  });

  test('calculate, live re-solve after an edit, clear', () async {
    final m = DissDesignModel();
    expect(m.calculate(), isTrue);
    expect(m.protocol, isNotNull);
    final n = m.result!.solutions.length;
    expect(n, greaterThan(10));
    m.edit(() => m.p['mpPer'] = false);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(m.result!.solutions.length, lessThan(n));
    m.dispose();
    final c = DissDesignModel()..clear();
    expect(c.validate(), isNotEmpty);
    expect(c.calculate(), isFalse);
    c.dispose();
  });

  test('pdf sections build into a pdf', () async {
    final m = DissDesignModel()..calculate();
    final bytes = await buildDesignPdf(title: 'Dissolution', sections: dissPdfSections(m));
    expect(bytes.length, greaterThan(2000));
    final flow = await buildDesignPdf(title: 'Flow', sections: dissPdfSections(m, groups: const ['lin']));
    expect(flow.length, greaterThan(1000));
    m.dispose();
  });

  testWidgets('example, calculate, tabs, protocol, clear', (t) async {
    await _pump(t);
    await _tap(t, find.text('Example'));
    final expected = solveDissDesign(DissDesignRequest.fromJson(dissolutionDesignExample())).solutions.length;
    await _tap(t, find.text('Calculate'));
    expect(find.text('$expected'), findsWidgets);
    for (final label in dissTabLabels) {
      await _tap(t, find.descendant(of: find.byType(TabsBar), matching: find.text(label)));
      expect(t.takeException(), isNull, reason: label);
    }
    expect(find.text('Stage 1 · Weigh & dissolve'), findsOneWidget);
    // tap a card to trace
    await _tap(t, find.text('Standard Stock Solution 1').first);
    await _tap(t, find.text('Clear highlight'));
    await _tap(t, find.text('View protocol'));
    expect(find.byKey(const ValueKey('protocol-dialog')), findsOneWidget);
    expect(find.text('Document control'), findsOneWidget);
    await _tap(t, find.byTooltip('Back'));
    await _tap(t, find.descendant(of: find.byType(TabsBar), matching: find.text('Parameters')));
    await _tap(t, find.text('Recalculate'));
    await _tap(t, find.text('Clear'));
    await _tap(t, find.descendant(of: find.byType(TabsBar), matching: find.text('Designed solutions')));
    expect(find.text('Not calculated yet'), findsWidgets);
  });

  testWidgets('empty form shows validation errors', (t) async {
    await _pump(t);
    await _tap(t, find.text('Clear'));
    await _tap(t, find.text('Calculate'));
    expect(find.textContaining('Please complete'), findsOneWidget);
  });

  testWidgets('narrow layout has no overflow', (t) async {
    t.view.physicalSize = const Size(520, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: DissolutionValidationDesignScreen(persist: false))));
    await t.pumpAndSettle();
    await _tap(t, find.text('Calculate'));
    for (final label in dissTabLabels) {
      await _tap(t, find.descendant(of: find.byType(TabsBar), matching: find.text(label)));
      expect(t.takeException(), isNull, reason: label);
    }
  });
}
