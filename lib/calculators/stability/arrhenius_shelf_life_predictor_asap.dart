/// Arrhenius Shelf-Life Predictor (ASAP): rate constants per storage station (zero or first order), an
/// Arrhenius (or moisture-modified) fit of ln k against 1/T and the predicted shelf life at the target
/// condition. Engine: `computeArrhenius` in `engines/shelf_life.dart`; the chart plots ln k vs 1000/T.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../engines/shelf_life.dart';
import '../../ui/ui.dart';
import '../common/format.dart';
import '../common/keyed_dropdown.dart';
import '../common/xy_chart.dart';
import 'point_grid.dart';

const arrheniusModels = ['standard', 'moistureModified'];
const arrheniusOrders = ['zero', 'first'];

/// One storage station as typed.
class StationState {
  StationState({this.tempC = '', this.rh = '', List<StabilityPoint>? points}) : points = points ?? blankPoints(4);
  String tempC, rh;
  List<StabilityPoint> points;
}

/// Example: potency of 100 falling under three temperatures at 75 % RH, target 25 C / 60 % RH, limit 95.
const arrheniusExample = (initial: '100', limit: '95', targetTemp: '25', targetRh: '60');
List<StationState> arrheniusExampleStations() => [
      StationState(tempC: '40', rh: '75', points: pointsOf([('0', '100.0'), ('1', '99.6'), ('2', '99.1'), ('3', '98.7')])),
      StationState(tempC: '50', rh: '75', points: pointsOf([('0', '100.0'), ('1', '98.9'), ('2', '97.8'), ('3', '96.6')])),
      StationState(tempC: '60', rh: '75', points: pointsOf([('0', '100.0'), ('1', '97.5'), ('2', '95.2'), ('3', '92.9')])),
    ];

ArrheniusInput arrheniusInput({
  required String model,
  required String order,
  required String limit,
  required String initial,
  required String targetTemp,
  required String targetRh,
  required List<StationState> stations,
}) =>
    ArrheniusInput(
      model: model,
      order: order,
      limit: limit,
      initial: initial,
      targetTemp: targetTemp,
      targetRh: targetRh,
      stations: [for (final s in stations) ArrheniusStation(tempC: s.tempC, rh: s.rh, points: [for (final p in s.points) ArrheniusPoint(p.t, p.v)])],
    );

class ArrheniusScreen extends StatefulWidget {
  const ArrheniusScreen({super.key});
  @override
  State<ArrheniusScreen> createState() => _State();
}

class _State extends State<ArrheniusScreen> {
  String model = 'standard', order = 'zero', limit = '', initial = '', targetTemp = '25', targetRh = '60';
  List<StationState> stations = [StationState(), StationState(), StationState()];

  bool get moisture => model == 'moistureModified';

  ArrheniusResult get result => computeArrhenius(arrheniusInput(
        model: model, order: order, limit: limit, initial: initial, targetTemp: targetTemp, targetRh: targetRh, stations: stations));

  void _example() => setState(() {
        model = 'standard';
        order = 'zero';
        initial = arrheniusExample.initial;
        limit = arrheniusExample.limit;
        targetTemp = arrheniusExample.targetTemp;
        targetRh = arrheniusExample.targetRh;
        stations = arrheniusExampleStations();
      });

  void _clear() => setState(() {
        limit = initial = '';
        targetTemp = '25';
        targetRh = '60';
        stations = [StationState(), StationState(), StationState()];
      });

  void _export() {
    final r = result;
    if (r.rates.isEmpty) {
      showToast(context, 'Enter at least two points for two or more stations to export.');
      return;
    }
    final g = r.global;
    exportPdf(context, title: 'Arrhenius Shelf-Life Predictor', sections: [
      PdfSection.keyValue('Inputs', [
        ('Model', moisture ? 'Moisture-modified Arrhenius (temperature + humidity)' : 'Arrhenius (temperature only)'),
        ('Reaction order', order == 'zero' ? 'Zero order' : 'First order'),
        ('Initial value / limit', '$initial / $limit'),
        ('Storage condition', '$targetTemp C${moisture ? ' / $targetRh % RH' : ''}'),
      ]),
      PdfSection.table('Rate constants by station', ['Station', 'Temp (C)', 'RH (%)', 'k (per month)', 'r2'], [
        for (final x in r.rates) ['${x.i + 1}', stations[x.i].tempC, stations[x.i].rh, x.k.toStringAsPrecision(5), fmt(x.r2, 4)],
      ]),
      if (g != null)
        PdfSection.keyValue('Arrhenius fit & prediction', [
          ('Activation energy Ea (kJ/mol)', fmt(g.ea / 1000)),
          ('r2 of ln k against 1/T', fmt(g.r2, 5)),
          if (g.humidity != null) ('Humidity coefficient', g.humidity!.toStringAsPrecision(5)),
          ('Predicted shelf life (months)', fmt(g.shelfLife, 1)),
        ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    return CalcScaffold(
      title: 'Arrhenius Shelf-Life Predictor (ASAP)',
      description: 'Accelerated stability shelf-life by the Arrhenius model',
      onExample: _example,
      onClear: _clear,
      onExportPdf: _export,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _setup(),
        const SizedBox(height: 16),
        for (var i = 0; i < stations.length; i++) ...[_station(i, r), const SizedBox(height: 16)],
        TextButton.icon(onPressed: () => setState(() => stations.add(StationState())), icon: const Icon(Icons.add, size: 16), label: const Text('Add station')),
      ]),
      result: _prediction(r),
    );
  }

  Widget _setup() => Section(title: 'Model & target', child: Wrap(spacing: 16, runSpacing: 14, children: [
        SizedBox(
          width: 300,
          child: KeyedDropdown<String>(
            label: 'Model',
            value: model,
            items: arrheniusModels,
            itemLabel: (m) => m == 'standard' ? 'Arrhenius (temperature only)' : 'Moisture-modified (needs 3+ stations)',
            onChanged: (v) => setState(() => model = v ?? 'standard'),
          ),
        ),
        SizedBox(
          width: 300,
          child: KeyedDropdown<String>(
            label: 'Reaction order',
            value: order,
            items: arrheniusOrders,
            itemLabel: (o) => o == 'zero' ? 'Zero order (value against time)' : 'First order (ln value against time)',
            onChanged: (v) => setState(() => order = v ?? 'zero'),
          ),
        ),
        SizedBox(width: 160, child: NumField(label: 'Initial value', text: initial, onChanged: (v) => setState(() => initial = v))),
        SizedBox(width: 160, child: NumField(label: 'Limit', text: limit, onChanged: (v) => setState(() => limit = v))),
        SizedBox(width: 200, child: NumField(label: 'Storage temperature', unit: 'C', text: targetTemp, onChanged: (v) => setState(() => targetTemp = v))),
        if (moisture) SizedBox(width: 200, child: NumField(label: 'Storage humidity', unit: '% RH', text: targetRh, onChanged: (v) => setState(() => targetRh = v))),
      ]));

  Widget _station(int i, ArrheniusResult r) {
    final s = stations[i];
    final rate = r.rates.where((x) => x.i == i).firstOrNull;
    return Section(
      title: 'Station ${i + 1}',
      subtitle: rate == null ? 'Needs two points' : 'k = ${rate.k.toStringAsPrecision(4)} per month, r2 ${fmt(rate.r2, 3)}',
      trailing: stations.length <= 2 ? null : TextButton(onPressed: () => setState(() => stations.removeAt(i)), child: const Text('Remove station')),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 16, runSpacing: 14, children: [
          SizedBox(width: 180, child: NumField(label: 'Temperature', unit: 'C', text: s.tempC, onChanged: (v) => setState(() => s.tempC = v))),
          SizedBox(width: 180, child: NumField(label: moisture ? 'Humidity' : 'Humidity (optional)', unit: '% RH', text: s.rh, onChanged: (v) => setState(() => s.rh = v))),
        ]),
        const SizedBox(height: 12),
        PointGrid(points: s.points, valueTitle: 'Value', onChanged: (p) => setState(() => s.points = p)),
      ]),
    );
  }

  Widget _prediction(ArrheniusResult r) {
    final g = r.global;
    return Section(
      title: 'Prediction',
      child: g == null
          ? Text(r.rates.isEmpty
              ? 'Enter at least two points for two or more stations.'
              : 'The ${moisture ? 'moisture-modified' : 'Arrhenius'} fit needs at least ${moisture ? 'three' : 'two'} stations with a measurable rate.')
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              StatTile(label: 'Predicted shelf life', value: g.shelfLife.isFinite ? fmt(g.shelfLife, 1) : '-', unit: g.shelfLife.isFinite ? 'months' : null),
              const SizedBox(height: 10),
              KeyValueList([
                KV('Activation energy', fmt(g.ea / 1000), unit: 'kJ/mol'),
                KV('r2 (ln k vs 1/T)', fmt(g.r2, 4)),
                if (g.humidity != null) KV('Humidity coefficient', g.humidity!.toStringAsPrecision(4)),
              ]),
              const SizedBox(height: 12),
              XYChart(
                xLabel: '1000 / T (1/K)',
                yLabel: 'ln k',
                series: [
                  ChartSeries(name: 'Stations', color: const Color(0xFF0369A1), points: [
                    for (final x in r.rates)
                      if (x.k > 0 && parseNum(stations[x.i].tempC) != null) (1000 / (parseNum(stations[x.i].tempC)! + 273.15), math.log(x.k)),
                  ]),
                  ChartSeries(name: 'Fit', color: const Color(0xFF0F172A), line: toPairs(g.spots)),
                ],
              ),
            ]),
    );
  }
}
