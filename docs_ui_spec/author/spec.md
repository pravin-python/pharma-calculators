# LabQuants "ICH Q2(R2) Protocol & SOP Author" - UI spec

SOURCE: reconstructed from the Flutter bundle site/main.dart.js (class XY "ICH Q2(R2) Validation Protocol Author", state
XY at offset ~4502596; PDF builder clN ~870497; markdown builder aHc ~4511804+; API cbb ~957443). The in-app browser tab
cap was reached (no own tab could be created) so NO live screenshots were captured; everything below is from the compiled
Dart source plus live API probes (corpus/protocol_author_v2.json). Raw excerpts: raw_pages/bundle_author_ui_1.txt,
bundle_author_ui_2_pdf_markdown.txt.

## Entry / landing
- There is NO landing, project list or method-type chooser. The sheet "ICH Q2(R2) Protocol & SOP Author" (registry index 6)
  opens the author screen directly with a built-in default document (no design attached, `db == null`).
- The same screen is also opened from the design sheets (RS/Assay/Dissolution/GC-HS: "More > Author ICH Q2(R2) protocol")
  with the design attached (then section 6 contains the design's preparations, banner says "Built from your design").
- Import: no import step. Only "Custom reference text" ingestion (Sign-off & reference tab).
- Method type = "Template framework" chips on the last tab (4 types, default Assay & Potency).

## Default document (initState, when opened without a design)
protocolNumber "VAL-PROT-2026-001"; version "1.0"; documentTitle "ANALYTICAL VALIDATION PROTOCOL PER ICH Q2(R2)";
company "Pharmaceutical Quality Operations"; facility "Analytical Development & QC Laboratory"; dosageForm "Oral Tablet";
productName "Paracetamol & Caffeine Tablets"; activeSubstance "Paracetamol / Caffeine"; strength "500 mg / 65 mg";
methodId "AM-HPLC-VAL-001"; supersedes "New"; effectiveDate = today (YYYY-MM-DD); framework Assay & Potency (HPLC/UV).
ATP: intendedPurpose "Quantitative determination of Paracetamol and Caffeine in Finished Product tablets.";
targetAnalyte "Paracetamol, Caffeine"; sampleMatrix "Finished product tablet excipient blend."; reportableUnit "% of label claim";
workingRange "80.0% to 120.0% of nominal concentration"; maxBias "+/- 1.5%"; maxRsd "<= 1.5%".
Sections + criteria: loaded on open by POST /v1/protocol/template {type, productName} -> {sections[], criteria[]}
(sections: id, sectionNumber, title, contentMarkdown, status, regulatoryReferences[]; criteria: id, parameter, metric,
specification, regulatoryBasis, mandatory). Error snackbar: "The protocol template could not be loaded."
Injection sequence (hard-coded, not framework dependent), columns seq|vial|description|inj|purpose:
1 BLK-01 Diluent Blank 2 "Equilibration & Interference Check"; 2 SST-01 System Suitability Standard 6 "System Suitability Verification (%RSD, T, N)";
3 STD-01 Working Reference Standard (Bracket 1) 2 "Standard Calibration"; 4 PLC-01 Excipient Placebo Preparation 1 "Specificity / Placebo Interference";
5-7 LIN-01/02/03 Linearity Level 80%/100%/120% 1 "Linear Dynamic Range Challenge"; 8-9 PREC-01/02 Method Precision Prep 1/2 (100%) 1 "Repeatability Precision";
10 BRK-01 Bracketing Standard 1 "Detector Response Drift Check (<= 1.0%)".
Sign-offs (status Pending, name/signature/date blank):
 pre: "Author / Analytical Scientist" (Analytical Method Development); "Reviewed By (QC Section Lead)" (Quality Control); "Approved By (QA Manager)" (Quality Assurance)
 post: "Executed By (QC Analyst)" (QC); "Reviewed By (QC Reviewer)" (QC); "Authorized By (Head of Quality)" (QA)

## Frame (narrow layout = what the user saw)
Title "Validation protocol author"; subtitle "{protocolNumber} · {framework label} · ICH Q2(R2)".
Header buttons: Back (only if it can pop), Preview, Copy as Markdown, Export PDF (primary).
Tab bar: Header & ATP | Acceptance criteria | Protocol text | Sequence plan | Sign-off & reference.
(Wide layout titles: "ICH Q2(R2) Validation Protocol Author", subtitle "{no} • {framework}"; icon buttons tooltips
"Preview full protocol", "Copy Protocol as Markdown", "Generate & Print PDF Protocol"; tabs Header & ATP, Acceptance Matrix,
Protocol Text, Sequence Plan, Signoff & Reference.)

## Tab 1 Header & ATP (all inputs, 2-column grid)
Card "Document identification" (hint "Header information for cGMP document control"): Protocol number | Document version |
Document title (spans 2) | Drug product name | Active substance(s) | Strength / dose | Method SOP ID  (wide labels: Protocol Number, Document Version, Document Title, Drug Product Name, Active Substance(s), Strength / Dose, Target Method SOP ID).
Card "Analytical target profile (ICH Q14)" (hint "Purpose, sample matrix, working range and performance envelope"): Intended purpose (spans 2) | Sample matrix | Reportable unit | Validation range | Maximum tolerable bias | Maximum precision (% RSD). (targetAnalyte is stored but has no field.)
Edits are copied into the model on each change.

## Tab 2 Acceptance criteria
Card "Acceptance criteria (ICH Q2(R2))", hint "Typical limits with their ICH / USP basis · edit to match your SOP", badge = row count.
Table columns Parameter | Metric | Specification | Regulatory basis | Mandatory ("Yes" chip, else "Optional").
Empty state: "No criteria yet" / "Choose a template framework on the Sign-off tab."
(wide card: "ICH Q2(R2) Numerical Acceptance Criteria Matrix", subtitle same hint.)

## Tab 3 Protocol text
Banner: with design: "Section 6 includes your calculator design: stocks, every validation solution with its approximate concentration and step-by-step preparation, and the stock volume check." chip "Built from your design";
without: "This protocol was not created from a calculator design, so Section 6 has general text only. Open a validation calculator and choose More → Author ICH Q2(R2) protocol to include your preparations." chip "General text only".
Then one card per section: title "{number}  {title}", right chip = regulatoryReferences joined " · ", body rendered from markdown:
 headings (#..###### -> bold 13.5), bullets (-,*,•; indented bullets prefixed "– ") , numbered "1.  text", paragraphs; ** and ` stripped; [[DESIGN]] removed.

## Tab 4 Sequence plan
Card "Injection sequence", badge = rows, hint "{sum inj} injections · bracket standards, blanks and challenge samples";
table Seq | Vial ID | Description | Injections | Purpose.  (wide title: "Autosampler Chromatographic Sequence & Injection Plan", hint "Injection order: blank, system suitability, validation solutions, bracketing standard")

## Tab 5 Sign-off & reference
Card "Template framework" (hint "Re-aligns the acceptance criteria and narratives"): 4 choice chips, single select:
 "Assay & Potency (HPLC/UV)" (assay), "Related Substances & Impurities (HPLC/UPLC)" (relatedSubstances), "Residual Solvents (GC-HS)" (residualSolvents), "In-Vitro Dissolution Rate (Apparatus 1/2)" (dissolution).
 Picking a different one: reloads template (sections+criteria) for the product name, clears the design link, snackbar "Switched protocol framework to {label}". Same one = no-op.
Card "Custom reference text" (hint "Your own protocol text or SOP clauses · added as the last section"): multiline (5 lines) placeholder
 "Paste your own protocol text, acceptance rules or notes…" + button "Append to protocol": ignored if empty; otherwise appends section
 {id sec_custom_<ms>, number "<count+1>.0", title "Additional Requirements", text, refs []}, snackbar "Added as the last section.", clears the box.
 (wide: card "Reference Template Framework Selector", "Custom Protocol Reference Ingestion", button "Ingest & Append to Protocol")
Cards "Pre-approval sign-off" and "Post-validation sign-off": rows Role | Department | Name (– if blank) | Date (– if blank) | Status chip ("Signed" green, else "Pending").

## Preview
Opens a PDF preview page of the exact document (same builder as Export PDF).
## Copy as Markdown (snackbar "Protocol Markdown copied to clipboard!")
```
# {documentTitle}
**Protocol No:** {no} | **Version:** {version}
**Product:** {product} | **Active:** {active}
**Method ID:** {methodId} | **Effective Date:** {effectiveDate}

## Analytical Target Profile (ATP)
- Intended Purpose: ..
- Working Range: ..
- Max Acceptable Bias: ..
- Max Acceptable %RSD: ..

## Acceptance Criteria Matrix
- **{parameter}** ({metric}): `{specification}` [Ref: {basis}]
...

## Autosampler Sequence Plan
{n}. [{vial}] {description} ({inj} inj) - {purpose}
...

## {sectionNumber} {title}
{contentMarkdown}

```
## Export PDF (file "<protocolNumber sanitised [^A-Za-z0-9._-]->_>_Protocol.pdf", fallback Validation_Protocol; error "Could not create the PDF: ..")
Title = documentTitle; subtitle "{framework label} · ICH Q2(R2)"; product; meta list: Protocol No., Version, Product, Active substance, Dosage form, Strength, Method ID, Effective date, Company, Supersedes.
Sections: "Protocol Approval (before execution)" (sign-off table Role|Name|Department|Signature|Date) ; then every section "{number} {title}" with text parsed as above; special tables appended by id:
 sec_2_atp -> table Attribute|Requirement (Intended purpose, Target analyte(s), Sample matrix, Reportable unit, Working range, Maximum bias, Maximum %RSD; empty values omitted);
 sec_4_acceptance -> "### Acceptance criteria" + table Parameter|Evaluation|Acceptance criteria|Reference (if any);
 sec_6_sequence -> table #|Solution|Description|Inj.|Purpose;  sec_5_execution_sop -> design sub-steps if a design is attached.
 Finally "Post-Execution Review & Authorization" sign-off table.

## Fidelity probes
Live /v1/protocol/template for 4 types vs local protocolTemplate(): sections and criteria byte-identical.
