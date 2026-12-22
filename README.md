# LabQuants (Dart / Flutter backup)

Re-implementation of the LabQuants pharma calculators (www.labquants.com) in Dart.

The original server-side formulas were not available, so every engine in `lib/engines/`
was re-derived and checked against real captured API request/response pairs
(`test_fixtures/`). Run `flutter test` to re-verify.

## Status
- Phase 1 (done): all calculation engines, design solvers and protocol text engine in pure Dart, with corpus tests.
- Phase 2 (in progress): Flutter UI (sidebar, theme/dark mode, calculator screens, design sheets, protocol author, import).

## Known gaps (honest)
- Validation-protocol *design* solvers do not reproduce LabQuants' private glassware optimiser:
  assay 15/120, dissolution 12/121, related substances 3/147 fully identical to the live API.
- A few corpus cases differ by floating-point noise or server quirks (see headers in each engine file).
- Original Dart source of the LabQuants app was not recovered; the UI is a rebuild.

`docs_ui_spec/` holds the captured UI specification and screenshots used for the rebuild.
