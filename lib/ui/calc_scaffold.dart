import 'package:flutter/material.dart';

/// Page chrome shared by all calculators: back arrow, H1 title, description line, the action buttons
/// (Example, Import, Clear, Export PDF - always in this order; a button is hidden when its callback is null),
/// optional [tabs] under the header, the [body], and an optional [result] area.
///
/// On wide layouts (>= 1000 px) [result] sits in a 380 px column to the right of [body]; otherwise it is stacked below.
class CalcScaffold extends StatelessWidget {
  const CalcScaffold({
    super.key,
    required this.title,
    this.description,
    this.onExample,
    this.onImport,
    this.onClear,
    this.onExportPdf,
    this.importLabel = 'Import',
    this.clearLabel = 'Clear',
    this.extraActions = const [],
    this.tabs,
    required this.body,
    this.result,
  });

  final String title;
  final String? description;
  final VoidCallback? onExample;
  final VoidCallback? onImport;
  final VoidCallback? onClear;
  final VoidCallback? onExportPdf;
  final String importLabel;
  final String clearLabel;

  /// Extra header widgets placed before the standard buttons.
  final List<Widget> extraActions;

  /// Typically a `TabsBar`.
  final Widget? tabs;
  final Widget body;
  final Widget? result;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final buttons = <Widget>[
      ...extraActions,
      if (onExample != null) OutlinedButton.icon(onPressed: onExample, icon: const Icon(Icons.auto_fix_high, size: 16), label: const Text('Example')),
      if (onImport != null) OutlinedButton.icon(onPressed: onImport, icon: const Icon(Icons.upload_file_outlined, size: 16), label: Text(importLabel)),
      if (onClear != null) OutlinedButton.icon(onPressed: onClear, icon: const Icon(Icons.restart_alt, size: 16), label: Text(clearLabel)),
      if (onExportPdf != null)
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF111111), foregroundColor: Colors.white),
          onPressed: onExportPdf,
          icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
          label: const Text('Export PDF'),
        ),
    ];
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 1000;
      final side = result != null && wide;
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(c.maxWidth < 600 ? 14 : 28, 22, c.maxWidth < 600 ? 14 : 28, 40),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.start,
            spacing: 16,
            runSpacing: 12,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                  if (description != null) ...[
                    const SizedBox(height: 4),
                    Text(description!, style: TextStyle(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.65))),
                  ],
                ]),
              ),
              if (buttons.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: buttons),
            ],
          ),
          if (tabs != null) ...[const SizedBox(height: 18), tabs!],
          const SizedBox(height: 18),
          if (side)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: body),
              const SizedBox(width: 20),
              SizedBox(width: 380, child: result),
            ])
          else ...[
            body,
            if (result != null) ...[const SizedBox(height: 20), result!],
          ],
        ]),
      );
    });
  }
}
