import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'gchs_flow_tab.dart';
import 'gchs_glass_tab.dart';
import 'gchs_model.dart';
import 'gchs_params_tab.dart';
import 'gchs_pdf.dart';
import 'gchs_prep_tab.dart';
import 'gchs_protocol_view.dart';
import 'gchs_solutions_tab.dart';
import 'gchs_sop_tab.dart';

const _tabs = ['Preparations', 'Parameters', 'Glassware', 'Designed solutions', 'Bench SOP', 'Preparation flow'];

/// Residual solvents GC-HS validation design (slug residual-solvents-gc-hs-validation-design).
class GchsValidationScreen extends StatefulWidget {
  const GchsValidationScreen({super.key});
  @override
  State<GchsValidationScreen> createState() => _GchsValidationScreenState();
}

class _GchsValidationScreenState extends State<GchsValidationScreen> {
  final GchsModel m = GchsModel();

  @override
  void dispose() {
    m.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    if (!m.calculated && !m.calculate()) {
      showToast(context, m.error ?? 'Calculation failed.');
      return;
    }
    await exportPdf(context, title: gchsPdfTitle(m), sections: gchsPdfSections(m));
  }

  void _author() {
    try {
      m.protocol();
    } catch (_) {
      showToast(context, 'The protocol could not be written.');
      return;
    }
    Navigator.pushNamed(context, '/c/protocol-author', arguments: {'kind': 'gchs', 'request': m.toRequest()});
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: m,
        builder: (context, _) => CalcScaffold(
          title: 'GC-HS validation',
          description: 'Residual solvents | ICH Q2(R2) and Q3C',
          onExample: () {
            m.loadExample();
            showToast(context, m.calculated ? 'Example data loaded and calculated.' : 'Example loaded. Check Parameters and Glassware, then press Calculate.');
          },
          onClear: m.clear,
          onExportPdf: _export,
          extraActions: [
            OutlinedButton.icon(
                key: const ValueKey('gchs-view-protocol'),
                onPressed: () => showGchsProtocol(context, m),
                icon: const Icon(Icons.article_outlined, size: 16),
                label: const Text('View protocol')),
            PopupMenuButton<String>(
              key: const ValueKey('gchs-more'),
              tooltip: 'More',
              onSelected: (v) {
                switch (v) {
                  case 'author':
                    _author();
                  case 'example':
                    m.loadExample();
                  case 'flow':
                    m.setTab(5);
                  case 'clear':
                    m.clear();
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'author', child: Text('Author ICH Q2(R2) protocol')),
                PopupMenuItem(value: 'example', child: Text('Load example data')),
                PopupMenuItem(value: 'flow', child: Text('Preparation flow')),
                PopupMenuItem(value: 'clear', child: Text('Clear form')),
              ],
              child: const Padding(padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: Row(mainAxisSize: MainAxisSize.min, children: [Text('More'), Icon(Icons.arrow_drop_down)])),
            ),
          ],
          tabs: TabsBar(tabs: _tabs, index: m.tab, onChanged: m.setTab),
          body: switch (m.tab) {
            0 => GchsPrepTab(model: m),
            1 => GchsParamsTab(model: m),
            2 => GchsGlassTab(model: m),
            3 => GchsSolutionsTab(model: m),
            4 => GchsSopTab(model: m),
            _ => GchsFlowTab(model: m),
          },
        ),
      );
}
