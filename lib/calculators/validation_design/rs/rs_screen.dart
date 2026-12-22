import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'rs_flow_tab.dart';
import 'rs_model.dart';
import 'rs_params_grid.dart';
import 'rs_pdf.dart';
import 'rs_prep_cards.dart';
import 'rs_protocol_view.dart';
import 'rs_settings_cards.dart';
import 'rs_solutions_table.dart';
import 'rs_sop_volume_tabs.dart';
import 'rs_stocks_tab.dart';
import 'rs_widgets.dart';

/// Related Substances Validation Design (slug related-substances-validation-design).
class RsValidationScreen extends StatefulWidget {
  const RsValidationScreen({super.key});
  @override
  State<RsValidationScreen> createState() => _RsValidationScreenState();
}

class _RsValidationScreenState extends State<RsValidationScreen> {
  final RsModel m = RsModel();

  @override
  void dispose() {
    m.dispose();
    super.dispose();
  }

  void _calculate() {
    if (m.calculate()) {
      if (mounted) showToast(context, 'Design calculated: ${m.result!.solutions.length} solutions.');
    } else if (mounted) {
      showToast(context, m.error ?? 'Calculation failed.');
    }
  }

  Future<void> _pdf() async {
    if (!m.calculated) return;
    await exportPdf(context, title: rsPdfTitle(m), sections: rsPdfSections(m));
  }

  Future<void> _protocolPdf() async => exportPdf(context, title: 'Validation Protocol - ${m.f['productName']}', sections: reportToPdfSections(rsProtocolSections(m)));

  Future<void> _flowPdf() async {
    if (m.calculated) await exportPdf(context, title: 'RS Preparation Flow - ${m.f['productName']}', sections: rsFlowPdfSections(m));
  }

  void _author() => Navigator.pushNamed(context, '/c/protocol-author', arguments: {'kind': 'rs', 'request': m.toRequest()});

  void _sendToCalculator() {
    final list = [
      for (final i in m.imps) {'name': i.name, 'limitPct': double.tryParse(i.limit)}
    ];
    showToast(context, 'Sending ${list.length} impurities and limits to the Related Substances calculator.');
    Navigator.pushNamed(context, '/c/related-substances', arguments: {'impurities': list, 'apiName': m.f['apiName']});
  }

  Widget _status() {
    if (!m.calculated) return const Padding(padding: EdgeInsets.only(right: 4), child: Center(child: Chip(label: Text('Not calculated'), visualDensity: VisualDensity.compact)));
    return Padding(padding: const EdgeInsets.only(right: 4), child: Center(child: RsStatus(m.stale ? 'Out of date' : 'Up to date', amber: m.stale)));
  }

  Widget _designTab() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (m.error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: InfoBanner(m.error!, kind: BannerKind.error)),
        RsPrepCards(m),
        const SizedBox(height: 12),
        RsImpuritiesCard(m),
        const SizedBox(height: 12),
        RsParamsGrid(m),
        const SizedBox(height: 12),
        RsSettingsCards(m),
        const SizedBox(height: 12),
        RsSummaryCard(m),
        const SizedBox(height: 12),
        RsSolutionsTable(m, onCalculate: _calculate),
      ]);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: m,
        builder: (context, _) {
          final r = m.result;
          final tabs = ['Design', if (r == null) 'Impurity stocks' else 'Impurity stocks (${r.updatedImpurityStocks.length})', if (r == null) 'Bench SOP' else 'Bench SOP (${r.solutions.length})', 'Volume check', 'Flow chart'];
          final body = switch (m.tab) {
            0 => _designTab(),
            1 => RsStocksTab(m, onCalculate: _calculate),
            2 => RsSopTab(m, onCalculate: _calculate, onSend: _sendToCalculator),
            3 => RsVolumeTab(m, onCalculate: _calculate),
            _ => RsFlowTab(m, onCalculate: _calculate, onPrint: _flowPdf),
          };
          return CalcScaffold(
            title: 'RS Validation Design',
            description: '${m.f['productName']} | Related substances by HPLC | ICH Q2(R2)',
            onExample: () {
              m.loadExample();
              showToast(context, 'Loaded Paracetamol tablets example. Check Parameters and Approach, then press Calculate.');
            },
            onClear: m.clear,
            extraActions: [
              _status(),
              PopupMenuButton<String>(
                key: const ValueKey('rs-export'),
                tooltip: 'Export',
                onSelected: (v) {
                  switch (v) {
                    case 'pdf':
                      _pdf();
                    case 'protocol':
                      showRsProtocol(context, m, _protocolPdf);
                    case 'author':
                      _author();
                    case 'send':
                      _sendToCalculator();
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'pdf', enabled: m.calculated, child: const Text('PDF report')),
                  PopupMenuItem(value: 'protocol', enabled: m.calculated, child: const Text('Validation protocol')),
                  const PopupMenuItem(value: 'author', child: Text('ICH Q2(R2) Protocol & SOP Author')),
                  const PopupMenuItem(value: 'send', child: Text('Send impurities to RS Calculator')),
                ],
                child: IgnorePointer(child: OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.ios_share, size: 16), label: const Text('Export'))),
              ),
              FilledButton.icon(key: const ValueKey('rs-calc'), onPressed: _calculate, icon: const Icon(Icons.calculate_outlined, size: 16), label: Text(m.calculated ? 'Recalculate' : 'Calculate')),
            ],
            tabs: TabsBar(tabs: tabs, index: m.tab, onChanged: m.setTab),
            body: body,
          );
        },
      );
}
