// Assay validation design sheet (slug assay-validation-design): Preparations / Parameters / Glassware /
// Designed solutions / Bench SOP, with View protocol, More menu and Export PDF.
import 'package:flutter/material.dart';

import '../../../engines/protocol/protocol_build.dart';
import '../../../ui/ui.dart';
import '../common/ad_protocol.dart';
import '../common/ad_pdf.dart';
import '../common/ad_widgets.dart';
import 'assay_model.dart';
import 'assay_params_tab.dart';
import 'assay_prep_tab.dart';
import 'assay_results.dart';
import 'assay_text.dart';

class AssayValidationDesignScreen extends StatefulWidget {
  const AssayValidationDesignScreen({super.key, this.persist = true});

  /// Keep the last form in shared_preferences.
  final bool persist;

  @override
  State<AssayValidationDesignScreen> createState() => _AssayValidationDesignScreenState();
}

class _AssayValidationDesignScreenState extends State<AssayValidationDesignScreen> {
  late final AssayDesignModel m = AssayDesignModel(store: widget.persist ? const FormStore('pharma_calculators.assay_design.v1') : null);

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
    final ok = m.calculate();
    if (ok) {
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
    final secs = protocolReportSections(proto.doc, proto.solutions);
    await showProtocolDialog(context, title: 'Protocol', subtitle: m.calcReq!['productName'] as String, sections: secs, onExport: _exportPdf);
  }

  Future<void> _exportPdf() async {
    if (!_ensure()) return;
    final name = (m.calcReq!['productName'] as String).replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    await exportDesignPdf(context, title: 'Assay Validation $name', sections: assayPdfSections(m));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: m, builder: (context, _) => _page(context));

  Widget _page(BuildContext context) {
    final inputTab = m.tab == AssayTab.prep || m.tab == AssayTab.params || m.tab == AssayTab.glass;
    final val = m.list('strengths').where((s) => s['id'] == m.f['valId']);
    final body = switch (m.tab) {
      AssayTab.prep => AssayPrepTab(m),
      AssayTab.params => AssayParamsTab(m),
      AssayTab.glass => AssayGlassTab(m),
      AssayTab.sol => AssaySolutionsTab(m),
      AssayTab.bench => AssayBenchTab(m),
    };
    return CalcScaffold(
      title: 'Assay validation',
      description: 'Design · ICH Q2(R2) multi-active',
      onExample: () {
        m.loadExample();
        showToast(context, m.api ? 'Loaded Paracetamol API assay example. Check Parameters and Glassware, then press Calculate.' : 'Loaded Losartan + Hydrochlorothiazide assay example. Check Parameters and Glassware, then press Calculate.');
      },
      onClear: () {
        m.clear();
        showToast(context, 'Cleared.');
      },
      onExportPdf: _exportPdf,
      extraActions: [
        OutlinedButton.icon(onPressed: _viewProtocol, icon: const Icon(Icons.description_outlined, size: 16), label: const Text('View protocol')),
        PopupMenuButton<String>(
          tooltip: 'More actions',
          onSelected: (v) {
            switch (v) {
              case 'ex-f':
                m.loadExample(asApi: false);
                showToast(context, 'Loaded Losartan + Hydrochlorothiazide assay example. Check Parameters and Glassware, then press Calculate.');
              case 'ex-a':
                m.loadExample(asApi: true);
                showToast(context, 'Loaded Paracetamol API assay example. Check Parameters and Glassware, then press Calculate.');
              case 'flow':
                m.openFlow();
              case 'reset':
                m.clear();
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'ex-f', child: Text('Load example (formulation)')),
            const PopupMenuItem(value: 'ex-a', child: Text('Load example (API)')),
            PopupMenuItem(value: 'flow', enabled: m.calculated, child: const Text('Preparation flow')),
            const PopupMenuItem(value: 'reset', child: Text('Clear / reset all')),
          ],
          child: const IgnorePointer(child: OutlinedButton(onPressed: null, child: Row(mainAxisSize: MainAxisSize.min, children: [Text('More'), Icon(Icons.arrow_drop_down, size: 18)]))),
        ),
      ],
      tabs: TabsBar(tabs: assayTabLabels, index: m.tab.index, onChanged: (i) => m.setTab(AssayTab.values[i])),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (m.errors.isNotEmpty) ...[InfoBanner('Please complete:\n${m.errors.map((e) => '- $e').join('\n')}', kind: BannerKind.error), const SizedBox(height: 12)],
        if (m.error != null) ...[InfoBanner(m.error!, kind: BannerKind.error), const SizedBox(height: 12)],
        if (m.stale && !inputTab) ...[const InfoBanner('Inputs changed since the last calculation. Press Calculate to refresh these results.', kind: BannerKind.warning), const SizedBox(height: 12)],
        body,
        const SizedBox(height: 16),
        CalcBar(
          summary: '${m.list('actives').length} active${m.list('actives').length == 1 ? '' : 's'}${m.api ? '' : ' · ${m.list('strengths').length} strength${m.list('strengths').length == 1 ? '' : 's'}'}',
          sub: m.calculated ? '${m.result!.solutions.length} solutions designed${m.stale ? ' (inputs changed)' : ''}' : (m.api || val.isEmpty ? 'Not calculated yet' : 'Target: ${val.first['name']}'),
          calculated: m.calculated,
          onCalculate: _calculate,
        ),
      ]),
    );
  }
}
