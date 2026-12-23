/// Related Substances: known and unknown impurities (% of the test concentration) from peak areas against one
/// working standard (replicate injections), with RRF correction, per-impurity LOD / LOQ flags (BDL / BQL) and
/// several samples. Logic: `engines/related_substances.dart` (the live LabQuants related_substances service).
library;

import 'package:flutter/material.dart';

import '../../engines/related_substances.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import '../common/keyed_dropdown.dart';

const _maxInjections = 10;
const _maxImpurities = 10;
const _maxSamples = 6;
const _stdKeys = ['wt', 'dil1', 'ml1', 'dil2', 'ml2', 'dil3', 'ml3', 'dil4', 'potency', 'mw1', 'mw2'];
const _stdLabels = {
  'wt': ('Standard weight', 'mg'),
  'dil1': ('Dilution 1 (made up to)', 'mL'),
  'ml1': ('Pipette 1 (taken)', 'mL'),
  'dil2': ('Dilution 2 (made up to)', 'mL'),
  'ml2': ('Pipette 2 (taken)', 'mL'),
  'dil3': ('Dilution 3 (made up to)', 'mL'),
  'ml3': ('Pipette 3 (taken)', 'mL'),
  'dil4': ('Dilution 4 (made up to)', 'mL'),
  'potency': ('Potency', '%'),
  'mw1': ('MW of base (salt correction)', ''),
  'mw2': ('MW of salt (salt correction)', ''),
};

class _Impurity {
  _Impurity({this.name = ''});
  String name;
  String factor = '1', lod = '', loq = '';
}

class _Sample {
  _Sample({this.sampleWt = '', this.avgWt = '', this.labelClaim = '', List<String>? known, List<String>? unknown})
      : known = known ?? List.filled(_maxImpurities, ''),
        unknown = unknown ?? List.filled(_maxImpurities, '');
  String sampleWt, avgWt, labelClaim;
  List<String> known, unknown;
}

class RelatedSubstances extends StatefulWidget {
  const RelatedSubstances({super.key});

  @override
  State<RelatedSubstances> createState() => _State();
}

class _State extends State<RelatedSubstances> {
  late Map<String, String> std;
  late List<String> readings;
  int injections = 6, nKnown = 2, nUnknown = 3;
  String factorType = 'RRF';
  late List<_Impurity> known;
  late _Impurity unknown;
  String sampleDil1 = '', sampleMl = '', sampleDil2 = '';
  late List<_Sample> samples;

  @override
  void initState() {
    super.initState();
    _example();
  }

  void _blank() {
    std = {for (final k in _stdKeys) k: ''};
    readings = List.filled(_maxInjections, '');
    injections = 6;
    nKnown = 2;
    nUnknown = 3;
    factorType = 'RRF';
    known = [for (var i = 0; i < _maxImpurities; i++) _Impurity(name: 'Impurity ${String.fromCharCode(65 + i)}')];
    unknown = _Impurity(name: 'Unknown');
    sampleDil1 = sampleMl = sampleDil2 = '';
    samples = [_Sample()];
  }

  void _example() {
    _blank();
    std.addAll({'wt': '25', 'dil1': '50', 'ml1': '5', 'dil2': '50', 'potency': '99.5'});
    for (final (i, v) in ['1000', '1010', '990', '1005', '995', '1000'].indexed) {
      readings[i] = v;
    }
    known[0]
      ..factor = '1.2'
      ..lod = '0.01'
      ..loq = '0.03';
    known[1]
      ..factor = '0.8'
      ..lod = '0.01'
      ..loq = '0.03';
    unknown
      ..factor = '1'
      ..lod = '0.01'
      ..loq = '0.03';
    sampleDil1 = '50';
    sampleMl = '5';
    sampleDil2 = '50';
    samples = [
      _Sample(sampleWt: '500', avgWt: '500', labelClaim: '250', known: ['100', '200', ...List.filled(_maxImpurities - 2, '')], unknown: ['50', '20', '3', ...List.filled(_maxImpurities - 3, '')]),
    ];
  }

  Map<String, dynamic> _request() => {
        'std': {for (final k in _stdKeys) k: std[k]},
        'injections': injections,
        'stdReadings': readings.sublist(0, injections),
        'factorType': factorType,
        'known': [for (final k in known.sublist(0, nKnown)) {'factor': k.factor, 'lod': k.lod, 'loq': k.loq}],
        'unknown': {'factor': unknown.factor, 'lod': unknown.lod, 'loq': unknown.loq},
        'nKnown': nKnown,
        'nUnknown': nUnknown,
        'sampleDil1': sampleDil1,
        'sampleMl': sampleMl,
        'sampleDil2': sampleDil2,
        'samples': [
          for (final s in samples) {'sampleWt': s.sampleWt, 'avgWt': s.avgWt, 'labelClaim': s.labelClaim, 'knownAreas': s.known.sublist(0, nKnown), 'unknownAreas': s.unknown.sublist(0, nUnknown)},
        ],
      };

  Map<String, dynamic> get _result => computeRelatedSubstances(_request());

  String _knownName(int i) => known[i].name.isEmpty ? 'Impurity ${i + 1}' : known[i].name;

  void _setSamples(int n) => setState(() {
        if (n > samples.length) {
          samples = [...samples, for (var i = samples.length; i < n; i++) _Sample(avgWt: samples.first.avgWt, labelClaim: samples.first.labelClaim)];
        } else {
          samples = samples.sublist(0, n);
        }
      });

  void _export() {
    final r = _result;
    final sr = (r['samples'] as List).cast<Map<String, dynamic>>();
    exportPdf(context, title: 'Related Substances Report', sections: [
      PdfSection.keyValue('Standard', [
        ('Standard concentration', '${sig(r['stdConc'] as double)} ug/mL'),
        ('Mean area', fmt(r['avg'] as double)),
        ('SD', fmt(r['sd'] as double)),
        ('% RSD', fmt(r['rsd'] as double)),
        ('Factor type', factorType),
      ]),
      for (var s = 0; s < sr.length; s++)
        PdfSection.table('Sample ${s + 1} (% of test concentration)', ['Impurity', 'Result (%)'], [
          for (var i = 0; i < nKnown; i++) [_knownName(i), (sr[s]['known'] as List)[i] as String],
          for (var i = 0; i < nUnknown; i++) ['Unknown ${i + 1}', (sr[s]['unknown'] as List)[i] as String],
          ['Total impurities', fmt(sr[s]['total'] as double, 3)],
          ['Highest single unknown', fmt(sr[s]['single'] as double, 3)],
        ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return CalcScaffold(
      title: 'Related Substances',
      description: 'Known and unknown impurities from peak areas, RRF and limits',
      onExample: () => setState(_example),
      onClear: () => setState(_blank),
      onExportPdf: _export,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _settings(),
        const SizedBox(height: 14),
        _standard(),
        const SizedBox(height: 14),
        _impurities(),
        const SizedBox(height: 14),
        _samplePrep(),
        const SizedBox(height: 14),
        for (var s = 0; s < samples.length; s++) ...[_sample(s), const SizedBox(height: 14)],
      ]),
      result: _results(r),
    );
  }

  Widget _settings() => Section(
        title: 'Settings',
        child: Wrap(spacing: 14, runSpacing: 14, children: [
          SizedBox(
            width: 220,
            child: KeyedDropdown<String>(label: 'Factor type', value: factorType, items: const ['RRF', 'CF'], itemLabel: (v) => v == 'RRF' ? 'RRF (result / factor)' : 'CF (no factor applied)', onChanged: (v) => setState(() => factorType = v ?? 'RRF')),
          ),
          SizedBox(width: 170, child: KeyedDropdown<int>(label: 'Standard injections', value: injections, items: [for (var i = 1; i <= _maxInjections; i++) i], onChanged: (v) => setState(() => injections = v ?? 6))),
          SizedBox(width: 170, child: KeyedDropdown<int>(label: 'Known impurities', value: nKnown, items: [for (var i = 0; i <= _maxImpurities; i++) i], onChanged: (v) => setState(() => nKnown = v ?? 2))),
          SizedBox(width: 170, child: KeyedDropdown<int>(label: 'Unknown impurities', value: nUnknown, items: [for (var i = 0; i <= _maxImpurities; i++) i], onChanged: (v) => setState(() => nUnknown = v ?? 3))),
          SizedBox(width: 170, child: KeyedDropdown<int>(label: 'Samples', value: samples.length, items: [for (var i = 1; i <= _maxSamples; i++) i], onChanged: (v) => _setSamples(v ?? 1))),
        ]),
      );

  Widget _standard() => Section(
        title: 'Working standard',
        subtitle: 'Weight, potency and the dilution chain give the standard concentration; the replicate areas give the mean, SD and %RSD.',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 14, runSpacing: 14, children: [
            for (final k in _stdKeys)
              SizedBox(width: 190, child: NumField(label: _stdLabels[k]!.$1, unit: _stdLabels[k]!.$2.isEmpty ? null : _stdLabels[k]!.$2, text: std[k]!, onChanged: (v) => setState(() => std[k] = v))),
          ]),
          const SizedBox(height: 14),
          Wrap(spacing: 14, runSpacing: 14, children: [
            for (var i = 0; i < injections; i++) SizedBox(width: 130, child: NumField(label: 'Area ${i + 1}', text: readings[i], onChanged: (v) => setState(() => readings[i] = v))),
          ]),
        ]),
      );

  Widget _impurities() => Section(
        title: 'Impurity factors and limits',
        subtitle: 'RRF per known impurity; LOD / LOQ in % decide the BDL / BQL flags (blank: 0.01 / 0.03).',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < nKnown; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.end, children: [
                SizedBox(width: 200, child: LabeledField(label: 'Known impurity ${i + 1}', value: known[i].name, onChanged: (v) => setState(() => known[i].name = v))),
                SizedBox(width: 110, child: NumField(label: 'RRF', text: known[i].factor, onChanged: (v) => setState(() => known[i].factor = v))),
                SizedBox(width: 110, child: NumField(label: 'LOD', unit: '%', text: known[i].lod, onChanged: (v) => setState(() => known[i].lod = v))),
                SizedBox(width: 110, child: NumField(label: 'LOQ', unit: '%', text: known[i].loq, onChanged: (v) => setState(() => known[i].loq = v))),
              ]),
            ),
          Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.end, children: [
            const SizedBox(width: 200, child: Text('All unknown impurities', style: TextStyle(fontWeight: FontWeight.w600))),
            SizedBox(width: 110, child: NumField(label: 'RRF', text: unknown.factor, onChanged: (v) => setState(() => unknown.factor = v))),
            SizedBox(width: 110, child: NumField(label: 'LOD', unit: '%', text: unknown.lod, onChanged: (v) => setState(() => unknown.lod = v))),
            SizedBox(width: 110, child: NumField(label: 'LOQ', unit: '%', text: unknown.loq, onChanged: (v) => setState(() => unknown.loq = v))),
          ]),
        ]),
      );

  Widget _samplePrep() => Section(
        title: 'Sample preparation',
        subtitle: 'Sample concentration = weight / dilution 1, then (pipette / dilution 2) when both are given.',
        child: Wrap(spacing: 14, runSpacing: 14, children: [
          SizedBox(width: 190, child: NumField(label: 'Dilution 1 (made up to)', unit: 'mL', text: sampleDil1, onChanged: (v) => setState(() => sampleDil1 = v))),
          SizedBox(width: 190, child: NumField(label: 'Pipette (taken)', unit: 'mL', text: sampleMl, onChanged: (v) => setState(() => sampleMl = v))),
          SizedBox(width: 190, child: NumField(label: 'Dilution 2 (made up to)', unit: 'mL', text: sampleDil2, onChanged: (v) => setState(() => sampleDil2 = v))),
        ]),
      );

  Widget _sample(int s) {
    final sm = samples[s];
    return Section(
      title: 'Sample ${s + 1}',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 14, runSpacing: 14, children: [
          SizedBox(width: 170, child: NumField(label: 'Sample weight', unit: 'mg', text: sm.sampleWt, onChanged: (v) => setState(() => sm.sampleWt = v))),
          SizedBox(width: 170, child: NumField(label: 'Average weight', unit: 'mg', text: sm.avgWt, onChanged: (v) => setState(() => sm.avgWt = v))),
          SizedBox(width: 170, child: NumField(label: 'Label claim', unit: 'mg', text: sm.labelClaim, onChanged: (v) => setState(() => sm.labelClaim = v))),
        ]),
        const SizedBox(height: 14),
        Wrap(spacing: 12, runSpacing: 12, children: [
          for (var i = 0; i < nKnown; i++) SizedBox(width: 140, child: NumField(label: '${_knownName(i)} area', text: sm.known[i], onChanged: (v) => setState(() => sm.known[i] = v))),
          for (var i = 0; i < nUnknown; i++) SizedBox(width: 140, child: NumField(label: 'Unknown ${i + 1} area', text: sm.unknown[i], onChanged: (v) => setState(() => sm.unknown[i] = v))),
        ]),
      ]),
    );
  }

  Widget _results(Map<String, dynamic> r) {
    final sr = (r['samples'] as List).cast<Map<String, dynamic>>();
    final stdConc = r['stdConc'] as double;
    final hasStd = (r['avg'] as double) > 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Section(
        title: 'Standard',
        child: Wrap(spacing: 12, runSpacing: 12, children: [
          SizedBox(width: 220, child: StatTile(label: 'Standard concentration', value: stdConc > 0 ? sig(stdConc) : '-', unit: 'ug/mL')),
          SizedBox(width: 160, child: StatTile(label: 'Mean area', value: hasStd ? fmt(r['avg'] as double) : '-')),
          SizedBox(width: 140, child: StatTile(label: 'SD', value: hasStd ? fmt(r['sd'] as double) : '-')),
          SizedBox(width: 140, child: StatTile(label: '% RSD', value: hasStd ? fmt(r['rsd'] as double) : '-')),
        ]),
      ),
      for (var s = 0; s < sr.length; s++) ...[
        const SizedBox(height: 14),
        Section(
          title: 'Sample ${s + 1} results',
          subtitle: '% of the test concentration. BDL: below LOD, BQL: below LOQ (the value is shown).',
          child: ResultTable(
            headers: const ['Impurity', 'Result (%)'],
            rows: [
              for (var i = 0; i < nKnown; i++) [_knownName(i), (sr[s]['known'] as List)[i] as String],
              for (var i = 0; i < nUnknown; i++) ['Unknown ${i + 1}', (sr[s]['unknown'] as List)[i] as String],
              ['Total impurities', fmt(sr[s]['total'] as double, 3)],
              ['Highest single unknown', fmt(sr[s]['single'] as double, 3)],
            ],
            boldLastRow: true,
          ),
        ),
      ],
    ]);
  }
}
