/// The shared UI kit. Every calculator screen imports just this file:
///
///   import '../../ui/ui.dart';
///
/// CalcScaffold (page chrome) | CardBox, Section | LabeledField, NumField, DropdownField, SwitchField |
/// TabsBar | ResultTable, KeyValueList (KV), StatTile, VerdictChip | DataGrid (GridColumn) | showToast, InfoBanner |
/// exportPdf (PdfSection) | showImportDialog (ImportResult).
library;

export 'calc_scaffold.dart';
export 'cards.dart';
export 'data_grid.dart';
export 'feedback.dart';
export 'fields.dart';
export 'import_dialog.dart';
export 'import_parse.dart';
export 'pdf_export.dart';
export 'results.dart';
export 'tabs_bar.dart';
