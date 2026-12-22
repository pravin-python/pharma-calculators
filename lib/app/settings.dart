import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light/dark appearance preset (Appearance dialog "modes").
class ModeDef {
  const ModeDef(this.id, this.name, this.subtitle, this.dark, this.bg, this.surface);
  final String id;
  final String name;
  final String subtitle;
  final bool dark;
  final Color bg;
  final Color surface;
}

const List<ModeDef> modes = [
  ModeDef('crisp_light', 'Crisp Light', 'Neutral grey & white', false, Color(0xFFF7F7F7), Colors.white),
  ModeDef('cool_lab', 'Cool Lab', 'Clinical slate', false, Color(0xFFF1F5F9), Color(0xFFFBFDFF)),
  ModeDef('warm_paper', 'Warm Paper', 'Soft daylight', false, Color(0xFFFAF6EF), Color(0xFFFFFDF8)),
  ModeDef('midnight_navy', 'Midnight Navy', 'Deep navy', true, Color(0xFF0B1220), Color(0xFF131C2E)),
  ModeDef('soft_graphite', 'Soft Graphite', 'Matte slate', true, Color(0xFF1C1F24), Color(0xFF252A31)),
  ModeDef('obsidian_dark', 'Obsidian Dark', 'Dark zinc', true, Color(0xFF09090B), Color(0xFF18181B)),
];

class AccentDef {
  const AccentDef(this.name, this.color);
  final String name;
  final Color color;
}

const List<AccentDef> accents = [
  AccentDef('Black', Color(0xFF111111)),
  AccentDef('Ocean Teal', Color(0xFF00897B)),
  AccentDef('Royal Purple', Color(0xFF6D28D9)),
  AccentDef('Forest Green', Color(0xFF2E7D32)),
  AccentDef('Standard Blue', Color(0xFF1976D2)),
  AccentDef('Crimson Red', Color(0xFFC62828)),
  AccentDef('Slate Dark', Color(0xFF334155)),
  AccentDef('Electric Blue', Color(0xFF2962FF)),
  AccentDef('Vibrant Orange', Color(0xFFF57C00)),
  AccentDef('Emerald Spark', Color(0xFF10B981)),
  AccentDef('Bright Crimson', Color(0xFFE11D48)),
  AccentDef('Neon Purple', Color(0xFFA855F7)),
  AccentDef('Sun Yellow', Color(0xFFEAB308)),
  AccentDef('Warm Cream', Color(0xFFB08968)),
  AccentDef('Soft Rose', Color(0xFFE88DA4)),
  AccentDef('Soft Sky Blue', Color(0xFF60A5FA)),
  AccentDef('Soft Peach', Color(0xFFF4A67A)),
];

/// App-wide persisted settings: appearance, favourites, recents, sidebar state.
/// Keys mirror the original's (`desk_mode_id`, `favourite_calculators`, `recent_calculators`, ...).
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs) {
    modeId = _prefs.getString('desk_mode_id') ?? 'crisp_light';
    lastLight = _prefs.getString('desk_last_light_mode_id') ?? 'crisp_light';
    lastDark = _prefs.getString('desk_last_dark_mode_id') ?? 'midnight_navy';
    accentIndex = (_prefs.getInt('dashboard_theme_index') ?? 0).clamp(0, accents.length - 1);
    favourites = List.of(_prefs.getStringList('favourite_calculators') ?? const []);
    recents = List.of(_prefs.getStringList('recent_calculators') ?? const []);
    sidebarOpen = _prefs.getBool('desk_list_open') ?? false;
  }

  static Future<AppSettings> load() async => AppSettings(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;
  late String modeId;
  late String lastLight;
  late String lastDark;
  late int accentIndex;
  late List<String> favourites;
  late List<String> recents;
  late bool sidebarOpen;

  /// Category chip selected on the home page ('' = All). Set by the rail's category icons.
  String homeCategory = '';

  ModeDef get mode => modes.firstWhere((m) => m.id == modeId, orElse: () => modes.first);
  bool get isDark => mode.dark;
  Color get accent => accents[accentIndex].color;

  void setMode(String id) {
    modeId = id;
    final m = mode;
    if (m.dark) {
      lastDark = id;
      _prefs.setString('desk_last_dark_mode_id', id);
    } else {
      lastLight = id;
      _prefs.setString('desk_last_light_mode_id', id);
    }
    _prefs.setString('desk_mode_id', id);
    notifyListeners();
  }

  void toggleDark() => setMode(isDark ? lastLight : lastDark);

  void setAccent(int i) {
    accentIndex = i;
    _prefs.setInt('dashboard_theme_index', i);
    notifyListeners();
  }

  bool isFavourite(String slug) => favourites.contains(slug);

  void toggleFavourite(String slug) {
    isFavourite(slug) ? favourites.remove(slug) : favourites.add(slug);
    _prefs.setStringList('favourite_calculators', favourites);
    notifyListeners();
  }

  void addRecent(String slug) {
    recents.remove(slug);
    recents.insert(0, slug);
    if (recents.length > 6) recents = recents.sublist(0, 6);
    _prefs.setStringList('recent_calculators', recents);
    notifyListeners();
  }

  void toggleSidebar() {
    sidebarOpen = !sidebarOpen;
    _prefs.setBool('desk_list_open', sidebarOpen);
    notifyListeners();
  }

  void selectHomeCategory(String chip) {
    homeCategory = chip;
    notifyListeners();
  }
}

/// Inherited access to the settings: `AppScope.of(context)`; rebuilds the caller on change.
class AppScope extends InheritedNotifier<AppSettings> {
  const AppScope({super.key, required AppSettings settings, required super.child}) : super(notifier: settings);
  static AppSettings of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
