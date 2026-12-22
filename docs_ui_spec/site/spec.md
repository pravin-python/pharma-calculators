# LabQuants - non-calculator pages / menus inventory (www.labquants.com)

Captured 2026-12-21 by driving the live site in headless Chrome over CDP (scripts in `_tools/`; the in-app browser pane had hit its tab cap, so own tab could not be created), plus static analysis of `site/main.dart.js`. Screenshots are in this folder. No login, no accounts, nothing stored server side was touched (one tiny dummy CSV was POSTed to /v1/import/read to see the reply shape).

## 0. Architecture facts
- Single Flutter-web SPA. URL never changes (`/`); every path (/privacy, /terms, /about, /help ...) returns the same index.html. There are NO real routes: pages are Navigator pushes/dialogs. Only two full "pages" exist: **Home (Calculators hub)** and **a calculator page**, plus a full-screen **Privacy Policy** page.
- There is NO login, sign-up, account, profile, pricing, projects, history, saved-reports, templates, library, language switch, terms, feedback or contact form page. (grep of the bundle confirms: no such strings.)
- All user data is client side: Flutter `shared_preferences` -> browser localStorage keys with `flutter.` prefix. Nothing per-user on the server. Server (api.labquants.com) is stateless calc/design/import only.
- manifest.json: PWA name "LabQuants - Pharmaceutical Calculations", theme #00BFA5, standalone, portrait.

## 1. Home page "Calculators" (screens: home_1440.png, home_with_recent.png, mobile_home.png)
Reach: `/` (default). Greeting subtitle by time of day: "Good morning/afternoon/evening - 54 calculators".
Layout (desktop >= ~900 px): 72 px **left icon rail** | optional 236 px **calculator-list sidebar** | main column.
Main column top to bottom:
1. Header row: small "LabQuants" label, bar, big title "Calculators", greeting + count; right: **search box** "Search 54 calculators" with "Ctrl K" hint badge.
2. **Recently used** row (only if any recents; shown on narrow layout as a chip row "Recently used [Karl Fischer W...]"; on desktop it renders in a row above the chips once a calculator was opened).
3. **Category chip bar** (9 chips with counts, horizontal scroll on narrow): All 54 | Validation Calcs 21 | Validation Protocol Design 5 | ICH 4 | Dissolution 4 | Assay, CU & RS 10 | Utilities 7 | Stability 2 | Physical 1. Selected chip is highlighted with underline; filters the section list (selecting a chip shows only that section).
4. Optional **Favourites** section (accent bar orange, count) pinned above the sections; hint text on the right "Click star on a tile to pin it under Favourites" (hidden once there is a favourite).
5. Category sections, each with coloured accent bar, title and count. Section titles (numbered in the code, shown without numbers in the new UI): "Statistical and Method Validation Calculations" (21), "Validation Protocol Design" (5), "ICH impurity limits" (4; code title "3. ICH Guidelines"), "Dissolution & release" (4), "Assay, CU, RS & OVI" (10), "Preparation & utilities" (7), "Advanced stability" (2), "Physical testing" (1).
6. **Tile (card)** per calculator, 3 columns at 1440 px, ~397x176: coloured gradient/wave background (per-category colour), white icon square (SVG), title, one-line description, **star** top-right (Add/Remove from favourites), buttons **Open** and **What it does**.
   - "What it does" = alert dialog: "<Category> / <Title>", description text (fallback "No description has been written for this calculator yet."), buttons Close | Open calculator (what_it_does.png).
   - Open = navigates to the calculator page (Navigator push, no URL change).
Search behaviour: type -> section list replaced by one "Results for "<q>"  N" section, hint "Enter opens the first result"; clear (X) button; match = case-insensitive contains on calculator name (search_karl.png). Ctrl+K focuses it.
Persistence: favourites -> `flutter.favourite_calculators` (JSON list of tile titles incl. newline, e.g. "Karl Fischer\nWater Content"); recents -> `flutter.recent_calculators` (same format, most recent first, small cap).

## 2. Left icon rail (all screens on desktop)
Top: logo tile (flask icon; colour follows accent; not clickable beyond decoration - clicked, no effect).
Then: **All calculators (grid icon)** = home; separator; **8 category-jump icons** in chip order (Validation Calcs, Protocol Design, ICH shield, Dissolution drop, Assay flask, Utilities microscope, Stability clock, Physical): each scrolls/filters home to that category and highlights; icon tint = category colour when on a calculator of that category.
Bottom group (separator above):
- **Toggle calculator list** (panel icon; tooltip "Show/Hide calculator list (Ctrl+B)") - opens the 236 px sidebar (sidebar_list_open.png): header "CALCULATORS", row "All calculators", then each category as a coloured-dot heading with all its calculator names (truncated, hover highlight, click opens). Sidebar width draggable, stored `flutter.desk_sidebar_width`; open state `flutter.desk_list_open` (true/false).
- **Appearance / Palette icon** -> Appearance dialog (section 3).
- **Dark mode toggle** (moon icon; tooltip "Switch to Dark Mode"/"Switch to Light Mode"): flips between last used light and dark theme (`desk_last_light_mode_id` / `desk_last_dark_mode_id`).
- **"..." more** -> popup menu with 2 items: **Visit labquants.com** (opens https://www.labquants.com externally) and **About LabQuants** (dialog, section 4) (rail_more.png).
Narrow layout (<~700 px): same rail stays; content narrower, chip bar scrolls, Recently-used chip row appears. Bundle also contains an `AppBar` "Open navigation menu"/Drawer + "Menu" icon path (legacy mobile layout; label "Menu", header drawer with logo "Lab Quants", "Pharma Calculations Suite", "Visit Website www.labquants.com", Dark Mode switch "Switch to Light/Dark Mode", Change Theme, About LabQuants). Not reachable in the current desktop build; the rail replaced it.

## 3. Appearance dialog (theme_dialog.png)
Title "Appearance", close X, Done button. Sections:
- **Light modes** (3 cards with mini preview): Crisp Light "Neutral grey & white" (default), Cool Lab "Clinical slate", Warm Paper "Soft daylight".
- **Dark modes**: Midnight Navy "Deep navy", Soft Graphite "Matte slate", Obsidian Dark "Dark zinc".
- **Accent colour**: 17 swatches: Black (default), Ocean Teal, Royal Purple, Forest Green, Standard Blue, Crimson Red, Slate Dark, Electric Blue, Vibrant Orange, Emerald Spark, Bright Crimson, Neon Purple, Sun Yellow, Warm Cream, Soft Rose, Soft Sky Blue, Soft Peach.
- **Dashboard card design (SVG)**: Classic, Gradient Wave (default), Curved Banner, Curve Motif, Split Art Panel, Diagonal Splash, Aurora Hex.
- **Dashboard card colours**: Category Colours (default), Match Accent, Protocol Blue, Validation Teal, Stability Violet, Titration Amber, ICH Rose-Indigo.
- Footer summary line "Active: Crisp Light · Black · Gradient Wave · Category Colours".
Persistence (localStorage): `flutter.desk_mode_id` ("crisp_light" | "cool_lab" | "warm_paper" | "midnight_navy" | "soft_graphite" | "obsidian_dark"), `desk_last_light_mode_id`, `desk_last_dark_mode_id`, `desk_card_style_id`, `desk_card_palette_id`, `dashboard_theme_index` (accent index, 0 = Black). (Older code also has theme names Dark Slate/Dark Navy/Dark Charcoal and a "Choose Theme" dialog with groups "Light & White Backgrounds / Vibrant & Colorful / Soft & Pastel Backgrounds", subtitle "Tap a theme to apply accent colour & background" - legacy.)
No language switch exists (only `languagechange` listener from Flutter engine).

## 4. About LabQuants dialog (about_dialog.png)
Alert dialog "About LabQuants": "LabQuants - Pharmaceutical Calculations Suite"; "Contact Support: labquants@gmail.com"; "Disclaimer:" + text: "This application is intended for educational and informational purposes only. While every effort has been made to ensure the accuracy of the calculations, the developers are not liable for any errors or damages arising from the use of this application. Users should verify all results with standard reference methods and official guidelines before use in critical environments." Buttons: Privacy Policy, Close.

## 5. Privacy Policy page (privacy_policy.png)
Full-screen page, dark header with back arrow, "Privacy Policy", "Last updated: November 1, 2026", shield icon. Green banner: "LabQuants does NOT collect any personal data. All calculations are processed locally on your device. Only documents you choose to scan with the optional AI Scanner are sent to Google." Then 9 collapsible-looking cards (icon + heading + body): 1 Information Collection and Use; 2 Local Storage and Data Persistence (SharedPreferences prefs, AI Scanner key stored on device, PDFs generated locally); 3 Permissions (storage/photos, camera, internet); 4 Optional AI Scanner (Google Gemini) (what is sent / who receives / how Google uses / your control); 5 Third-Party Services (no analytics/ads; Google Fonts; Gemini); 6 Security; 7 Children's Privacy (<13); 8 Changes to This Privacy Policy; 9 Contact Us (support@labquants.com, www.labquants.com). Full text is in main.dart.js around offset 4254500-4261500 (extracted verbatim in the bundle strings).
There is NO Terms of Service page.

## 6. Calculator page chrome (shared by all 54; screens calc_kf_page.png, calc_assay_hplc.png) - internals out of scope
- Top bar: back arrow, **breadcrumb** "Calculators > <Category> > <Title> [star]" (star toggles favourite here too), centred search box "Search calculators  Ctrl K" (jump to another calculator).
- Page header: back arrow, H1 title, description line, right-aligned action buttons: **Example** (loads sample data; some calculators call it "Load Example Study"), **Import** (only on calculators with report import: Assay HPLC, Content Uniformity, Dissolution Profile, Related Substances, f1f2 etc.), **Clear** (reset form; "Clear / Reset All" on bigger ones), **Export PDF** (black primary button; on KF none). Tabs under header for multi-tab calculators.
- Opening a calculator pushes it onto `flutter.recent_calculators`; Example/Export show snackbars ("Calculate results first before exporting PDF.", "No data to export", "Example data loaded and calculated.", "AI settings saved.").
- Calculation is **server side**: every field change posts `POST https://api.labquants.com/v1/calc/<slug>` (JSON in, `{ok:true,result:{...}}` out; errors `{ok:false,error}`) and debounced; protocol sheets use `/v1/assay|diss|gchs|rs/design`, `/v1/protocol/...` (other agents).
- Form state is NOT persisted between visits (only recents/favourites/theme).

## 7. Import feature (import_dialog.png)  - "Import into <Calculator>"
Where: Import button in the page header of calculators that accept instrument/report data (Assay HPLC, Content Uniformity, Dissolution Profile/Media, Related Substances, Multiple Standards, Linearity etc.; button label variants "Import report / STP / photo", "Import report / photo", "Import profile (Excel, PDF or photo)").
3-step modal (880 px wide, "Step 1 of 3 · What & files"):
1. **What is in the file?** - 3-4 choice cards. Assay example: Standards (standard injections and bracketing standards), Samples (sample injections of one or more batches), STP / method (standard and sample dilutions, PDF or Word), Mixed / not sure (sorted by Sample ID e.g. Standard_01, _Assay_Sample_01). Other calculators have their own cards (Dissolution: "Release profile - Time against % released (.xlsx,.csv,PDF or Word)", "Medium, apparatus, rpm and dilutions (PDF or Word)", etc.).
2. **Add the files** - drag & drop zone "Drop reports, an STP or a spreadsheet here", button "Choose files", "PDF, Word, Excel (.xlsx / .csv) · up to 15 MB each". Privacy note: "Files are read on the LabQuants server and deleted straight away - nothing is stored...". Images (jpg/png/webp) are NOT sent to the server: message "Pictures cannot be read here. Use the PDF, Word or Excel version of this report." -> falls to optional on-device **AI Scanner** (Gemini) when the server answers kind `needs_ocr`/`unknown`.
   Footer: Cancel | **Read file** (disabled until a file is added).
3. **Reading** (progress) then **Check & fill** - preview table of what was read ("Read N files", values with Remove per row/file), button **Fill calculator (N values)**; note "Values go in only after you press Fill."; after fill a snackbar "Filled: ... · Undo" (Undo restores prior inputs) or "Nothing was filled.". "Done" closes. Drop onto page also works ("Drop to import into <name>").
API: `POST https://api.labquants.com/v1/import/read?test=<calc key e.g. assay>&hint=<standards|samples|stp|mixed>`, headers `Content-Type: application/octet-stream`, `X-File-Name: <urlencoded name>`, body = raw file bytes (max 15 MB, 60 s client timeout). Response JSON observed for an unreadable CSV: `{ "ok":true, "file":"t.csv", "sha256":"...", "test":"ASSAY", "kind":"unknown", "note":"No table of time against % released found in this file." }`. Parsed fields (client code cyE): `ok, error, kind` (injections | stp | profile | unknown | needs_ocr), `note`, `product`, `injections[]` (sample id, areas, etc.), `checks[]` ({kind, compound, printed, computed, n, status} - re-computation check of values printed in the report), `stp` (method dilution data), `profile` (time vs % released table). Server is stateless (sha256 returned).
Optional **AI Scanner settings** (inside import/scan dialogs): "AI Scanner - your API key" - "AI scanning uses Google Gemini with your own free API key. The key is stored only on this device."; field "Gemini API key" (show/hide), "Model" (default gemini-3.8-flash), link aistudio.google.com/apikey, warning about Google free-tier data use; toast "AI settings saved." Stored `flutter.custom_gemini_api_key`, `flutter.custom_gemini_model`; calls go from browser straight to Google, not to LabQuants.

## 8. PDF / report output
- Client-side generation (dart `pdf` + `printing`): file names like `Assay_Preparation_Flow.pdf`, `<X>_Protocol.pdf`. Footer "Generated by LabQuants | www.labquants.com" (variant "Generated by LabQuants - ICH Compliant Tools | www.labquants.com") and "Page n of m". Header carries "LabQuants" brand.
- **There is no PDF settings page**: no company logo upload, no company name, no signatory settings in the global UI. Only the Validation Protocol Design sheets (other agents) have document fields (companyName, version, designation, pre/post approval sign-off matrix, "Sign: ____ Date: ___" lines). Export PDF click on a calculated calculator triggers the browser print/save; no dialog in between.

## 9. Not present (checked)
Login/sign-up/account/profile, pricing/subscription, projects, history, saved calculations, library/templates, notifications, help/docs/FAQ, feedback form, language selector, terms of service, offline page. Only external link: https://www.labquants.com (marketing site, out of app).

## 10. ChemBrain coverage
| LabQuants item | ChemBrain today | Gap |
|---|---|---|
| Home hub with 54 tiles, search (Ctrl K), 8 category chips + counts, favourites star, "Open" + "What it does" | `calculators/CalculatorsHubPage.tsx` + `registry.ts` (route `/automation-support/ai-spreedsheets/calculators`): search, Ctrl+K, chips with counts, favourites (localStorage `chembrain.calculators.favourites`), What it does | Missing: **Recently used** row, **category-jump rail / left list panel** (Ctrl+B), per-category colour themed tiles, breadcrumb+search in calculator top bar, "Open calculator" in What-it-does is link only |
| Calculator page chrome (back, title, description, Example, Clear, Export PDF, Import) | `CalculatorPage.tsx` + `ui.tsx` (Example, Clear, Export PDF, back) | **Import** button + 3-step import dialog not built; breadcrumb with favourite star + jump-search missing |
| Appearance dialog (6 modes, 17 accents, card styles/colours) | none (ChemBrain has its own global theme) | Optional: card-colour palette per category only |
| Dark-mode toggle | global app theme exists | n/a |
| About / Disclaimer / Privacy | none for calculators | Small "About & disclaimer" dialog + static Privacy page (optional; ChemBrain has its own legal pages) |
| /v1/import/read report import (PDF/Word/Excel -> fills calculator) | none in calculators hub; ChemBrain has SST/STP/raw-data modules and protocol_sync agent with similar parsers (`agents/protocol_sync`, SSTPage, raw_data_sheet) | **Real gap**: backend endpoint + frontend dialog |
| AI Scanner (Gemini key per device) | ChemBrain has server-side AI keys per company (document_assistant) | Use existing server AI instead of a per-device key |
| PDF header/footer branding | ReportPreview / SimpleReportDocument | Footer "Generated by..." trivial |

## 11. Recommendation
1. Nothing else exists as a "page": LabQuants is just Home + calculator + Privacy. The remaining real work is (a) the calculators themselves, (b) the **Import** flow, (c) UX parity on the hub.
2. Build, in order: **Import dialog** (shared `ImportDialog` component + backend `POST /calculations/import/read` that reuses the existing protocol_sync/SST parsers; kinds: injections, stp, profile, unknown/needs_ocr) wired to Assay HPLC, Content Uniformity, Dissolution Profile, Related Substances first; **Recently used** (localStorage) + breadcrumb/star/search top bar on CalculatorPage; optional left list panel with Ctrl+B and category colours.
3. Skip: login/theme dialog/language (ChemBrain has its own), AI Scanner device key (use platform AI), Privacy/About pages (ChemBrain legal) - or add a 10-line About/disclaimer dialog if the user wants the LabQuants disclaimer text preserved (text above).

## Screenshots
home_1440, home_with_recent, mobile_home, rail_more, about_dialog, privacy_policy, theme_dialog, what_it_does, sidebar_list_open, sidebar_list_bottom, search_karl, after_fav, calc_kf_page, calc_assay_hplc, assay_example, import_dialog, assay_export_pdf (.png, this folder).
