# Dissolution Validation Design - UI spec (captured live 2026-12-21)
Route: Calculators > Validation Protocol Design > Dissolution Validation Design. Page title "Dissolution validation", subtitle "Design · ICH Q2(R2) and USP <711>".
Header: back arrow; buttons "View protocol", "More" (dropdown), "Export PDF" (black). Tabs: Preparations | Parameters | Glassware | Designed solutions | Preparation flow.
Page opens PRE-FILLED with the example (Losartan Potassium + Hydrochlorothiazide). No separate Calculate/Example button on this page (auto-calculates).

## Tab 1: Preparations
Top bar: "Expand all", "Collapse all". Collapsible cards (chevron at right):
### Product & Protocol
- Product name (text) default "Losartan Potassium + Hydrochlorothiazide Tablets"
- Protocol / reference no. (optional) (text) default "VAL-DISS-001"
### Active Ingredients & Working Standards   [badge "N actives"]
Each active row: chip "API-n", name text field, red trash (Remove); below: "Potency (% as is)" and "Conversion factor" (two columns).
 - API-1 Losartan Potassium, potency 99.6, conversion 1
 - API-2 Hydrochlorothiazide, potency 99.2, conversion 1
Button (outlined full width): "+ Add active"
### Dosage Strengths   [badge "N strengths"]
Each strength card: name text (e.g. "50/12.5 mg"), pill button "Validation" (outlined with flag icon when not validation strength; filled black with check icon when selected as THE validation strength; exactly one), red trash.
 - "Avg. unit weight (mg)" | "Placebo / unit (mg)" (placeholder "auto 137.5" = auto computed, optional override)
 - Sub-heading "Label claim (mg / unit)": one numeric field per active labelled with active name
 - Sub-heading "Sample dilution after withdrawal" with right-aligned factor text ("none" when blank, "× 0.5" for 5->10): fields "Take (mL)" "Dilute to (mL)" (placeholder "blank = none")
 - black full-width button "Next: select parameters ->" (switches to Parameters tab)
 Example: 50/12.5 mg: unit 200, placebo auto 137.5, claims 50 / 12.5, no dilution, NOT validation. 100/25 mg: unit 400, placebo auto 275, claims 100/25, dilution take 5 dilute to 10 (x0.5), IS validation strength.
 Button "+ Add strength".
### Dissolution Conditions (method)
Grid 2 cols: Medium (text, "0.1 N HCl"); Medium volume (mL) 900; Apparatus "USP II (paddle)" (text); Vessels per bath 6; Speed (rpm) 50; Sampling time (min) 30; Q (%) 80; Withdrawal (mL) 10.
Sub-heading "Target at 100% release": per strength a card: name, "Unit 200 mg · placebo 137.5 mg / unit"; per active a row: name, "In vessel 55.56 µg/mL · injected as is" (or "injected after 5 → 10 mL"), big value on right with "µg/mL" (value = injected conc). Example: 50/12.5: LOS in vessel 55.56 inj 55.56; HCT 13.89/13.89. 100/25 (validation, outlined darker): in vessel 111.11 injected after 5 -> 10 mL => 55.56; HCT 27.78 -> 13.89.
(In-vessel = claim*unit... = claim mg/900 mL*1000; injected = in-vessel * take/dilute.)
### Standard Preparation (method)
Per active card: name; "Weight in standard (mg)" input (28 / 7); read-only "Std conc. (µg/mL) · 100.4% of target" shown as "55.78" / "100.0% of target" "13.89".
- "Primary flask (mL)" 100
- "Standard dilution steps": rows numbered chip "1", "Aliquot (mL)" 10 -> "Into flask (mL)" 50, red trash; button "+ Add dilution step".

## Tab 2: Parameters
Heading "Validation parameters" / "Tick the parameters to include. Levels and number of preparations are set inside each parameter." Each is a card with a checkbox + icon + title + subtitle:
1. System Precision (SST) - "Standard preparations and standard check." field "Standard preparations" = 2
2. Specificity - "Medium blank and placebo in vessel for each strength." (no fields)
3. Linearity - "Levels as % of 100% release." "Prepared from" dropdown: "Separate Linearity Stock Solution" | "Standard Stock (STD-STK-1 / STD-1)"; "Levels (% of release)" "7 levels"; rows chip L-1..L-7 label "Linearity level", numeric % field, trash. Defaults 50,80,90,100,110,120,150. "+ Add linearity level"
4. Method Precision - "Units dissolved in separate vessels (repeatability)." "Units (vessels)" 6; toggle "Test each strength" (default ON)
5. Intermediate Precision - "Different analyst, instrument or day." "Units (vessels)" 6; toggle "Test each strength" (default OFF)
6. Accuracy / Recovery - "API added to placebo in vessel at each level." "Vessels per level" 3; "API addition" dropdown: "Weigh API into vessel" | "Spike from Accuracy Stock Solution"; "Levels (% of label claim)" "3 levels": A-1 50, A-2 100, A-3 150 (label "Accuracy level"); "+ Add accuracy level"
7. Robustness - "Deliberate changes in dissolution and chromatographic conditions." "Dissolution conditions" 5; "Units per condition" 6; "HPLC / UV conditions" 5; "Units per condition" 1
8. Range - "Vessels at the range extremes." "Vessels" 6
9. Filter Study - "Filtered vs centrifuged / unfiltered sample." "Filters" 3; "Units" 1
10. Solution Stability - "Standard and sample solutions re-analysed over time." (no fields)
Bottom black button: "Next: glassware & weighing ->"
All ten ticked by default.

## Tab 3: Glassware
Heading "Glassware & weighing" / "Check the pipettes, flasks and weight limits the design may use, then press Calculate."
Collapsible card "Glassware, Weighing & Tolerance":
- Volumetric pipettes available (mL): text "1, 2, 3, 4, 5, 6, 7, 8, 9, 10" (comma list)
- Volumetric flasks available (mL): "10, 20, 25, 50, 100, 200, 250, 500, 1000"
- Largest flask (mL) 100 | Minimum pipette volume (mL) blank, placeholder "blank = smallest pipette"
- Switch "Allow graduated-pipette volumes (0.1 mL steps)" / helper "Off: volumetric (bulb) pipettes only." default ON
- Largest graduated pipette (mL) 10
- API min weight (mg) 10 | API max weight (mg) 250
- Balance min weight (mg) blank placeholder "blank = not checked" | Allowed shift (%) 2
- Switch "Correct standard weights for potency" / "Uses each standard's CoA potency (% as is). Off: weigh nominal. The salt / base conversion factor is always applied." default ON
Sticky bottom bar (all input tabs, until calculated): "2 actives · 2 strengths" / "Validation strength: 100/25 mg" + black "Calculate" button.

## Tab 4: Designed solutions  -> see raw_pages/designed_solutions_text.txt
Before calculating: empty state icon + "Not calculated yet" / (1) Enter preparations and conditions (2) Select validation parameters (3) Check glassware, then Calculate / black button "→ Go to Glassware".

## Tab 5: Preparation flow  (disabled-looking in More menu until calculated)
Card header icon + "Preparation Flow" / "How much to take, from which solution, into which flask. Tap a card to trace it." Print icon button top right (opens print/PDF of the flow).
Filter chips: All | Stocks | SST & Specificity | Linearity | Precision | Accuracy & Range | Robustness, filter & stability.
Stages (vertical timeline, numbered black circles with count at right):
 "Stage 1 · Weigh & dissolve" (count 18): cards for stocks (STD-STK-1, STD-STK-2, LIN-STK-1; label "Stock / Standard") and every vessel solution (placebo, MP, IP, ACC, RNG, ROB, FILT, STAB). Card: grey mono code chip, bold name, coloured group label under name (Stock / Standard grey, Specificity purple, Method precision orange, Intermediate precision red-orange, Accuracy green, Range green, Robustness pink, Filter study teal, Solution stability violet, System suitability teal, Linearity blue). Body rows: item name left + amount right bold: stock: "Losartan Potassium 28 mg", "Hydrochlorothiazide 7 mg"; placebo: "Placebo 137.5 mg"; vessel unit rows: "100/25 mg  1 unit"; accuracy: Placebo 275 mg, API weights. Then a tinted action bar: stocks "↓ Make up to 100 mL with diluent" (then "→ Used in: STD-1" footer); vessels "↓ In 900 mL medium; withdraw 10 mL at 30 min, filter[, dilute 5 mL → 10 mL with medium]" with right "×6" replicate count (×3, ×6, ×30, ×5; none for single).
 "Stage 2 · First dilution" (count 9): STD-1, STD-2 ("System suitability"): row "STD-STK-1 Standard Stock Solution 1   10 mL" + bar "↓ Make up to 50 mL flask with diluent"; LIN-1..7 (Linearity) "LIN-STK-1 Linearity Stock Solution 1  2.5 mL / 4 / 4.5 / 5 / 5.5 / 6 / 7.5 mL" + "↓ Make up to 100 mL flask with diluent". (Further stages exist when multi-step dilutions: "Stage 3 · Second dilution", ...)
Tapping a card highlights it (grey background) and traces ancestors/descendants.

## Header controls
- "View protocol": see view_protocol section below.
- "More" menu: "Author ICH Q2(R2) protocol", "Load example study", "Preparation flow" (greyed until calculated).
- "Export PDF": exports the designed-solutions report.
API: POST https://api.labquants.com/v1/diss/design  with body = whole form state (see api_capture_0.json). Calculate button triggers it (not automatic).

## Additional facts (from bundle main.dart.js + live)
- More menu items (in order): "Author ICH Q2(R2) protocol" (opens Protocol Author sheet prefilled), "Load example study", "Preparation flow" (switch to flow tab; disabled until calculated), "Clear form" (reset to blank: one active {id a1,name '',potency 100,conv 1}, one strength s1 blank).
- Stock volume check: right "X mL needed"; status text "Sufficient" (green + check) or "Short by N mL" (red).
- Add active default: name placeholder "Active name", potency 100, conversion 1; chip API-n; each strength gets extra claim field labelled "Active n" with placeholder "mg".
- Add strength default: name placeholder "Strength (e.g. 100/25 mg)", unit weight placeholder "mg", placebo placeholder "auto 0", claims blank.
- Empty state steps text in bundle: "Enter preparations and conditions", "Select validation parameters", "Check glassware, then Calculate"; button "Go to Glassware".
- Preparation flow print icon tooltip "Print this view".
- View protocol sections for dissolution: 1.0 Objective, 2.0 Dissolution Conditions, 3.0 Actives and Strengths, 4.0 Test and Standard Preparation, 5.0 Validation Studies, 6.0 Stocks to Weigh, 7.0 Validation Solutions & Vessels, 8.0 Step-by-Step Preparation, 9.0 Material Requirements, 10.0 Volume Sufficiency of Stocks, 11.0 Approval.
- Not captured live: Export PDF file (download needs permission); Author protocol sheet (other agent's sheet); inline validation messages (none observed; button just posts and shows API error).
- Request body: see api_capture_0.json (keys: productName, protocolNo, actives[{id,name,potencyPct,convFactor}], strengths[{id,name,avgWtMg,placeboMg,labelClaim{aid:mg},dilA,dilV}], valStrengthId, diss{medium,mediumVolumeMl,apparatus,rpm,timeMin,qPct,withdrawMl,vesselsPerBath}, std{weights{aid:mg},flaskMl,dilutions[{aliquotMl,toVolumeMl}]}, params{sstOn,sstN,specOn,linOn,linLevelsStr,linSrc('stock'|?),mpOn,mpN,mpPerStr,ipOn,ipN,ipPerStr,accOn,accLevelsStr,accReps,accMode('weigh'|'spike'?),rangeOn,rangeN,robOn,robDConds,robDUnits,robHConds,robHUnits,filtOn,filtFilters,filtUnits,stabOn,applyPotency}, glassware{pipettes[],flasks[],maxFlaskMl,allowGrad,gradMaxMl,tol,apiMin,apiMax,balMin,minPipetteMl}).
  Response: {ok,result:{glassware,rawStocks,solutions,notes,warnings,volumeCheck,standardMaterials,unitsPlacebo,summary}}.
