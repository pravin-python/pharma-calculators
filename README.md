# LabQuants

A Dart / Flutter toolkit of pharmaceutical laboratory calculators and analytical method
validation helpers.

LabQuants is a set of 54 calculators used in everyday QC / analytical development work, plus
validation-protocol design sheets that turn a method and its acceptance criteria into the
solutions, glassware and bench steps needed to run it.

## About the project

**What it covers**
- Assay by HPLC/UV and titration, method precision, recovery, filter compatibility, content uniformity and acceptance value
- Dissolution profile, media addition/change, F1/F2 and dissolution recovery
- Related substances: LOQ precision, method precision, recovery, solution stability, multiple standards, linearity/RRF
- Residual solvents and ICH Q3C / Q3D / Q3A-B limits, nitrosamine (ICH M7) acceptable intake
- Karl Fischer, loss on drying, residue on ignition, friability and hardness, solution and buffer preparation
- HPLC gradient and chromatographic adjustments (USP/EP), statistics, solution stability
- Shelf-life prediction (ICH Q1E and Arrhenius / ASAP), swab recovery for cleaning validation
- Validation protocol design (Assay, Dissolution, Related Substances, GC-HS) and an ICH Q2(R2) protocol & SOP author

**How it is built**
- `lib/engines/` pure-Dart calculation engines, with no Flutter dependency, so they can be reused on any Dart platform
- `lib/app`, `lib/ui`, `lib/calculators/` the Flutter app (web and Windows)
- `test/` and `test_fixtures/` every engine is checked against captured reference input/output pairs

**How it was verified**
The original server-side formulas were not available, so each engine was re-derived and compared
with real captured reference results. Run `flutter test` to repeat all checks.

**Known gaps**
- The protocol *design* solvers do not reproduce the original private glassware optimiser: assay
  15/120, dissolution 12/121 and related substances 3/147 cases are fully identical to the reference
- A few reference cases differ by floating-point noise or an upstream quirk (each engine's header comment lists them)
- The original application source was not recovered, so the UI is a rebuild

> Results are an aid. Verify independently before using them for any regulated (GxP) decision.

## Getting started
```
flutter pub get
flutter test
flutter run -d chrome
```

## About the owner

Created and maintained by **pravin-python**, [github.com/pravin-python](https://github.com/pravin-python).

## Contributing
See [CONTRIBUTING.md](CONTRIBUTING.md), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) and [SECURITY.md](SECURITY.md).

## License
[MIT](LICENSE)
