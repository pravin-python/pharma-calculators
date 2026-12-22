import 'package:flutter/material.dart';

import '../../../engines/design/js_compat.dart';
import '../../../engines/design/rs_design_solver.dart';

/// Number text used across the RS tabs.
String f1(num? v) => v == null || !v.isFinite ? '-' : jsToFixed(v, 1);
String f2(num? v) => v == null || !v.isFinite ? '-' : jsToFixed(v, 2);
String f3(num? v) => v == null || !v.isFinite ? '-' : jsToFixed(v, 3);
String f4(num? v) => v == null || !v.isFinite ? '-' : jsToFixed(v, 4);
String nm(num? v) => v == null || !v.isFinite ? '-' : jsNum(v);

/// Study group of a designed solution: stock | loq | lin | acc | spec | prec.
String rsGroup(RsSolution s) => switch (s.role) {
      'loqStock' || 'lodStock' || 'apiInter' || 'linStock' || 'mixStock' => 'stock',
      'loqSol' || 'lodSol' => 'loq',
      'linLevel' => 'lin',
      'recLevel' => 'acc',
      'indivSol' || 'specSpike' => 'spec',
      _ => 'prec',
    };

const Map<String, String> rsGroupLabel = {
  'stock': 'Stocks',
  'loq': 'LOQ / LOD',
  'lin': 'Linearity',
  'acc': 'Accuracy',
  'spec': 'Specificity',
  'prec': 'Precision',
};

const Map<String, Color> rsGroupColor = {
  'stock': Color(0xFF616161),
  'loq': Color(0xFF00838F),
  'lin': Color(0xFF1565C0),
  'acc': Color(0xFF2E7D32),
  'spec': Color(0xFF6A1B9A),
  'prec': Color(0xFFEF6C00),
};

/// Table filter pills (id, label); flow chart merges Specificity into "Precision & Spikes".
const List<(String, String)> rsTableFilters = [('all', 'All'), ('stock', 'Stocks'), ('loq', 'LOQ / LOD'), ('lin', 'Linearity'), ('acc', 'Accuracy'), ('spec', 'Specificity'), ('prec', 'Precision')];
const List<(String, String)> rsFlowFilters = [('all', 'All'), ('stock', 'Stocks'), ('loq', 'LOQ / LOD'), ('lin', 'Linearity'), ('acc', 'Accuracy'), ('prec', 'Precision & Spikes')];

bool rsFlowMatches(String filter, String group) => filter == 'all' || filter == group || (filter == 'prec' && group == 'spec');

/// Resolved view of a design for display: names of materials and analytes.
class RsView {
  RsView(this.req, this.res) {
    for (final s in res.solutions) {
      byId[s.id] = s;
    }
  }
  final RsRequest req;
  final RsResult res;
  final Map<String, RsSolution> byId = {};

  String impName(String id) {
    for (final i in req.impurities) {
      if (i.id == id) return i.name;
    }
    return id;
  }

  String analyteName(String a) => a == rsApiAnalyte ? (req.apiName.isNotEmpty ? req.apiName : 'API') : impName(a);

  /// Stock code ('IMP-1', 'STD', ...) of a raw material id.
  String codeOf(String id) {
    if (id == rsRawApi) return 'STD';
    if (id == rsRawStd) return 'STD-W';
    if (id == rsRawApiSep) return 'API-1';
    if (id.startsWith('RAW_STOCK_')) {
      final idx = req.impurities.indexWhere((i) => i.id == id.substring(10));
      return idx < 0 ? 'IMP' : 'IMP-${idx + 1}';
    }
    return byId[id]?.code ?? id;
  }

  String parentName(String id) {
    if (id == rsRawApi) return '${req.apiName.isEmpty ? 'API' : req.apiName} Standard Stock';
    if (id == rsRawStd) return 'Working Standard Solution';
    if (id == rsRawApiSep) return '${req.apiName.isEmpty ? 'API' : req.apiName} Stock (API-1)';
    if (id.startsWith('RAW_STOCK_')) return '${impName(id.substring(10))} Stock';
    return byId[id]?.name ?? id;
  }

  /// "Prepared from" text: "[IMP-1] 4-Aminophenol Stock 6.0 mL".
  String preparedFrom(RsSolution s) => s.components.map((c) => '${f1(c.volume)} mL ${codeOf(c.parentId)}').join(' + ');

  /// Dependency depth: raw stocks 1, a solution = 1 + deepest parent.
  late final Map<String, int> depth = _depths();
  Map<String, int> _depths() {
    final d = <String, int>{};
    int of(String id) {
      if (d.containsKey(id)) return d[id]!;
      final s = byId[id];
      if (s == null) return d[id] = 1;
      var m = 1;
      for (final c in s.components) {
        final x = of(c.parentId);
        if (x > m) m = x;
      }
      return d[id] = m + 1;
    }

    for (final s in res.solutions) {
      of(s.id);
    }
    return d;
  }

  double uOf(RsSolution s) => solutionU(res, s.id);
  RsBench? benchOf(RsSolution s) {
    for (final b in res.benchInstructions) {
      if (b.code == s.code && b.solutionName == s.name) return b;
    }
    return null;
  }

  /// Analyte rows of a solution: (analyte name, ug/mL, % of test, target %, U % (k=2), within tolerance).
  List<List<String>> resulting(RsSolution s) {
    final conc = res.resolvedConcentrations[s.id] ?? {};
    final unc = res.uncertainties[s.id] ?? {};
    final ct = testConc(req);
    final tol = (s.role == 'loqSol' || s.role == 'lodSol') ? req.glassware.tolLoqPct : req.glassware.tolLevelPct;
    final rows = <List<String>>[];
    for (final e in conc.entries) {
      if (!(e.value > 0)) continue;
      final t = s.targets[e.key];
      var status = '-';
      if (t != null && t > 0) {
        final want = (t / 100) * ct;
        final dev = want > 0 ? ((e.value - want) / want) * 100 : 0;
        status = dev.abs() <= tol + 1e-6 ? 'OK' : 'Off target';
      }
      rows.add([analyteName(e.key), f3(e.value), ct > 0 ? f3(e.value / ct * 100) : '-', t == null ? '-' : nm(t), unc[e.key] == null ? '-' : '+/-${f2(2 * unc[e.key]! * 100)}', status]);
    }
    return rows;
  }

  bool solutionOk(RsSolution s) => resulting(s).every((r) => r[5] != 'Off target') && uOf(s) <= req.glassware.maxUPct + 1e-9;

  List<RsSolution> filtered(String group, String text) {
    final t = text.trim().toLowerCase();
    return [
      for (final s in res.solutions)
        if ((group == 'all' || rsGroup(s) == group) && (t.isEmpty || s.code.toLowerCase().contains(t) || s.name.toLowerCase().contains(t))) s
    ];
  }
}
