import 'package:flutter/material.dart';

import '../calculators/registry.dart';
import 'about_pages.dart';
import 'home_page.dart';
import 'settings.dart';
import 'shell.dart';

ThemeData buildTheme(AppSettings s) {
  final m = s.mode;
  final accent = s.accent;
  final base = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: m.dark ? Brightness.dark : Brightness.light,
  );
  final onAccent = ThemeData.estimateBrightnessForColor(accent) == Brightness.dark ? Colors.white : Colors.black;
  final scheme = base.copyWith(
    primary: accent,
    onPrimary: onAccent,
    surface: m.surface,
    onSurface: m.dark ? const Color(0xFFE8E8EA) : const Color(0xFF1A1A1A),
    outlineVariant: m.dark ? const Color(0xFF3A3F47) : const Color(0xFFE2E2E2),
    surfaceContainerHighest: m.dark ? const Color(0xFF2E343C) : const Color(0xFFEDEDED),
  );
  final radius = BorderRadius.circular(10);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: m.bg,
    canvasColor: m.surface,
    dividerColor: scheme.outlineVariant,
    cardTheme: CardThemeData(
      color: m.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: scheme.outlineVariant)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: m.dark ? m.bg : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.outlineVariant)),
      enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.outlineVariant)),
      focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: accent, width: 1.5)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: radius)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: radius),
        side: BorderSide(color: scheme.outlineVariant),
        foregroundColor: scheme.onSurface,
      ),
    ),
    dialogTheme: DialogThemeData(backgroundColor: m.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 400)),
  );
}

/// Root widget. Routes: '/' (home) and '/c/<slug>' (calculator); '/privacy' (policy page).
class PharmaCalculatorsApp extends StatelessWidget {
  const PharmaCalculatorsApp({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => AppScope(
        settings: settings,
        child: MaterialApp(
          title: 'Pharma Calculators - Pharmaceutical Calculations',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(settings),
          initialRoute: '/',
          onGenerateRoute: _route,
        ),
      ),
    );
  }

  Route<dynamic>? _route(RouteSettings rs) {
    final name = rs.name ?? '/';
    Widget page;
    if (name == '/' || name.isEmpty) {
      page = const AppShell(child: HomePage());
    } else if (name == '/privacy') {
      page = const PrivacyPage();
    } else if (name.startsWith('/c/')) {
      final slug = name.substring(3);
      final entry = calculatorBySlug(slug);
      if (entry == null) {
        page = const AppShell(child: Center(child: Text('Calculator not found')));
      } else {
        page = AppShell(entry: entry, child: Builder(builder: entry.builder));
      }
    } else {
      page = const AppShell(child: Center(child: Text('Page not found')));
    }
    return MaterialPageRoute<void>(settings: rs, builder: (_) => page);
  }
}
