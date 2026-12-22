# LabQuants "GC-HS Validation" (Residual Solvents Validation Design) - UI spec

SOURCE: derived from the Flutter bundle `site/main.dart.js` (class XZ state, build methods aDD/b_c/aDo/aEH/aDP, aDo etc.) because the in-app
browser had no free tab (tab cap reached; no live-browser screenshots could be taken). Raw bundle excerpts are in `raw_pages/bundle_*.txt`.
API corpora: `corpus/gchs_design.json` (120), `corpus/gchs_design_v2.json` (300 fresh live-API cases, all ok), `corpus/gchs_protocol.json` (40).

## Shell
- Title "GC-HS validation"; subtitle "Residual solvents · ICH Q2(R2) and Q3C" (appbar compact title "GC-HS Validation", sub "Residual solvents · ICH Q2(R2) & Q3C").
- Header buttons: "View protocol" (outlined, icon), "More" (dropdown), "Export PDF" (filled). Compact/mobile: icon buttons "View protocol", "Print / Export PDF", overflow "More actions".
- More menu items (in order): "Author ICH Q2(R2) protocol" (=View protocol: calls /v1/protocol/gchs then opens the protocol viewer), "Load example data", "Preparation flow" (jumps to Flow tab), "Clear form".
- Tabs (desktop label / mobile bottom-nav label): Preparations/Preps, Parameters/Parameters, Glassware/Glassware, Designed solutions/Solutions, Preparation flow/Flow.
- Bottom action bar on the Glassware tab (index 2): primary button "Calculate" (text becomes "Calculating…" while running, "Recalculate" once a result exists); left info text "Sample: {sampleMg} mg into {volumeMl} mL" and "{n} residual solvent(s)". After the first Calculate, any edit auto-recalculates (debounced ~ 0.6 s).
- Snackbars: after Load example: "Example data loaded and calculated." (if already calculated) else "Example loaded. Check Parameters and Glassware, then press Calculate."; print before calculate: "Please calculate the design first before printing."; protocol failure: "The protocol could not be written."; calc failure: server error text.
- After Calculate success the app jumps to tab 3 (Designed solutions) and sets the chip filter to "all".
- Collapsible cards ("sections") share the toggle state; "Expand all" / "Collapse all" buttons appear above the cards on the Preparations and Designed solutions tabs.

## Tab 1 - Preparations (sections, each collapsible; Expand all / Collapse all)
Section ids: rs_product, rs_solvents, rs_sample_prep, rs_std_prep. A header guide card (`aDg`) precedes them.

### 1. Product & Protocol (icon: tag)
- Product name (text; hint "e.g. Paracetamol Tablets 500 mg"; default "Paracetamol Tablets 500 mg")
- Protocol / reference no. (optional) (hint "optional"; default "VAL-RSGC-001")

### 2. Solvents (ICH Q3C limit & purity)  subtitle "{n} solvent(s)"
One card per solvent, numbered 1..n, with delete button when n>1 (row-level), then footer button "Add solvent" (adds {id v<timestamp>, name "", class "2", limit 0, purity 100}).
Per solvent card:
- Solvent name (type to search ICH Q3C) - autocomplete over the Q3C table; each hit shows "C{class}" badge, name, and "Class N  ·  {limit} ppm  ·  PDE {pde} mg/day  ·  {concern}". Picking a hit fills name, ICH class, limit (ppm) (a5I).
  Below the field: if text empty nothing; if not an exact Q3C name: "Not in the ICH Q3C list — enter class and limit manually."; else a info chip "ICH Q3C: Class N · X ppm · PDE …" with a "Use Q3C values" button shown only when class/limit differ from the table.
- ICH class (dropdown "1","2","3","other" shown as "Class 1/2/3", "Other"), Limit (ppm) (number), Purity (%) (number, hint "100")
- LOQ (ppm) (hint "Auto"), LOD (ppm) (hint "Auto") (blank = auto from the LOQ-% / LOD-ratio parameters)
Defaults list (default state): v1 Methanol 2 / 3000 / 99.9, v2 Acetone 3 / 5000 / 99.8, v3 Dichloromethane 2 / 600 / 99.9, v4 Toluene 2 / 890 / 99.8.

### 3. Sample Preparation (method)  icon: description
- Sample (mg) (default 250), Into (mL) (default 25)
- Prepared in (dropdown): "Volumetric flask" (value flask) | "Headspace vial (direct)" (value vial)
- If flask: "Then into vial (mL)" (default 5), "Placebo (mg), if used" (hint "= sample")
- Info row: "Target at 100% of limit" / "LOQ at {loqPct}%"
- One read-only line per valid solvent (name, Limit/LOQ/LOD text and concentration in µg/mL): "Limit {limit} ppm\nLOQ {x} ppm ({µg/mL} µg/mL)  ·  LOD {y} ppm ({µg/mL} µg/mL)", value = limit*sample/1000/volume µg/mL, unit "µg/mL".

### 4. Standard Preparation (method)  icon: science
- Switch "Separate stock for each solvent, then mix" (helper: ON "Each solvent weighed into its own flask; an aliquot of each stock goes into one mixed-standard flask." / OFF "Off: all solvents weighed into one flask.")
- Per solvent (collapsible card titled with the solvent name):
  - if separate-stock: "Stock flask (mL)" (default 100), "Aliquot into mix (mL)" (default 5)
  - "Weight in stock (mg)" (separate) / "Weight in standard (mg)" (single flask); (mg), and read-only "Std conc. (µg/mL) · {x}% of limit" (warn colour when |level-100| > 10)
    std conc = weight*purity/100*1000/flask * dilution factor [* aliquot/mixFlask when separate]
- Fields: "Mixed standard flask (mL)" (separate) or "Primary flask (mL)" (default 100), "Into vial (mL)" (default 5)
- Sub-section "Standard dilution steps": rows of (Aliquot mL, To volume mL), default one row (1 -> 100); add/remove step.
Footer button: "Next: select parameters".

## Tab 2 - Parameters (heading card: "Validation parameters" - "Tick the parameters to include. Levels (% of each solvent limit) and preparations are set inside each parameter.")
Each parameter is a card with enable switch + icon + subtitle + fields (fT):
1. System Precision (SST) - "Standard preparations injected from replicate vials." - Standard preps (sstN, 1), Vials each (sstVials, 6)
2. Specificity - "Blank vials and individual solvent identification." - switch "Individual solvent solutions" (specIndiv, ON); Blank vials (specBlanks, 2)
3. LOD & LOQ - "Sensitivity solutions at a % of each solvent limit." - LOQ (% of limit) (10), LOD ratio (× LOQ) (0.33), LOQ vials (6), LOD vials (3)
4. Linearity - "Levels as % of each solvent limit." - level chips ("Levels (% of limit)" "{n} levels", "Add linearity level" dialog with "L" prefix), default 50,80,100,120,150; Replicates per level (1); Prepared from (dropdown "stock" | "std")
5. Method Precision - "Independent sample preparations (repeatability)." - switch "Spiked at 100% of limit" (mpSpiked ON), Sample preparations (mpN, 6)
6. Intermediate Precision - "Different analyst, instrument or day." - switch "Spiked at 100% of limit" (ipSpiked ON), Sample preparations (ipN, 6)
7. Accuracy / Recovery - "Sample spiked at each level (% of limit)." - level chips ("Add accuracy level", "A" prefix) default 50,100,150; Preps per level (accReps, 3)
8. Robustness - "Deliberate variations in GC-HS conditions." - Conditions (robConds, 6), Reps per condition (robReps, 1)
9. Range - "Preparations at the range extremes." - Preparations (rangeN, 6)
10. Solution Stability - "Standard and spiked sample re-injected over time." - (no fields)
Footer button: "Next: glassware & weighing". Level lists are parsed with /[,;\s]+/ into numbers.

## Tab 3 - Glassware (heading "Glassware & weighing" - "Check the pipettes, flasks and weight limits the design may use, then press Calculate.")
Section "Glassware, Weighing & Tolerances" (rs_glassware):
- Volumetric pipettes available (mL) (comma list; default 1..10)
- Volumetric flasks available (mL) (default 10,20,25,50,100,200,250,500,1000)
- Largest flask (mL) (100)
- Switch "Allow graduated-pipette volumes (0.1 mL steps)" (helper "Off: volumetric (bulb) pipettes only."); when ON: "Largest graduated pipette (mL)" (10)
- Solvent min weight (mg) (20), Solvent max weight (mg) (2000)
- "Balance minimum weight, USP <41> (mg) — blank = not checked"
- Allowed shift (%) (tol, 2), LOQ / LOD shift (%) (tolLoq, 10)
Bottom bar: Calculate (see Shell).

## Tab 4 - Designed solutions (empty state if not calculated: "Enter solvents and preparations" / "Select validation parameters" / "Check glassware, then Calculate" steps with button "Go to Glassware")
- Summary card: "{n} solutions · {k} stocks"; stat chips: Sample "{totalSampleG} g" (summary.totalSampleG, 2 dp), Vials "{totalVials}", Diluent "{approxDiluentMl} mL".
- Warnings (each prefixed "⚠  ") from result.warnings.
- Section "Stocks to Weigh" ({k} stocks): per raw stock: code + name + "{volumeMl} mL flask" (+ "  ·  ×{makeTimes}"), "Weigh {mg} mg {solvent}." per solvent and "Make up with diluent → {vol} mL and mix." (+ "Prepare {n} flasks.").
- Filter chips: All, SST & Specificity (sst,spec), LOQ / LOD (loq), Linearity (lin), Precision (mp,ip), Accuracy & Range (acc,range), Robustness & stability (rob,stab). [Stocks group is not a chip]
- Expand all / Collapse all; one card per solution: code · name; role; subtitle "{finalVolume} mL vial|flask · {preps} prep(s) · {vials} vials"; body = "How to prepare" steps (cme) + "Resulting concentration" list (µg/mL per solvent, "Target x µg/mL", ok/warn flag when |conc/target-1| <= tol/100).
- Section "Solvent Material Requirements": rows solvent name, "{totalMg} mg total", "{usage} · {weighMg} mg × {nPreps}".
- Section "Stock Volume Check": rows "{code}  {name}", "{needMl} mL needed", "Made {madeMl} mL (×{flasks}) · taken {takenMl} mL", status "Sufficient" or "Short by {need-made} mL" (isShort).

## Tab 5 - Preparation flow
Mind-map / flow of all solutions grouped by group (stock, sst, spec, loq, lin, mp, ip, acc, range, rob, stab) with legend (Stock / Standard, System suitability, Specificity, LOQ / LOD, Linearity, Method precision, Intermediate precision, Accuracy, Range, Robustness, Solution stability), filter chips (All, Stocks, SST & Specificity, LOQ / LOD, Linearity, Precision, Accuracy & Range, Robustness & stability), per-filter PDF export "GCHS_Preparation_Flow.pdf". Empty state same as tab 4.

## Export PDF
`GCHS_Validation_<Product_Name>.pdf` - product, protocol no., all solutions, stocks, flow. Calculates first if needed.

## API
POST https://api.labquants.com/v1/gchs/design  body = {productName, protocolNo, solvents[{id,name,ichClass,limitPpm,purityPct,loqPpm,lodPpm}], sample{sampleMg,volumeMl,mode,vialMl,placeboMg}, std{weights{id:mg},flaskMl,dilutions[{aliquotMl,toVolumeMl}],vialMl,individual,stockFlaskMl{id},aliquotMl{id},mixFlaskMl}, params{sstOn,sstN,sstVials,specOn,specBlanks,specIndiv,specPlacebo(false),loqOn,loqPct,lodRatio,loqVials,lodVials,linOn,linLevelsStr,linReps,linSrc,mpOn,mpN,mpSpiked,ipOn,ipN,ipSpiked,accOn,accLevelsStr,accReps,accLoq(true),rangeOn,rangeN,robOn,robConds,robReps,stabOn}, glassware{pipettes,flasks,maxFlaskMl,allowGrad,gradMaxMl,tol,tolLoq,solvMin,solvMax,balMin}}
Response result: glassware, rawStocks{id,code,kind,name,weights,volumeMl,auto,fixed,makeTimes,reps}, solutions{id,code,name,group,role,order,finalVolume,inVial,note,components[{src,vol,weigh,mg,matrix}],targets,concentrations,reps,makeTimes,vials,tol,overTol,locked,level,prepNote}, notes, warnings, volumeCheck[], solventMaterials[], summary.
POST /v1/protocol/gchs body {design, meta{productName,protocolNumber,methodId}, glassware} -> protocol document (sections, acceptance criteria, injection sequence, sign-offs) shown in the "View protocol" dialog.
