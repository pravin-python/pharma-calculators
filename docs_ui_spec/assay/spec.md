# LabQuants "Assay validation" (slug assay-validation-design) — UI spec

Captured live 2026-12-21 from https://www.labquants.com (Flutter web). Header: title "Assay validation", subtitle
"Design · ICH Q2(R2) multi-active". Breadcrumb: Calculators > Validation Protocol Design > Assay Validation Design.
Page opens with the Losartan+HCTZ example already loaded (state is client-only; leaving the page via Escape/back resets it).

Screenshots: ui_spec/assay/screenshots/*.jpg ; raw text: raw_pages/view_protocol_text.txt ; bundle strings: raw_pages/bundle_*.txt ;
API request/response: api/calc1_0_assay_design.json (POST /v1/assay/design), api/protocol1_0_protocol_assay.json (POST /v1/protocol/assay).

## Header buttons
- **View protocol** (outlined): opens a full-screen "Protocol" page (dark top bar: back arrow, "Protocol" + product name, right icon "Print / Export PDF").
  Content = client-built document, see "View protocol document" below.
- **More** (dropdown "More actions") items, in order:
  1. **Author ICH Q2(R2) protocol** -> calls POST /v1/protocol/assay {design:<design request>, productName, protocolNumber, methodId:"", hasDesignDoc:true}; opens the separate
     "Validation protocol author" page (VAL-ASSAY-2026-001 · Assay & Potency (HPLC/UV) · ICH Q2(R2); buttons Back, Preview, Copy as Markdown, Export PDF; tabs Header & ATP, Acceptance criteria, Protocol text, Sequence plan, Sign-off & reference). That is a different sheet (protocol author).
  2. **Load example** — loads the Losartan Potassium + Hydrochlorothiazide example (Formulation) or, if the method type is currently API, the Paracetamol API example (Paracetamol 4-Aminophenol impurity, VAL-ASSAY-API-001). Toast: "Loaded Losartan + Hydrochlorothiazide assay example. Check Parameters and Glassware, then press Calculate." / "Loaded Paracetamol API assay example. Check Parameters and Glassware, then press Calculate."
  3. **Preparation flow** — jumps to Bench SOP tab > Preparation flow sub-tab (needs a calculated design).
  4. **Clear / reset all** — empties all inputs (reset).
- **Export PDF** (black, filled): client-side PDF (file Assay_Validation_<product>.pdf) of the design: sections of designed solutions, "Weigh each material into the stated flask, dissolve in diluent and dilute to volume. Concentrations are corrected for potency and conversion factor.", "Design warnings", approval block (Prepared by / Reviewed by / Approved by, "Sign: ____ Date: ___/___/____"). No network call.
- Tabs (bottom-bar): Preparations | Parameters | Glassware | Designed solutions | Bench SOP. A sticky footer on Glassware (and others once data exists) shows "2 actives · 2 strengths / Target: 100/25 mg" + **Calculate** button (shows "Calculating…" while running). After a successful Calculate the app switches to "Designed solutions".
- Before calculation the Designed solutions / Bench SOP tabs show the empty state: icon, "Not calculated yet", numbered list "1 Enter preparations / 2 Select validation parameters / 3 Check glassware, then Calculate", button **Go to Glassware**.
- Bundle strings: "No design generated yet.", "Calculating…" , "The LabQuants server did not answer in time. Please try again."

## TAB 1 — Preparations (toolbar: "Expand all" / "Collapse all"; every section is a collapsible card with chevron)
Section order and fields (Formulation mode):
1. **Product & Protocol** — "Method type (Formulation or API) and identification"
   - Method type: segmented 2 buttons: "Formulation (Drug Product)" (default, black when selected) | "API (Drug Substance)".
     API mode helper (italic under buttons): "API mode: pure drug substance — no dosage strengths, no placebo blanks/spiking, and no content uniformity."
   - Product name (placeholder "e.g. Losartan Potassium + Hydrochlorothiazide Tablets 50/12.5 mg") — in API mode label is "API / substance name" (placeholder "e.g. Paracetamol (API)")
   - Protocol / reference no. (optional) (placeholder "e.g. VAL-ASSAY-2026-001")
2. **Active Ingredients** (badge "2 actives") — "Working standard potency and salt conversion factor (from CoA)"
   - Per active card: number badge, name text field (red trash icon "Remove" shown when >1), "Potency (%)" (99.6), "Conversion factor" (1).
   - Button "+ Add active ingredient" (new active "Active N", potency 100, factor 1; also adds label-claim entries, std weights).
3. **Dosage Strengths & Validation Target** (badge "2 strengths") — "Label claims per unit; the target strength is used for linearity, accuracy and range" — HIDDEN in API mode.
   - Per strength card: name field (placeholder "Strength (e.g. 50/12.5 mg)"), "Target" toggle chip (outlined flag icon; selected = black with check "Target"), trash (remove when >1)
   - "Avg unit weight (mg)" (200 / 400), "Placebo per unit (mg)" (auto: avg weight minus sum of label claims; placeholder grey 137.5 / 275.0 — read-only/auto when empty)
   - "Label claim per unit (mg)" heading, then one field per active (label = active name, suffix "mg").
   - Button "+ Add dosage strength".
4. **Test Preparation (as in method)** — "Sample powder equivalent to the active into a flask, then dilute"; API mode: title "Test Preparation (API sample)", sub "Weigh API sample into a flask, then dilute".
   - "Powder equiv. to (mg)" (API mode: "API sample weight (mg)") = 100; "Into flask (mL)" = 100
   - "Equivalent of active" dropdown (list of actives; Formulation only)
   - "Further dilution steps" list: rows "Aliquot (mL)" -> "Into flask (mL)" (5 -> 50), trash per row, button "+ Add dilution step"
   - Read-only grey summary box: "Nominal test concentration (100/25 mg)" (API: "Nominal test concentration (API)") with each active and µg/mL value (Losartan 100.00 µg/mL, HCTZ 25.00 µg/mL).
5. **Standard Preparation (working standard)** — "Working standard weight of each active, flask and dilution"
   - "Weights into primary flask (mg)" one field per active (50, 12.5; suffix mg); "Into primary standard flask (mL)" 50; "Further dilution steps" (5 -> 50) + add; read-only box "Working standard concentration" (99.60 / 24.80 µg/mL = weight*potency*factor/flask*aliquots).
6. **Impurities for Specificity (optional)** (badge "2 impurities") — "Known impurities / degradants spiked into the sample"
   - Per impurity: name field, trash, "Impurity of" dropdown (active), "Potency (%)" 100, "Conversion factor" 1. Button "+ Add impurity".
- Bottom button: **Next: select parameters →** (goes to Parameters).
- Example defaults: product "Losartan Potassium + Hydrochlorothiazide Tablets", protocol "VAL-ASSAY-2026-001", actives a1 Losartan Potassium 99.6/1, a2 Hydrochlorothiazide 99.2/1; strengths s1 "50/12.5 mg" avg 200 claims 50/12.5, s2 "100/25 mg" avg 400 claims 100/25 (target); test 100 mg equiv of a1 into 100 mL then 5->50; std 50 & 12.5 mg in 50 mL then 5->50; impurities i1 "Losartan related impurity" of a1 100/1, i2 "Chlorothiazide (HCTZ Imp A)" of a2 100/1.
- API example (Paracetamol): "Paracetamol (API)", VAL-ASSAY-API-001, impurity "4-Aminophenol" (bundle: "API 1", 100 mg, flasks 1..10).

## TAB 2 — Parameters
Heading "Validation parameters" — "Tick the parameters to include. Levels and number of preparations are set inside each parameter (% of the nominal test concentration)."
Each parameter = card with checkbox + icon + title + description, body shown when checked:
1. **System Precision (SST)** — "Standard preparations for replicate injections (system suitability / system precision)." — "Standard preps" = 2 (sstOn, sstCount)
2. **Specificity** — "Sample spiked with impurities, plus placebo." (API: "API sample spiked with impurities.") — "Impurity spike (% of assay)" = 1; switch "Individual impurity solutions" (on); switch "Placebo preparation for each strength" (on; Formulation only). (specOn, specSpikePct, specIndiv, specPlacebo)
3. **Linearity** — "Calibration levels around the nominal test concentration." — "Prepared from" dropdown: "Separate stock" (linSource "stock") / "Standard stock" (linSource "dilution"; corpus also has "weigh"); "Levels (% of test conc.)" header with "7 levels" counter; rows "L-1 Linearity level" with % number field + trash; defaults 50, 80, 90, 100, 110, 120, 150; button "+ Add linearity level".
4. **Method Precision** — "Assay of independent sample preparations (repeatability)." — "Preparations" = 6; switch "Repeat for each dosage strength" (on; Formulation only) (mpOn, mpCount, mpPerStrength)
5. **Intermediate Precision** — "Different analyst, instrument or day." — "Preparations" = 6 (ipOn, ipCount; ipPerStrength always false)
6. **Accuracy (Recovery)** — "Recovery across the assay range from placebo matrix." (API: "Recovery across the assay range (API without placebo).") — "Spiking mode" dropdown: "Direct weighing" (accMode "weigh") / "Stock spiking" ("stock"); "Preps per level" = 3 (accReps); "Levels (% of test conc.)" "3 levels" rows A-1.. 50/100/150 + "+ Add accuracy level"; switch "Add recovery corners for the other strengths" (off) — "Lowest strength at the lowest level and highest strength at the highest, each in its own placebo — the extreme excipient-to-API ratios." (accPerStrengthCorners; Formulation, >1 strength only)
7. **Robustness** — "Assay under deliberate chromatographic variations." — "Conditions" = 6 (robOn, robConditions, robReps=1)
8. **Range** — "Confirmation at the lowest and highest accuracy levels." — "Replicates" = 6 (rangeOn, rangeCount)
9. **Filter Study** — "Centrifuged vs filtered (membrane adsorption)." — "Filters" = 3 (filtOn, filtFilters)
10. **Solution Stability** — "Standard and unspiked test solution over time." (stabOn; no inputs)
11. **Content Uniformity (USP <905>)** — "Single-unit assay preparations (optional)." — default OFF; Formulation only. When on: "Units" = 10; heading "Preparation per strength": "One unit is dissolved in the first flask, then diluted. Leave blank and the designer chooses glassware so each strength is injected inside the linearity range. Aliquot 0 = no dilution step."; per strength (name header) three fields "First flask" / "Aliquot" / "Dilute to" (placeholder "auto"). (cuOn, cuUnits, per-strength cuFlaskMl/cuDilAliquot/cuDilFlask in strengths[]; params cuFlaskMl 100, cuDilAliquot 5, cuDilFlask 50 as defaults)
- Bottom: **Next: glassware & weighing →**
- applyPotency (Glassware tab switch) sits in params too.

## TAB 3 — Glassware
Heading "Glassware & weighing" — "Check the pipettes, flasks and weight limits the design may use, then press Calculate." Collapsible card "Weighing & Glassware" — "Available pipettes and flasks, weight ranges and balance limit":
- "Volumetric pipettes available (mL, comma-separated)" = "1, 2, 3, 4, 5, 6, 7, 8, 9, 10"
- "Volumetric flasks available (mL, comma-separated)" = "10, 20, 25, 50, 100, 200, 250, 500, 1000"
- row: "Largest flask (mL)" 100 | "Minimum pipette volume (mL)" (placeholder "blank = smallest pipette") | "Allowed shift from target (%)" 2
- row: "Active stock min (mg)" 10 | "Active stock max (mg)" 250
- row: "Impurity stock min (mg)" 2.5 | "Impurity stock max (mg)" 25
- "Balance minimum weight, USP <41> (mg) — blank = not checked" (placeholder "e.g. 10.0")
- switch "Allow graduated-pipette volumes (0.1 mL steps)" (on) + "Largest graduated pipette (mL)" 10
- switch "Correct standard weights for potency" (on) — "Uses each standard's CoA potency (% as is). Off: weigh nominal. The salt / base conversion factor is always applied."
- glassware JSON: {pipettes[], flasks[], maxFlaskMl, allowGrad, gradMaxMl, tolPct, apiMinMg, apiMaxMg, impMinMg, impMaxMg, balanceMinMg, minPipetteMl}
- Sticky footer: "2 actives · 2 strengths" / "Target: 100/25 mg" + **Calculate**.

## TAB 4 — Designed solutions (after Calculate)
- "Design notes" box (info icon) listing result.notes as bullets: "System suitability standards designed for similarity factor verification." "Linearity designed across 7 levels (50%, 80%, ...)." If warnings exist: a "Warnings" box (amber).
- Summary strip: flask icon, "29 designed solutions" / "Validation strength: 100/25 mg".
- Filter chips (single-select, "All" default): All | Stocks | SST | Specificity | Linearity | Precision | Accuracy | Robustness | Filter & stability.
- "Expand all" / "Collapse all".
- One collapsible card per solution: badge (code e.g. STD-STK-1), name, subline "50 mL flask · 1 prep" (or "N preps"). Expanded: "How to prepare" numbered steps (benchInstructions[].steps; a step "Pipette into the same flask:" shows a sub-list of rows: volume badge "5 mL", source name, code chip), then "Resulting concentration" (or "Resulting concentration (as injected, after 5 mL → 50 mL)" when thenDilute): one row per analyte: name, small "Target X µg/mL", big value right with unit "µg/mL"; for diluted ones a muted line "In the 100 mL flask: 10.000 µg/mL".
  Concentrations: 3 decimals. Row values from result.concentrations / benchInstructions resultingSummary / solution.targets.
- Order of solutions as returned by API (STD-STK-1, STD-1, STD-STK-2, STD-2, PLACEBO, IMP-STK-n, IMP-n, SPEC-SPK, LIN-STK, LIN-1..7, MP-n, IP, ACC-n, RNG-xx, ROB, FILT, STAB, [CU-n]).

## TAB 5 — Bench SOP (two sub-tabs, segmented control)
A) **Bench SOP**
- "Stock volume check" list: per stock: name, "Prepared 50 mL · 1 uses", "Sufficient" (green; shortfall = red "Shortfall"), right: big "5.0" + "mL needed" + green check (material requirements: totalVolumeNeeded, flaskVolume, usedInSolutions.length, isShortfall).
- "Bench preparation SOP" "29 solutions" with Expand all / Collapse all; grouped under group headers in this order: "Standard & Stock Solutions" (stocks), "System Suitability", "Specificity", "Linearity", then Method precision / Intermediate / Accuracy / Range / Robustness / Filter / Stability groups (same grouping the View protocol document uses). Each solution is a collapsible card (badge+name+"50 mL flask · 1 prep") with the numbered steps only (no concentration box).
B) **Preparation flow** — "How much to take, from which solution, into which flask. Tap a card to trace it." Print icon ("Print this view" -> PDF Assay_Preparation_Flow.pdf, header "PREPARATION FLOW — <product>", "Each card: source and amount taken, then make up to the flask volume with diluent.", "· Page n", "Sign: ____ Date: ___/___/______").
- Filter chips: All | Stocks | SST & Specificity | Linearity | Precision | Accuracy & Range | Robustness & others. Empty group: "No solutions in this group. Switch the study on first."
- Vertical stage timeline: "Stage 1 · Weigh & dissolve" (count e.g. 17), "Stage 2 · First dilution" (12), ("Stage 3..", "Dilution level N" for deeper). A solution is stage = depth of source dependency (weighed directly = 1, takes a stock = 2, ...). Right-hand count = number of cards.
- Card: colored code chip (colour by group: SST teal, Specificity purple, Stock grey/blue, Linearity blue, Method precision orange, Intermediate red-orange, Accuracy green, Range green, Robustness red, Filter teal, Stability purple), name, group label in same colour; then lines "label ........ amount" (e.g. "Losartan Potassium standard  50 mg", "Placebo 275 mg", "Sample powder (≡ 100 mg API) 400 mg", source rows "STD-STK-1 | Standard Stock 1   5 mL"), then a tinted bar "↓ Make up to 50 mL with diluent" with "×6" at right when reps>1; then "Used in: STD-1" (for stocks) or "Then dilute as the test preparation" (when thenDilute).
- Tapping a card highlights it (purple border) and dims others, with "Clear highlight" chip; tapping a stock highlights its consumers ("trace").

## View protocol document (client generated; see raw_pages/view_protocol_text.txt for the full text)
Banner "Validation Protocol — HPLC Assay / Solution design as per ICH Q2(R2)", key/value table: Product, Method type ("Formulation (Drug Product)" / "API (Drug Substance)"), Protocol no., Validation strength, Actives, Standard weight range ("10 – 250 mg"), Date (today). Sections:
1.0 Objective; 2.0 Actives and Strengths (tables: Active/Potency/Conv. factor/Std weight; Strength/Avg wt/Placebo/Label claim per unit/Target ✓; Specificity impurity/Of active/Potency/Conv. factor);
3.0 Test and Standard Preparation (two paragraphs); 4.0 Validation Studies (bullets per enabled study); 5.0 Validation Solutions (per group tables: Code | Solution | Take / weigh | Flask (mL) | Approx. conc. (µg/mL) | Preps); 6.0 Step-by-Step Preparation (per solution numbered steps incl. "Approximate concentration: …", "Prepare N separate flasks."); 7.0 Volume Sufficiency of Stocks (Stock/solution | Prepared (mL) | Required (mL) | Uses | Status OK); 8.0 Approval (Prepared by / Reviewed by / Approved by: Sign, Date).

## API wire format
POST https://api.labquants.com/v1/assay/design — body: see api/calc1_0_assay_design.json "req" (productName, protocolNo, actives[{id,name,potencyPct,convFactor}], strengths[{id,name,avgWeightMg,placeboWeightMg,labelClaims{aId:mg},cuFlaskMl,cuDilAliquot,cuDilFlask}], valStrengthId, testRefActiveId, testEquivMg, testFlaskMl, testDilutions[{aliquotMl,toVolumeMl}], stdWeights{aId:mg}, stdFlaskMl, stdDilutions[], impurities[{id,name,ofActiveId,potencyPct,convFactor}], params{...}, glassware{...}).
Response {ok, result:{solutions[], benchInstructions[], materialRequirements[], warnings[], notes[], concentrations{}}}.
Defaults for the extra params: robReps 1, ipPerStrength false, productType "Formulation"|"API".
