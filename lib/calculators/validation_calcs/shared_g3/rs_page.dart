/// The page every related-substances validation screen is built from: it owns the [RsWire] state, recalculates
/// with the engine on every edit and wires Example / Import / Clear / Export PDF around the screen's own cards.
library;

import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'rs_results.dart';
import 'rs_wire.dart';

class RsPage extends StatefulWidget {
  const RsPage({
    super.key,
    required this.title,
    required this.description,
    required this.example,
    required this.keep,
    required this.compute,
    required this.inputs,
    required this.results,
    required this.pdf,
    this.importsStandards = false,
  });

  final String title;
  final String description;

  /// A fresh example request.
  final Json Function() example;

  /// Settings (limits, decimals ...) that Clear leaves in place.
  final List<String> keep;
  final R Function(Json request) compute;

  /// The input cards (left / top).
  final List<Widget> Function(RsWire wire) inputs;

  /// The result cards (right / below); also shows the engine's error text.
  final List<Widget> Function(RsWire wire, R r) results;

  /// The report sections, asked for only when the calculation succeeded.
  final List<PdfSection> Function(RsWire wire, R r) pdf;

  /// Offers the Import button that fills "Standard injections" from instrument files.
  final bool importsStandards;

  @override
  State<RsPage> createState() => _RsPageState();
}

class _RsPageState extends State<RsPage> {
  late final RsWire wire = RsWire(widget.example, widget.keep)..addListener(_changed);

  void _changed() => setState(() {});

  @override
  void dispose() {
    wire.removeListener(_changed);
    wire.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    final res = await showImportDialog(
      context,
      calculatorName: widget.title,
      choices: const [ImportChoice('standards', 'Standards', 'Standard injections (peak areas) of the run.')],
    );
    if (res == null || !mounted) return;
    final areas = [
      for (final i in res.standards)
        if (i.area != null) _areaText(i.area!),
    ].take(12).toList();
    if (areas.isEmpty) {
      showToast(context, 'No standard injections found in the file.');
      return;
    }
    final prev = List<dynamic>.of(wire.get('stdAreas') as List);
    wire.replaceRows('stdAreas', [...areas, if (areas.length < prev.length) ...List.filled(prev.length - areas.length, '')]);
    showToast(context, 'Filled ${areas.length} standard injections', actionLabel: 'Undo', onAction: () => wire.replaceRows('stdAreas', prev));
  }

  static String _areaText(double a) => a == a.roundToDouble() ? a.toInt().toString() : a.toString();

  Future<void> _export(R r) async {
    if (r['ok'] != true) {
      showToast(context, 'Complete the inputs first: ${r['error'] ?? 'nothing to report yet.'}');
      return;
    }
    await exportPdf(context, title: widget.title, sections: widget.pdf(wire, r));
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.compute(wire.v);
    return WireScope(
      wire: wire,
      child: CalcScaffold(
        title: widget.title,
        description: widget.description,
        onExample: () {
          wire.example();
          showToast(context, 'Example data loaded and calculated.');
        },
        onImport: widget.importsStandards ? _import : null,
        importLabel: 'Import standards',
        onClear: wire.clear,
        onExportPdf: () => _export(r),
        body: _Stack(widget.inputs(wire)),
        result: _Stack(widget.results(wire, r)),
      ),
    );
  }
}

class _Stack extends StatelessWidget {
  const _Stack(this.children);
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 16), children[i]],
      ]);
}
