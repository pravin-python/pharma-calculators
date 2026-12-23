// Protocol text engine + design-structure parity test.
// Fixture: test_fixtures/protocol_cases.json.gz = 160 cases {kind, design, expected (live protocol response),
// liveSolutions (solution list of the live design), tsDesign/tsDoc/tsE2E (TypeScript port outputs)}.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/protocol/protocol_build.dart';
import 'package:pharma_calculators/engines/protocol/protocol_design.dart';
import 'package:pharma_calculators/engines/protocol/protocol_design_examples.dart';
import 'package:pharma_calculators/engines/protocol/protocol_template_data.dart';
import 'package:pharma_calculators/engines/protocol/protocol_text.dart';

import 'support.dart';

const today = '2026-12-21';

/// JS drops undefined keys while Dart emits null: compare design rows without null-valued keys.
dynamic stripNulls(Object? v) => v is List ? v.map(stripNulls).toList() : v is Map ? {for (final e in v.entries) if (e.value != null) e.key: stripNulls(e.value)} : v;

ProtocolDoc fromLive(String kind, Map design, List<ProtoSolution> sols) {
  switch (kind) {
    case 'assay':
      return buildProtocol('assay', assayContext(AssayRequest.fromJson(design), sols.length), sols, today);
    case 'diss':
      return buildProtocol('dissolution', dissolutionContext(DissRequest.fromJson(design), sols.length), sols, today);
    case 'rs':
      return buildProtocol('relatedSubstances', rsContext(RsRequest.fromJson(design), sols, sols.length), sols, today);
    default:
      return buildProtocol('residualSolvents', gchsContext(GchsRequest.fromJson(design), sols.length), sols, today);
  }
}

DesignKind kindOf(String k) => {'assay': DesignKind.assay, 'diss': DesignKind.dissolution, 'rs': DesignKind.rs, 'gchs': DesignKind.gchs}[k]!;

void main() {
  final cases = (jsonDecode(utf8.decode(gzip.decode(File('test_fixtures/protocol_cases.json.gz').readAsBytesSync()))) as List).cast<Map<String, dynamic>>();

  test('fixture has 160 protocols (4 x 40)', () => expect(cases.length, 160));

  test('protocol text from the live solution list: 160/160 identical to the live API protocols', () {
    var ok = 0;
    final fails = <String>[];
    for (var i = 0; i < cases.length; i++) {
      final c = cases[i];
      final sols = (c['liveSolutions'] as List).map((s) => ProtoSolution.fromJson(s as Map)).toList();
      final doc = normalize(fromLive(c['kind'] as String, c['design'] as Map, sols).toJson()) as Map;
      final exp = c['expected'] as Map;
      final bad = <String>[];
      for (final k in exp.keys) {
        if (!deepEq(exp[k], doc[k])) bad.add('$k ${firstDiff(exp[k], doc[k])}');
      }
      if (bad.isEmpty) {
        ok++;
      } else {
        fails.add('#$i ${c['kind']}: ${bad.take(2).join('; ')}');
      }
    }
    expect(fails, isEmpty);
    expect(ok, 160);
  });

  test('designed solution lists + end-to-end protocols equal the TypeScript port (160/160)', () {
    for (var i = 0; i < cases.length; i++) {
      final c = cases[i];
      final built = buildFromDesign(kindOf(c['kind'] as String), c['design'] as Map<String, dynamic>, today);
      final d = firstDiff(stripNulls(normalize(built.solutions.map((s) => s.toJson()).toList())), stripNulls(c['tsDesign']));
      expect(d, isNull, reason: 'design #$i ${c['kind']}');
      final dd = firstDiff(normalize(built.doc.toJson()), c['tsE2E']);
      expect(dd, isNull, reason: 'doc #$i ${c['kind']}');
    }
  });

  test('end-to-end protocols vs live: same count as the TS port (47/160)', () {
    var ok = 0;
    for (final c in cases) {
      final built = buildFromDesign(kindOf(c['kind'] as String), c['design'] as Map<String, dynamic>, today);
      final doc = normalize(built.doc.toJson()) as Map;
      final exp = c['expected'] as Map;
      var good = true;
      for (final k in exp.keys) {
        if (!deepEq(exp[k], doc[k])) good = false;
      }
      if (good) ok++;
    }
    expect(ok, 47);
  });

  test('templates, examples and report sections', () {
    expect(protocolTemplates.keys.toList(), protocolKinds);
    for (final k in protocolKinds) {
      expect(protocolTemplates[k]!.sections, isNotEmpty);
      expect(preparationIntro[k]!.contains(designMarker), isTrue);
    }
    final b = buildFromDesign(DesignKind.assay, assayDesignExample(), today);
    expect(b.solutions, isNotEmpty);
    final secs = protocolReportSections(b.doc, b.solutions);
    expect(secs.first.title, 'Document control');
    expect(secs.last.title, 'Post-execution review & authorization');
    expect(buildFromDesign(DesignKind.dissolution, dissolutionDesignExample(), today).solutions, isNotEmpty);
    expect(buildFromDesign(DesignKind.rs, rsDesignExample(), today).solutions, isNotEmpty);
    expect(buildFromDesign(DesignKind.gchs, gchsDesignExample(), today).solutions, isNotEmpty);
    expect(todayIso().length, 10);
  });
}
