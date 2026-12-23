// Parity test for lib/engines/nitrosamine.dart against the captured LabQuants corpora
// (nitrosamine_single / _ltl / _multi / _search in test_fixtures/). Expected: all four 100 % (as the TypeScript port).
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_calculators/engines/nitrosamine.dart';

import 'group_b_support.dart';

void report(String name, int match, int total, List<String> bad) {
  // ignore: avoid_print
  print('$name: $match/$total match');
  if (bad.isNotEmpty) {
    // ignore: avoid_print
    print(bad.take(10).join('\n'));
  }
}

void main() {
  test('single', () {
    final rows = loadFixture('nitrosamine_single');
    var match = 0;
    final bad = <String>[];
    for (var i = 0; i < rows.length; i++) {
      final q = rows[i]['request'] as Map<String, dynamic>;
      final got = calcSingle(q['ai'], q['mdd'])?.toJson() ?? {'ok': false};
      final d = diff((rows[i]['response'] as Map)['result'], got);
      d == null ? match++ : bad.add('#$i $d');
    }
    report('single', match, rows.length, bad);
    expect(rows.length, 120);
    expect(match, 120);
  });

  test('longer-term limit', () {
    final rows = loadFixture('nitrosamine_ltl');
    var match = 0;
    final bad = <String>[];
    for (var i = 0; i < rows.length; i++) {
      final q = rows[i]['request'] as Map<String, dynamic>;
      final got = {'result': calcLtl(q['ai'], q['mdd'], q['duration'] as String, q['exception'] as String)?.toJson()};
      final d = diff(fixAll((rows[i]['response'] as Map)['result']), got);
      d == null ? match++ : bad.add('#$i $d');
    }
    report('ltl', match, rows.length, bad);
    expect(rows.length, 160);
    expect(match, 160);
  });

  test('multiple', () {
    final rows = loadFixture('nitrosamine_multi');
    var match = 0;
    final bad = <String>[];
    for (var i = 0; i < rows.length; i++) {
      final q = rows[i]['request'] as Map<String, dynamic>;
      final list = (q['rows'] as List).map((r) => MultiRowInput.fromJson(r as Map<String, dynamic>)).toList();
      final got = {'result': calcMulti(q['option'] as int, q['mdd'], list)?.toJson()};
      final d = diff((rows[i]['response'] as Map)['result'], got, ignoreExtra: {'option'}, path: '');
      d == null ? match++ : bad.add('#$i $d');
    }
    report('multi', match, rows.length, bad);
    expect(rows.length, 200);
    expect(match, 200);
  });

  test('search', () {
    final rows = loadFixture('nitrosamine_search');
    var match = 0;
    final bad = <String>[];
    for (var i = 0; i < rows.length; i++) {
      final q = rows[i]['request'] as Map<String, dynamic>;
      final got = searchNitrosamines(q['query'] as String, q['limit'] as int).toJson();
      final d = diff(fixAll((rows[i]['response'] as Map)['result']), got);
      d == null ? match++ : bad.add('#$i $d');
    }
    report('search', match, rows.length, bad);
    expect(rows.length, 30);
    expect(match, 30);
  });
}
