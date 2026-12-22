/// Working-standard preparation card (weight, potency, base / salt and up to three dilutions) used by the
/// dissolution profile screen.
library;

import 'package:flutter/material.dart';

import '../../engines/dissolution_profile.dart';
import '../../ui/ui.dart';
import '../common/dilution_table.dart';
import '../common/format.dart';

/// The typed working-standard fields.
class StdPrepText {
  StdPrepText({
    this.wt = '',
    this.potency = '',
    this.mw1 = '',
    this.mw2 = '',
    this.dil1 = '',
    this.ml2 = '',
    this.dil2 = '',
    this.ml3 = '',
    this.dil3 = '',
    this.ml4 = '',
    this.dil4 = '',
  });
  String wt, potency, mw1, mw2, dil1, ml2, dil2, ml3, dil3, ml4, dil4;

  StandardPrep toEngine() => StandardPrep(
        wt: parseNum(wt),
        potency: parseNum(potency),
        mw1: parseNum(mw1),
        mw2: parseNum(mw2),
        dil1: parseNum(dil1),
        ml2: parseNum(ml2),
        dil2: parseNum(dil2),
        ml3: parseNum(ml3),
        dil3: parseNum(dil3),
        ml4: parseNum(ml4),
        dil4: parseNum(dil4),
      );
}

class StdPrepCard extends StatelessWidget {
  const StdPrepCard({super.key, required this.std, required this.onChanged});
  final StdPrepText std;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    void set(void Function() f) {
      f();
      onChanged();
    }

    final conc = standardConcentration(std.toEngine());
    return Section(
      title: 'Working standard',
      subtitle: conc > 0 ? 'Standard concentration ${fmt(conc, 6)} mg/mL' : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 14, runSpacing: 14, children: [
          SizedBox(width: 150, child: NumField(label: 'Potency', unit: '%', text: std.potency, onChanged: (v) => set(() => std.potency = v))),
          SizedBox(width: 150, child: NumField(label: 'Mol. wt (base)', text: std.mw1, onChanged: (v) => set(() => std.mw1 = v))),
          SizedBox(width: 150, child: NumField(label: 'Mol. wt (salt)', text: std.mw2, onChanged: (v) => set(() => std.mw2 = v))),
        ]),
        const SizedBox(height: 14),
        DilutionTable(
          aTitle: 'Weight (mg) / taken (mL)',
          bTitle: 'Diluted to (mL)',
          steps: [
            DilutionStep('Stock', std.wt, std.dil1, (v) => set(() => std.wt = v), (v) => set(() => std.dil1 = v)),
            DilutionStep('Dilution 1', std.ml2, std.dil2, (v) => set(() => std.ml2 = v), (v) => set(() => std.dil2 = v)),
            DilutionStep('Dilution 2', std.ml3, std.dil3, (v) => set(() => std.ml3 = v), (v) => set(() => std.dil3 = v)),
            DilutionStep('Dilution 3', std.ml4, std.dil4, (v) => set(() => std.ml4 = v), (v) => set(() => std.dil4 = v)),
          ],
        ),
      ]),
    );
  }
}
