# Contributing to Pharma Calculators

Thanks for helping. This project computes numbers people may rely on in a pharmaceutical
laboratory, so correctness and traceability matter more than speed.

## Ground rules
- **Every calculation must be testable.** Engines live in `lib/engines/` as pure Dart (no Flutter
  imports) and must have a test in `test/engines/`. Prefer real reference data in `test_fixtures/`
  over hand-computed expectations.
- **Never change a formula silently.** If a result changes, say why in the PR, cite the source
  (pharmacopoeia chapter, ICH guideline, textbook, or captured reference output) and update the
  fixture it was checked against.
- **Keep engines and UI separate.** UI code goes in `lib/ui/`, `lib/app/` and `lib/calculators/`;
  engines never depend on them.
- **Be honest about gaps.** If a case does not match the reference, document it in the engine's
  header comment and in the README "Known gaps" list rather than loosening a tolerance.

## Setup
```
flutter pub get
flutter test
flutter analyze
flutter run -d chrome
```
Requires the Flutter stable channel (Dart 3.13 or newer).

## Workflow
1. Open an issue first for anything bigger than a small fix.
2. Branch from `master` (`feat/<topic>`, `fix/<topic>`).
3. Use Conventional Commits (`feat:`, `fix:`, `test:`, `docs:`, `refactor:`).
4. Make sure `flutter analyze` and `flutter test` pass; add or update tests.
5. Open a pull request using the template and describe what you verified.

## Adding a calculator
1. Write the engine in `lib/engines/<name>.dart` with a header comment (purpose, reference, verification).
2. Add `test/engines/<name>_test.dart` and any fixture under `test_fixtures/`.
3. Add the screen under `lib/calculators/<category>/` using the shared kit in `lib/ui/`.
4. Add its entry to `lib/calculators/registry.dart` and map the slug to your screen in one of the
   `lib/calculators/groups/g*.dart` files (one import line and one map line).

## Security and data
Do not commit real company, patient or customer data, credentials or API keys. Fixtures must be
synthetic or reference data. Report vulnerabilities privately (see `SECURITY.md`).

## License
By contributing you agree that your contributions are licensed under the MIT License.
