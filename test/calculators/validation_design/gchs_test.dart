import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_design/gchs/gchs_model.dart';
import 'package:pharma_calculators/calculators/validation_design/gchs/gchs_pdf.dart';
import 'package:pharma_calculators/calculators/validation_design/gchs/gchs_screen.dart';
import 'package:pharma_calculators/engines/design/gchs_design_solver.dart';
import 'package:pharma_calculators/engines/protocol/protocol_build.dart';
import 'package:pharma_calculators/engines/protocol/protocol_design_examples.dart';
import 'package:pharma_calculators/ui/ui.dart';

Future<void> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(1400, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: const GchsValidationScreen()))));
  await t.pumpAndSettle();
}

void main() {
  final engine = solveGchs(GchsDesignRequest.fromJson(gchsDesignExample()));

  test('model result equals engine output and protocol counts match', () async {
    final m = GchsModel();
    expect(m.calculate(), isTrue);
    expect(m.result!.solutions.length, engine.solutions.length);
    expect(m.result!.rawStocks.length, engine.rawStocks.length);
    final b = m.protocol();
    expect(b.solutions.length, buildFromDesign(DesignKind.gchs, gchsDesignExample()).solutions.length);
    final bytes = await buildPdfBytes(title: gchsPdfTitle(m), sections: gchsPdfSections(m));
    expect(bytes.length, greaterThan(1000));
    final pb = await buildPdfBytes(title: 'p', sections: protocolPdfSections(b.doc, b.solutions));
    expect(pb.length, greaterThan(1000));
    m.dispose();
  });

  testWidgets('example, calculate, every tab, protocol, clear', (t) async {
    await _pump(t);
    for (final tab in ['Preparations', 'Parameters', 'Glassware', 'Designed solutions', 'Bench SOP', 'Preparation flow']) {
      await t.tap(find.text(tab).first);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: tab);
    }
    await t.tap(find.text('Example').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Glassware').first);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('gchs-calc')));
    await t.pumpAndSettle();
    expect(find.text('${engine.solutions.length} solutions | ${engine.rawStocks.length} stocks'), findsOneWidget);
    for (final tab in ['Preparations', 'Parameters', 'Glassware', 'Designed solutions', 'Bench SOP', 'Preparation flow']) {
      await t.tap(find.text(tab).first);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: tab);
    }
    await t.tap(find.byKey(const ValueKey('gchs-view-protocol')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('gchs-protocol-pdf')), findsOneWidget);
    await t.tap(find.byIcon(Icons.close).last);
    await t.pumpAndSettle();
    await t.tap(find.text('Clear').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Designed solutions').first);
    await t.pumpAndSettle();
    expect(find.text('No design yet'), findsOneWidget);
  });
}
