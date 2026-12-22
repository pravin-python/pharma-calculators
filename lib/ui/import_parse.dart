import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';

/// One injection read from an instrument report / spreadsheet. [role] is 'standard', 'sample' or 'blank'
/// (guessed from the name; the user can change it in the Check & fill step).
class ImportInjection {
  ImportInjection({required this.name, this.area, this.rt, this.height, this.role = 'sample'});
  String name;
  double? area;
  double? rt;
  double? height;
  String role;
}

/// A re-computation check of a value printed in a report (kept for server parity; client parsing leaves it empty).
class ImportCheck {
  const ImportCheck({required this.kind, this.compound, this.printed, this.computed, this.n, this.status = 'ok'});
  final String kind;
  final String? compound;
  final double? printed;
  final double? computed;
  final int? n;
  final String status;
}

/// What the Import dialog hands back to a calculator.
/// [kind]: 'injections' | 'profile' | 'stp' | 'unknown' | 'needs_ocr' | 'unsupported'.
class ImportResult {
  const ImportResult({required this.kind, this.injections = const [], this.checks = const [], this.note = ''});
  final String kind;
  final List<ImportInjection> injections;
  final List<ImportCheck> checks;
  final String note;

  List<ImportInjection> get standards => [for (final i in injections) if (i.role == 'standard') i];
  List<ImportInjection> get samples => [for (final i in injections) if (i.role == 'sample') i];
}

/// 'standard' / 'blank' / 'sample' guessed from an injection name ("Std_01", "Standard 2", "Blank", "Sample_3").
String guessRole(String name) {
  final n = name.toLowerCase();
  if (RegExp(r'blank|placebo|diluent').hasMatch(n)) return 'blank';
  if (RegExp(r'(^|[^a-z])(std|standard|ref|reference|working)').hasMatch(n)) return 'standard';
  return 'sample';
}

/// Splits CSV/TSV/semicolon text into rows (quote aware). The delimiter is auto-detected.
List<List<String>> splitDelimited(String text) {
  final lines = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n').where((l) => l.trim().isNotEmpty).toList();
  if (lines.isEmpty) return [];
  final probe = lines.take(10).join('\n');
  var delim = ',';
  var best = -1;
  for (final d in ['\t', ';', ',', '|']) {
    final n = d.allMatches(probe).length;
    if (n > best) {
      best = n;
      delim = d;
    }
  }
  List<String> parseLine(String line) {
    final out = <String>[];
    final b = StringBuffer();
    var q = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (q) {
        if (ch == '"') {
          if (i + 1 < line.length && line[i + 1] == '"') {
            b.write('"');
            i++;
          } else {
            q = false;
          }
        } else {
          b.write(ch);
        }
      } else if (ch == '"') {
        q = true;
      } else if (ch == delim) {
        out.add(b.toString().trim());
        b.clear();
      } else {
        b.write(ch);
      }
    }
    out.add(b.toString().trim());
    return out;
  }

  return [for (final l in lines) parseLine(l)];
}

double? _num(String s) {
  final t = s.replaceAll(RegExp(r'[\s]'), '').replaceAll(',', s.contains('.') ? '' : '.');
  if (t.isEmpty) return null;
  final v = double.tryParse(t);
  return v != null && v.isFinite ? v : null;
}

int _col(List<String> header, List<String> exact, List<String> contains) {
  final h = [for (final x in header) x.toLowerCase().trim()];
  for (final e in exact) {
    final i = h.indexOf(e);
    if (i >= 0) return i;
  }
  for (final c in contains) {
    final i = h.indexWhere((x) => x.contains(c));
    if (i >= 0) return i;
  }
  return -1;
}

/// Turns a table (rows of strings) into injections. Looks for a header row (within the first 30 rows) holding a name
/// column (Sample Name / Name / Sample ID) and an area column (Peak Area / Area); also RT/Retention Time, Height, Inj.
ImportResult parseInjectionTable(List<List<String>> rows) {
  for (var r = 0; r < rows.length && r < 30; r++) {
    final h = rows[r];
    final area = _col(h, ['area', 'peak area'], ['area']);
    if (area < 0) continue;
    var name = _col(h, ['sample name', 'name', 'sample id', 'sample', 'vial'], ['sample name', 'sample id', 'name', 'sample']);
    if (name == area) name = -1;
    final rt = _col(h, ['rt', 'retention time', 'ret. time'], ['retention', 'ret time', 'ret. time', 'rt ']);
    final ht = _col(h, ['height', 'peak height'], ['height']);
    final inj = _col(h, ['inj', 'injection', 'inj.', 'inj #'], ['inj']);
    final out = <ImportInjection>[];
    for (var i = r + 1; i < rows.length; i++) {
      final row = rows[i];
      String at(int c) => c >= 0 && c < row.length ? row[c] : '';
      final a = _num(at(area));
      if (a == null) continue;
      var nm = at(name).trim();
      if (nm.isEmpty) nm = inj >= 0 && at(inj).isNotEmpty ? 'Inj ${at(inj)}' : 'Injection ${out.length + 1}';
      out.add(ImportInjection(name: nm, area: a, rt: _num(at(rt)), height: _num(at(ht)), role: guessRole(nm)));
    }
    if (out.isNotEmpty) {
      return ImportResult(kind: 'injections', injections: out, note: 'Read ${out.length} injections.');
    }
  }
  return const ImportResult(kind: 'unknown', note: 'No table with a Peak Area column was found in this file.');
}

/// Parses an uploaded file on the device. csv/tsv/txt via [splitDelimited], xlsx via the `excel` package (all sheets,
/// first one with a usable table wins); PDF / Word / images are reported as unsupported (they need the server / OCR).
ImportResult parseImportFile(String fileName, Uint8List bytes) {
  final ext = fileName.toLowerCase().split('.').last;
  try {
    switch (ext) {
      case 'csv':
      case 'tsv':
      case 'txt':
        return parseInjectionTable(splitDelimited(utf8.decode(bytes, allowMalformed: true)));
      case 'xlsx':
        final book = Excel.decodeBytes(bytes);
        for (final sheet in book.tables.values) {
          final rows = [
            for (final r in sheet.rows)
              [
                for (final c in r)
                  switch (c?.value) {
                    null => '',
                    TextCellValue(:final value) => value.text ?? '',
                    final v => v.toString(),
                  },
              ],
          ];
          final res = parseInjectionTable(rows);
          if (res.kind == 'injections') return res;
        }
        return const ImportResult(kind: 'unknown', note: 'No table with a Peak Area column was found in this workbook.');
      case 'pdf':
      case 'doc':
      case 'docx':
        return const ImportResult(kind: 'unsupported', note: 'Text PDFs and Word files need the LabQuants server to be read. Use the Excel or CSV export of the report instead.');
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'webp':
        return const ImportResult(kind: 'needs_ocr', note: 'Pictures cannot be read here. Use the PDF, Word or Excel version of this report.');
      default:
        return ImportResult(kind: 'unsupported', note: 'Unsupported file type .$ext (use .csv, .xlsx or .txt).');
    }
  } catch (e) {
    return ImportResult(kind: 'unknown', note: 'Could not read this file: $e');
  }
}
