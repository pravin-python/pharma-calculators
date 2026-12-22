/// Sample data, blank form and Import mapping of the Assay by HPLC / UV screen. The data tree has exactly the
/// shape the engine (assayHplc) takes.
library;

import '../../ui/ui.dart';
import 'common.dart';
import 'wire.dart';

const hplcKeep = {'molWt1', 'molWt2'};

Map<String, dynamic> _std() => {
      'stdWt1': '', 'stdDil1': '', 'stdVol2': '', 'stdDil2': '', 'stdVol3': '', 'stdDil3': '', 'stdVol4': '', 'stdDil4': '',
      'potency': '', 'molWt1': '1', 'molWt2': '1', 'rfStandardWt': '',
    };

Map<String, dynamic> _prep(int inj) => {'weight': '', 'readings': blanks(inj)};

Map<String, dynamic> newHplcBatch(int inj, [int preps = 3]) => {'avgWt': '', 'labelClaim': '', 'preps': [for (var i = 0; i < preps; i++) _prep(inj)]};

/// The empty form: one batch of three preparations, two injections each.
Map<String, dynamic> blankHplc() => {
      'std': _std(),
      'stdReadings': blanks(6),
      'rfReadings': blanks(3),
      'bracketing': blanks(3),
      'sampleDil1': '', 'sampleVol2': '', 'sampleDil2': '', 'sampleVol3': '', 'sampleDil3': '',
      'batches': [newHplcBatch(2)],
    };

/// A 100 % batch of six preparations in duplicate.
Map<String, dynamic> exampleHplc() {
  final preps = [
    ['1002.0', '6243317', '6248311'], ['1006.2', '6319844', '6324900'], ['1002.2', '6219484', '6224460'],
    ['1005.2', '6338716', '6343787'], ['1007.8', '6298370', '6303408'], ['1004.6', '6303510', '6308552'],
  ];
  return {
    'std': {..._std(), 'stdWt1': '25.12', 'stdDil1': '50', 'stdVol2': '5', 'stdDil2': '50', 'potency': '99.6'},
    'stdReadings': ['1250431', '1250047', '1252205', '1251624', '1254509', '1257105'],
    'rfReadings': blanks(3),
    'bracketing': ['1257072', '1252096', ''],
    'sampleDil1': '50', 'sampleVol2': '5', 'sampleDil2': '10', 'sampleVol3': '', 'sampleDil3': '',
    'batches': [
      {'avgWt': '100', 'labelClaim': '2.5', 'preps': [for (final p in preps) {'weight': p[0], 'readings': [p[1], p[2]]}]},
    ],
  };
}

/// Import: standard injections replace the standard readings (up to 10; bracketing standards are not guessed);
/// sample injections become the preparations of batch 1, one preparation per sample name, with its injections as
/// the readings (up to four). Returns the number of values filled.
int applyAssayImport(Wire wire, ImportResult r) {
  var count = 0;
  final stds = r.standards;
  if (stds.isNotEmpty) {
    final n = stds.length.clamp(0, 10);
    wire.put('stdReadings', [for (final s in stds.take(n)) areaText(s)]);
    count += n;
  }
  final samples = r.samples;
  if (samples.isNotEmpty) {
    final order = <String>[];
    final groups = <List<String>>[];
    for (final s in samples) {
      final key = s.name.isEmpty ? '#${order.length + 1}' : s.name;
      var gi = order.indexOf(key);
      if (gi < 0) {
        order.add(key);
        groups.add([]);
        gi = groups.length - 1;
      }
      groups[gi].add(areaText(s));
    }
    final inj = groups.fold<int>(1, (m, g) => g.length > m ? g.length : m).clamp(1, 4);
    final old = wire.list('batches.0.preps');
    wire.put('batches.0.preps', [
      for (var i = 0; i < groups.length; i++) {'weight': i < old.length ? (old[i] as Map)['weight'] : '', 'readings': resized(groups[i].take(inj).toList(), inj)},
    ]);
    // every other batch follows the new injection count
    final batches = wire.list('batches');
    for (var b = 1; b < batches.length; b++) {
      for (var p = 0; p < wire.list('batches.$b.preps').length; p++) {
        wire.put('batches.$b.preps.$p.readings', resized([for (final x in wire.list('batches.$b.preps.$p.readings')) x.toString()], inj));
      }
    }
    count += samples.length;
  }
  return count;
}
