// Dissolution validation design sheet (slug dissolution-validation-design): Preparations / Parameters /
// Glassware / Designed solutions / Preparation flow, with View protocol, More menu and Export PDF.
import 'package:flutter/material.dart';

import '../../../engines/protocol/protocol_build.dart';
import '../../../ui/ui.dart';
import '../common/ad_protocol.dart';
import '../common/ad_pdf.dart';
import '../common/ad_widgets.dart';
import 'diss_model.dart';
import 'diss_params_tab.dart';
import 'diss_prep_tab.dart';
import 'diss_results.dart';
import 'diss_text.dart';

class DissolutionValidationDesignScreen extends StatefulWidget {
  const DissolutionValidationDesignScreen({super.key, this.persist = true});

  /// Keep the last form in shared_preferences.
  final bool persist;

  @override
  State<DissolutionValidationDesignScreen> createState() => _DissolutionValidationDesignScreenState();
}

class _DissolutionValidationDesignScreenState extends State<DissolutionValidationDesignScreen> {
  late final DissDesignModel m = DissDesignModel(store: widget.persist ? const FormStore('pharma_calculators.diss_design.v1') : null);

  @override
  void initState() {
    super.initState();
    m.restore();
  }

  @override
  void dispose() {
    m.dispose();
    super.dispose();
  }

  void _calculate() {
    if (m.calculate()) {
      showToast(context, '${m.result!.solutions.length} solutions designed.');
    } else if (m.error != null) {
      showToast(context, m.error!);
    }
  }

  bool _ensure() => m.calculated || m.calculate();

  Future<void> _viewProtocol() async {
    if (!_ensure()) return;
    final proto = m.protocol;
    if (proto == null) {
      showToast(context, 'The protocol text could not be built.');
      return;
    }
    await showProtocolDialog(context, title: 'Protocol', subtitle: m.calcReq!['productName'] as String, sections: protocolReportSections(proto.doc, proto.solutions), onExport: _exportPdf);
  }

  Future<void> _exportPdf([List<String> groups = const []]) async {
    if (!_ensure()) return;
    final name = (m.calcReq!['productName'] as String).replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    await exportDesignPdf(context, title: groups.isEmpty ? 'Dissolution Validation $name' : 'Dissolution Preparation Flow', sections: dissPdfSections(m, groups: groups));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: m, builder: (context, _) => _page(context));

  Widget _page(BuildContext context) {
    final inputTab = m.tab == DissTab.prep || m.tab == DissTab.params || m.tab == DissTab.glass;
    final val = m.list('strengths').where((s) => s['id'] == m.f['valId']);
    final body = switch (m.tab) {
      DissTab.prep => DissPrepTab(m),
      DissTab.params => DissParamsTab(m),
      DissTab.glass => DissGlassTab(m),
      DissTab.sol => DissSolutionsTab(m),
      DissTab.flow => DissFlowTab(m, onPrint: (g) => _exportPdf(g.isEmpty ? const ['sst', 'spec', 'lin', 'mp', 'ip', 'acc', 'range', 'rob', 'filt', 'stab'] : g)),
    };
    final na = m.list('actives').length, ns = m.list('strengths').length;
    return CalcScaffold(
      title: 'Dissolution validation',
      description: 'Design · ICH Q2(R2) and USP <711>',
      onExample: () {
        m.loadExample();
        showToast(context, 'Example study loaded. Check Parameters and Glassware, then press Calculate.');
      },
      onClear: () {
        m.clear();
        showToast(context, 'Form cleared.');
      },
      onExportPdf: () => _exportPdf(),
      extraActions: [
        OutlinedButton.icon(onPressed: _viewProtocol, icon: const Icon(Icons.description_outlined, size: 16), label: const Text('View protocol')),
        PopupMenuButton<String>(
          tooltip: 'More actions',
          onSelected: (v) {
            switch (v) {
              case 'ex':
                m.loadExample();
                showToast(context, 'Example study loaded. Check Parameters and Glassware, then press Calculate.');
              case 'flow':
                m.setTab(DissTab.flow);
              case 'clear':
                m.clear();
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'ex', child: Text('Load example study')),
            PopupMenuItem(value: 'flow', enabled: m.calculated, child: const Text('Preparation flow')),
            const PopupMenuItem(value: 'clear', child: Text('Clear form')),
          ],
          child: const IgnorePointer(child: OutlinedButton(onPressed: null, child: Row(mainAxisSize: MainAxisSize.min, children: [Text('More'), Icon(Icons.arrow_drop_down, size: 18)]))),
        ),
      ],
      tabs: TabsBar(tabs: dissTabLabels, index: m.tab.index, onChanged: (i) => m.setTab(DissTab.values[i])),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (m.errors.isNotEmpty) ...[InfoBanner('Please complete:\n${m.errors.map((e) => '- $e').join('\n')}', kind: BannerKind.error), const SizedBox(height: 12)],
        if (m.error != null) ...[InfoBanner(m.error!, kind: BannerKind.error), const SizedBox(height: 12)],
        body,
        if (inputTab || !m.calculated) ...[
          const SizedBox(height: 16),
          CalcBar(
            summary: '$na active${na == 1 ? '' : 's'} · $ns strength${ns == 1 ? '' : 's'}',
            sub: 'Validation strength: ${val.isEmpty || sv(val.first, 'name').isEmpty ? '-' : val.first['name']}',
            calculated: m.calculated,
            onCalculate: _calculate,
          ),
        ],
      ]),
    );
  }
}
