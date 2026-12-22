/// Typed-text model of the media addition / media change screens, the example data and the conversion to the
/// engine input (`engines/dissolution_media.dart`).
library;

import '../../engines/dissolution_media.dart';
import '../../ui/ui.dart';

const stdInjections = 6;
const defaultTimePointRows = 4;

List<String> blankList(int n) => List.filled(n, '');
List<String> resizeList(List<String> v, int n) => v.length >= n ? v.sublist(0, n) : [...v, ...blankList(n - v.length)];

/// One time-point row: time in the medium, per-vessel limits and one peak area per vessel.
class TpText {
  TpText({this.time = '', this.nlt = '', this.nmt = '', required this.areas});
  String time, nlt, nmt;
  List<String> areas;
  factory TpText.blank(int units) => TpText(areas: blankList(units));
}

/// One medium (stage): volumes, working standard, bracketing standards and time points.
class StageText {
  StageText({
    this.name = '',
    this.volume = '',
    this.withdrawn = '',
    this.start = '',
    this.replace = true,
    this.carry = true,
    this.dilTaken = '',
    this.dilTo = '',
    required this.calcAgainst,
    this.potency = '',
    this.mwBase = '1',
    this.mwSalt = '1',
    this.stdWt = '',
    this.stdDil1 = '',
    this.ml2 = '',
    this.dil2 = '',
    this.ml3 = '',
    this.dil3 = '',
    this.ml4 = '',
    this.dil4 = '',
    List<String>? stdAreas,
    List<String>? bktAreas,
    List<TpText>? tps,
    int units = 6,
  })  : stdAreas = stdAreas ?? blankList(stdInjections),
        bktAreas = bktAreas ?? blankList(stdInjections),
        tps = tps ?? List.generate(defaultTimePointRows, (_) => TpText.blank(units));

  String name, volume, withdrawn, start, dilTaken, dilTo;
  bool replace, carry;
  int calcAgainst;
  String potency, mwBase, mwSalt, stdWt, stdDil1, ml2, dil2, ml3, dil3, ml4, dil4;
  List<String> stdAreas, bktAreas;
  List<TpText> tps;

  MediaStageInput toEngine() => MediaStageInput(
        name: name,
        volumeMl: parseNum(volume),
        withdrawnMl: parseNum(withdrawn),
        replaceVol: replace,
        addEarlierRelease: carry,
        startTotalTime: parseNum(start),
        sampleDilMlTaken: parseNum(dilTaken),
        sampleDilToMl: parseNum(dilTo),
        calcAgainstMedia: calcAgainst.toDouble(),
        potency: parseNum(potency),
        mwBase: parseNum(mwBase),
        mwSalt: parseNum(mwSalt),
        stdWt: parseNum(stdWt),
        stdDil1: parseNum(stdDil1),
        stdMl2: parseNum(ml2),
        stdDil2: parseNum(dil2),
        stdMl3: parseNum(ml3),
        stdDil3: parseNum(dil3),
        stdMl4: parseNum(ml4),
        stdDil4: parseNum(dil4),
        stdAreas: stdAreas.map(parseNum).toList(),
        bktAreas: bktAreas.map(parseNum).toList(),
        timePoints: [for (final t in tps) TimePointInput(timeInMedia: parseNum(t.time), limitNlt: parseNum(t.nlt), limitNmt: parseNum(t.nmt), areas: t.areas.map(parseNum).toList())],
      );
}

List<StageText> blankStages(int units) => [for (var i = 0; i < 3; i++) StageText(calcAgainst: i + 1, units: units)];

MediaInput mediaInput({
  required String mode,
  required String label,
  required int units,
  required int numMedia,
  required String timeUnit,
  required String dp,
  required List<StageText> stages,
}) =>
    MediaInput(mode: mode, labelClaim: parseNum(label), units: units.toDouble(), numMedia: numMedia.toDouble(), timeUnit: timeUnit, dpReported: dp, media: [for (final s in stages) s.toEngine()]);

/// A whole example: label claim, number of media and the three stages.
class MediaExample {
  const MediaExample(this.label, this.numMedia, this.build);
  final String label;
  final int numMedia;
  final List<StageText> Function() build;
}

TpText _tp(String time, List<String> areas, {String nlt = '', String nmt = ''}) => TpText(time: time, nlt: nlt, nmt: nmt, areas: areas);

StageText _stage(int i, {List<TpText> tps = const [], List<String>? stdAreas, List<String>? bktAreas, required String name, required String volume, String withdrawn = '5', String start = '', int? calc, String potency = '', String stdWt = '', String stdDil1 = '', String ml2 = '', String dil2 = ''}) {
  final rows = [...tps];
  while (rows.length < defaultTimePointRows) {
    rows.add(TpText.blank(6));
  }
  return StageText(
    name: name, volume: volume, withdrawn: withdrawn, start: start, calcAgainst: calc ?? i + 1, potency: potency, stdWt: stdWt, stdDil1: stdDil1, ml2: ml2, dil2: dil2,
    stdAreas: stdAreas, bktAreas: bktAreas, tps: rows,
  );
}

List<StageText> _additionStages() => [
      _stage(0, name: '0.1 N HCl', volume: '250', start: '0', potency: '99.5', stdWt: '25.0', stdDil1: '100', ml2: '2', dil2: '100',
          stdAreas: ['502100', '503400', '501800', '502900', '503100', '502500'], bktAreas: ['503200', '502800', '', '', '', ''], tps: [
        _tp('1', ['3050000', '3100000', '3080000', '3120000', '3095000', '3070000']),
        _tp('2', ['5200000', '5250000', '5190000', '5300000', '5240000', '5215000'], nmt: '10'),
      ]),
      _stage(1, name: 'Buffer Stage pH 6.0', volume: '250', start: '2', potency: '99.5', stdWt: '25.0', stdDil1: '100', ml2: '2', dil2: '100',
          stdAreas: ['495200', '496100', '494800', '495900', '496400', '495600'], bktAreas: ['496000', '495100', '', '', '', ''], tps: [
        _tp('1', ['14200000', '14350000', '14100000', '14400000', '14280000', '14310000']),
        _tp('2', ['31000000', '31250000', '30900000', '31400000', '31120000', '31300000']),
      ]),
      _stage(2, name: 'Buffer Stage pH 6.8', volume: '400', start: '4', calc: 2, tps: [
        _tp('2', ['35200000', '35600000', '35100000', '35800000', '35400000', '35500000']),
        _tp('4', ['48200000', '48700000', '48050000', '48900000', '48500000', '48600000']),
        _tp('6', ['54100000', '54600000', '53950000', '54800000', '54300000', '54450000'], nlt: '80'),
      ]),
    ];

List<StageText> _changeStages() => [
      _stage(0, name: '0.1 N HCl', volume: '1000', withdrawn: '10', start: '0', potency: '99.6', stdWt: '20.0', stdDil1: '50', ml2: '1', dil2: '100',
          stdAreas: ['398100', '399200', '398800', '397900', '399500', '398600'], bktAreas: ['399100', '', '', '', '', ''], tps: [
        _tp('120', ['42100', '41800', '42500', '41950', '42300', '42050'], nmt: '10'),
      ]),
      _stage(1, name: 'Buffer pH 6.8', volume: '1000', withdrawn: '10', start: '120', potency: '99.6', stdWt: '20.0', stdDil1: '50', ml2: '1', dil2: '100',
          stdAreas: ['400200', '401100', '399800', '400900', '401400', '400500'], bktAreas: ['400700', '401000', '', '', '', ''], tps: [
        _tp('10', ['1620000', '1610000', '1635000', '1598000', '1640000', '1615000']),
        _tp('20', ['2740000', '2765000', '2720000', '2780000', '2750000', '2735000']),
        _tp('30', ['3450000', '3475000', '3440000', '3485000', '3460000', '3455000']),
        _tp('45', ['3710000', '3740000', '3695000', '3755000', '3725000', '3730000'], nlt: '80'),
      ]),
      StageText(calcAgainst: 3),
    ];

final mediaAdditionExample = MediaExample('500', 3, _additionStages);
final mediaChangeExample = MediaExample('40', 2, _changeStages);
