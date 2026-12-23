import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/calculators/validation_design/author/author_model.dart';
import 'package:pharma_calculators/calculators/validation_design/author/author_text.dart';
import 'package:pharma_calculators/calculators/validation_design/author/protocol_author_screen.dart';
import 'package:pharma_calculators/engines/protocol/protocol_build.dart';
import 'package:pharma_calculators/engines/protocol/protocol_design_examples.dart';
import 'package:pharma_calculators/engines/protocol/protocol_text.dart';
import 'package:pharma_calculators/ui/ui.dart';

Widget _app({Object? args}) => MaterialApp(
      onGenerateRoute: (_) => MaterialPageRoute<void>(settings: RouteSettings(name: '/c/protocol-author', arguments: args), builder: (_) => const Scaffold(body: ProtocolAuthorScreen())),
    );

Future<void> _size(WidgetTester t) async {
  t.view.physicalSize = const Size(1400, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('default document, every tab, preview, markdown, reset', (t) async {
    await _size(t);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(find.text('Validation protocol author'), findsOneWidget);
    expect(find.textContaining('VAL-PROT-2026-001'), findsWidgets);
    for (final tab in ['Acceptance criteria', 'Protocol text', 'Sequence plan', 'Sign-off & reference', 'Header & ATP']) {
      await t.tap(find.text(tab));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: tab);
    }
    await t.tap(find.text('Sequence plan'));
    await t.pumpAndSettle();
    expect(find.text('BRK-01'), findsOneWidget);
    await t.tap(find.text('Sign-off & reference'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('fw-residualSolvents')));
    await t.pumpAndSettle();
    expect(find.textContaining('Switched protocol framework'), findsOneWidget);
    await t.tap(find.text('Preview'));
    await t.pumpAndSettle();
    expect(find.text('Protocol preview'), findsOneWidget);
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    await t.tap(find.text('Copy as Markdown'));
    await t.pumpAndSettle();
    await t.tap(find.text('Reset'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  test('pdf builds and markdown has sections', () async {
    final m = AuthorModel();
    expect(m.sections, isNotEmpty);
    expect(authorMarkdown(m), contains('## Acceptance Criteria Matrix'));
    final bytes = await buildPdfBytes(title: authorPdfTitle(m), sections: authorPdfSections(m));
    expect(bytes.length, greaterThan(1000));
    m.customText = 'Extra clause';
    final n = m.sections.length;
    expect(m.appendCustom(), isTrue);
    expect(m.sections.length, n + 1);
  });

  testWidgets('built from a design: banner and engine counts', (t) async {
    await _size(t);
    final req = rsDesignExample();
    final built = buildFromDesign(DesignKind.rs, req);
    await t.pumpWidget(_app(args: {'kind': 'rs', 'request': req}));
    await t.pumpAndSettle();
    await t.tap(find.text('Protocol text'));
    await t.pumpAndSettle();
    expect(find.textContaining('Built from your design'), findsOneWidget);
    final m = AuthorModel()..adoptDesign({'kind': 'rs', 'request': req});
    expect(m.solutions.length, built.solutions.length);
    expect(m.criteria.length, built.doc.acceptanceCriteria.length);
    expect(m.sections.length, built.doc.sections.length);
    expect(m.kind, 'relatedSubstances');
    expect(authorMarkdown(m), isNot(contains(designMarker)));
  });

  test('bad arguments fall back', () {
    final m = AuthorModel();
    expect(m.adoptDesign('x'), isFalse);
    expect(m.adoptDesign({'kind': 'rs', 'request': {'bad': 1}}), isFalse);
    expect(m.fromDesign, isFalse);
  });
}
