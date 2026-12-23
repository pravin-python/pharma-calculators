# Pharma Calculators

A Dart / Flutter suite of pharmaceutical laboratory calculators and analytical method
validation helpers, for web and Windows.

54 calculators for everyday QC and analytical-development work, plus validation-protocol design
sheets that turn a method and its acceptance criteria into the solutions, glassware and bench steps
needed to run it.

## About the project

### What is inside

| Category | Count | Examples |
|---|---|---|
| Validation Calcs | 21 | Statistics, linearity and LOD/LOQ, method precision, recovery (assay, dissolution, related substances), filter compatibility, solution stability, titration precision, swab recovery |
| Validation Protocol Design | 5 | Assay, Dissolution, Related Substances and GC-HS validation design; ICH Q2(R2) protocol and SOP author |
| ICH | 4 | Q3C residual solvents, Q3D elemental impurities, Q3A/B impurity limits, nitrosamine acceptable intake (M7) |
| Dissolution | 4 | Dissolution profile, media addition, media change, f1 and f2 |
| Assay, CU and RS | 10 | Assay by HPLC/UV, assay by titration, content uniformity (USP <905>), acceptance value, related substances, multiple standards |
| Utilities | 7 | HPLC gradient, chromatographic adjustments (USP/EP), solution and buffer preparation, loss on drying, residue on ignition, Karl Fischer |
| Stability | 2 | ICH Q1E regulatory shelf life, Arrhenius / ASAP prediction |
| Physical | 1 | Friability and hardness |

Every calculator has **Example**, **Clear** and **Export PDF**; the chromatography-based ones also have **Import**
(CSV, TSV, TXT and XLSX peak-area reports). The app has a collapsible sidebar, search, recently used
and favourites, six appearance modes with 17 accent colours, and a dark mode.

### How it is built

```
lib/
  engines/      pure-Dart calculation engines (no Flutter dependency, reusable anywhere)
    design/     validation-protocol design solvers
    protocol/   protocol text and template engine
    data/       ICH solvent, element and nitrosamine catalogues
  app/          shell, home, settings, About and Privacy
  ui/           shared widgets: CalcScaffold, fields, data grid, PDF export, import dialog
  calculators/  one screen per calculator, registered through registry.dart and groups/
test/           engine tests against reference data, plus widget tests per screen
test_fixtures/  captured reference input/output pairs used by the engine tests
docs_ui_spec/   captured UI specification and screenshots used for the rebuild
tool/           scripts that generated data tables and captured reference data
```

### How it was verified

The original server-side formulas were not available, so each engine was re-derived and compared
with captured reference results (`test_fixtures/`). For the calculators the captured cases agree
fully or to within the few exceptions listed in each engine's header comment (for example assay,
dissolution, titration, f1/f2, related substances, residual solvents, ICH Q3A/B and Q3C/Q3D,
LOD/LOQ, nitrosamine and chromatographic adjustments). Agreement is shown only for the inputs that
were captured. `flutter test` repeats the checks, and a test enforces that every registered
calculator has a real screen.

### Known gaps

- **Design solvers are partial.** The validation-protocol design solvers do not reproduce the
  original optimiser. Share of designs identical to the reference:

  | Design | Identical | Measured on |
  |---|---|---|
  | Dissolution | 453 of 625 | captured cases also used for tuning |
  | Assay | 71 of 200 | random requests not used for tuning |
  | Related substances | 296 of 727 (none of 130 `conservative` cases) | captured cases also used for tuning |
  | GC-HS residual solvents | 14 of 160 | random requests not used for tuning |

  Where they differ, weights, flasks or dilutions can differ, and some plans miss their target
  concentration. Check every design before preparing it.
- **Floating-point.** A few reference cases differ by floating-point noise or an upstream quirk.
- **Import.** PDF, Word and image reports are not read in the app; only CSV, TSV, TXT and XLSX.
- **Look and feel.** The UI is a rebuild from screenshots and a captured spec, not the original source.

> Results are an aid. Verify independently before using them for any regulated (GxP) decision.

## Getting started

Requires the Flutter stable channel (Dart 3.13 or newer).

```
flutter pub get
flutter test
flutter run -d chrome        # or: flutter run -d windows
flutter build web
```

## About the owner

Created and maintained by **pravin-python**, [github.com/pravin-python](https://github.com/pravin-python).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) and [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE)
