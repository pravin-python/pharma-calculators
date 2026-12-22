import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../calculators/registry.dart';
import 'about_pages.dart';
import 'categories.dart';
import 'settings.dart';

/// Opens a calculator: records it in "Recently used" and pushes (or replaces, when already on a calculator).
void openCalculator(BuildContext context, CalculatorEntry e) {
  AppScope.of(context).addRecent(e.slug);
  final current = ModalRoute.of(context)?.settings.name ?? '/';
  final nav = Navigator.of(context);
  if (current.startsWith('/c/')) {
    nav.pushReplacementNamed('/c/${e.slug}');
  } else {
    nav.pushNamed('/c/${e.slug}');
  }
}

/// Goes to the home page, optionally pre-selecting a category chip ('' = All).
void goHome(BuildContext context, {String category = ''}) {
  AppScope.of(context).selectHomeCategory(category);
  final current = ModalRoute.of(context)?.settings.name ?? '/';
  if (current == '/') return;
  Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
}

/// App chrome: 72 px icon rail, optional 236 px calculator list, top bar on calculator pages;
/// below 700 px the rail becomes an AppBar + Drawer.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child, this.entry});
  final Widget child;

  /// Set when the shell wraps a calculator page (adds the breadcrumb top bar).
  final CalculatorEntry? entry;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 700;
      final showList = wide && c.maxWidth >= 900 && s.sidebarOpen;
      final content = Column(children: [
        if (entry != null) _TopBar(entry: entry!, showBack: wide),
        Expanded(child: child),
      ]);
      Widget body;
      if (wide) {
        body = Row(children: [
          Rail(entry: entry),
          if (showList) const SizedBox(width: 236, child: CalculatorListPanel()),
          Expanded(child: content),
        ]);
      } else {
        body = content;
      }
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyB, control: true): s.toggleSidebar,
          if (entry != null) const SingleActivator(LogicalKeyboardKey.keyK, control: true): () => showQuickSearch(context),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            appBar: wide
                ? null
                : AppBar(
                    title: Text(entry?.title ?? 'LabQuants'),
                    actions: [
                      IconButton(icon: const Icon(Icons.search), tooltip: 'Search calculators', onPressed: () => showQuickSearch(context)),
                    ],
                  ),
            drawer: wide ? null : Drawer(child: SafeArea(child: _DrawerBody(entry: entry))),
            body: SafeArea(child: body),
          ),
        ),
      );
    });
  }
}

class Rail extends StatelessWidget {
  const Rail({super.key, this.entry});
  final CalculatorEntry? entry;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final onHome = entry == null;
    return Container(
      width: 72,
      decoration: BoxDecoration(color: cs.surface, border: Border(right: BorderSide(color: cs.outlineVariant))),
      child: Column(children: [
        const SizedBox(height: 14),
        const LogoTile(),
        const SizedBox(height: 14),
        _RailButton(
          icon: Icons.apps,
          tooltip: 'All calculators',
          selected: onHome && s.homeCategory.isEmpty,
          onTap: () => goHome(context),
        ),
        const _RailDivider(),
        Expanded(
          child: SingleChildScrollView(
            child: Column(children: [
              for (final cat in categories)
                _RailButton(
                  icon: cat.icon,
                  tooltip: cat.chip,
                  selected: entry != null ? entry!.category == cat.chip : s.homeCategory == cat.chip,
                  tint: entry != null && entry!.category == cat.chip ? cat.color : null,
                  onTap: () => goHome(context, category: cat.chip),
                ),
            ]),
          ),
        ),
        const _RailDivider(),
        _RailButton(
          icon: Icons.view_sidebar_outlined,
          tooltip: '${s.sidebarOpen ? 'Hide' : 'Show'} calculator list (Ctrl+B)',
          selected: s.sidebarOpen,
          onTap: s.toggleSidebar,
        ),
        _RailButton(icon: Icons.palette_outlined, tooltip: 'Appearance', onTap: () => showAppearanceDialog(context)),
        _RailButton(
          icon: s.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          tooltip: s.isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
          onTap: s.toggleDark,
        ),
        PopupMenuButton<String>(
          tooltip: 'More',
          position: PopupMenuPosition.over,
          icon: Icon(Icons.more_horiz, color: cs.onSurface.withValues(alpha: 0.7)),
          onSelected: (v) {
            if (v == 'about') showAboutLabQuants(context);
            if (v == 'privacy') Navigator.of(context).pushNamed('/privacy');
            if (v == 'site') openWebsite();
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'site', child: Text('Visit labquants.com')),
            PopupMenuItem(value: 'about', child: Text('About LabQuants')),
            PopupMenuItem(value: 'privacy', child: Text('Privacy Policy')),
          ],
        ),
        const SizedBox(height: 10),
      ]),
    );
  }
}

class LogoTile extends StatelessWidget {
  const LogoTile({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final accent = s.accent;
    final fg = ThemeData.estimateBrightnessForColor(accent) == Brightness.dark ? Colors.white : Colors.black;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(size * 0.28)),
      child: Icon(Icons.science_outlined, color: fg, size: size * 0.58),
    );
  }
}

class _RailDivider extends StatelessWidget {
  const _RailDivider();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        child: Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
      );
}

class _RailButton extends StatelessWidget {
  const _RailButton({required this.icon, required this.tooltip, required this.onTap, this.selected = false, this.tint});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool selected;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = tint ?? (selected ? cs.onSurface : cs.onSurface.withValues(alpha: 0.7));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: selected ? (tint ?? cs.onSurface).withValues(alpha: 0.09) : null,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 22, color: color),
          ),
        ),
      ),
    );
  }
}

/// The 236 px "CALCULATORS" list: All calculators, then every category with its calculator names.
class CalculatorListPanel extends StatelessWidget {
  const CalculatorListPanel({super.key, this.onNavigate});
  final VoidCallback? onNavigate;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(color: cs.surface, border: Border(right: BorderSide(color: cs.outlineVariant))),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Text('CALCULATORS', style: tt.labelSmall?.copyWith(letterSpacing: 1.2, color: cs.onSurface.withValues(alpha: 0.6))),
          ),
          _ListRow(
            label: 'All calculators',
            bold: true,
            onTap: () {
              onNavigate?.call();
              goHome(context);
            },
          ),
          for (final cat in categories) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 14, 8, 4),
              child: Row(children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: cat.color, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Expanded(child: Text(cat.chip, style: tt.labelMedium?.copyWith(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
              ]),
            ),
            for (final e in calculators.where((e) => e.category == cat.chip))
              _ListRow(
                label: e.title,
                onTap: () {
                  onNavigate?.call();
                  openCalculator(context, e);
                },
              ),
          ],
        ],
      ),
    );
  }
}

class _ListRow extends StatelessWidget {
  const _ListRow({required this.label, required this.onTap, this.bold = false});
  final String label;
  final VoidCallback onTap;
  final bool bold;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
      ),
    );
  }
}

class _DrawerBody extends StatelessWidget {
  const _DrawerBody({this.entry});
  final CalculatorEntry? entry;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Column(children: [
      ListTile(
        leading: const LogoTile(size: 36),
        title: const Text('LabQuants', style: TextStyle(fontWeight: FontWeight.w700)),
        subtitle: const Text('Pharma Calculations Suite'),
      ),
      const Divider(height: 1),
      Expanded(child: CalculatorListPanel(onNavigate: () => Navigator.of(context).pop())),
      const Divider(height: 1),
      SwitchListTile(
        secondary: const Icon(Icons.dark_mode_outlined),
        title: const Text('Dark mode'),
        value: s.isDark,
        onChanged: (_) => s.toggleDark(),
      ),
      ListTile(leading: const Icon(Icons.palette_outlined), title: const Text('Appearance'), onTap: () => showAppearanceDialog(context)),
      ListTile(leading: const Icon(Icons.info_outline), title: const Text('About LabQuants'), onTap: () => showAboutLabQuants(context)),
    ]);
  }
}

/// Breadcrumb bar on calculator pages: back, Calculators > Category > Title [star], quick search.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.entry, required this.showBack});
  final CalculatorEntry entry;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final cat = categoryByChip(entry.category);
    final fav = s.isFavourite(entry.slug);
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: cs.surface, border: Border(bottom: BorderSide(color: cs.outlineVariant))),
      child: Row(children: [
        if (showBack)
          IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back, size: 18),
            onPressed: () => Navigator.of(context).canPop() ? Navigator.of(context).pop() : goHome(context),
          ),
        if (showBack) ...[
          TextButton(onPressed: () => goHome(context), child: const Text('Calculators')),
          Icon(Icons.chevron_right, size: 16, color: cs.onSurface.withValues(alpha: 0.5)),
          TextButton.icon(
            onPressed: () => goHome(context, category: cat.chip),
            icon: Icon(cat.icon, size: 14, color: cat.color),
            label: Text(cat.chip),
          ),
          Icon(Icons.chevron_right, size: 16, color: cs.onSurface.withValues(alpha: 0.5)),
        ],
        Flexible(child: Text(entry.title, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
        IconButton(
          tooltip: fav ? 'Remove from favourites' : 'Add to favourites',
          icon: Icon(fav ? Icons.star : Icons.star_border, size: 18, color: fav ? Colors.orange : null),
          onPressed: () => s.toggleFavourite(entry.slug),
        ),
        const Spacer(),
        if (showBack) SizedBox(width: 260, child: _SearchButton(onTap: () => showQuickSearch(context))),
      ]),
    );
  }
}

class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(border: Border.all(color: cs.outlineVariant), borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Icon(Icons.search, size: 16, color: cs.onSurface.withValues(alpha: 0.6)),
          const SizedBox(width: 8),
          Expanded(child: Text('Search calculators', style: TextStyle(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.6)))),
          const KeyHint('Ctrl K'),
        ]),
      ),
    );
  }
}

/// Small "Ctrl K" badge.
class KeyHint extends StatelessWidget {
  const KeyHint(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(border: Border.all(color: cs.outlineVariant), borderRadius: BorderRadius.circular(5)),
      child: Text(text, style: TextStyle(fontSize: 10, color: cs.onSurface.withValues(alpha: 0.6))),
    );
  }
}

/// Ctrl+K dialog: type to filter all calculators, Enter opens the first result.
Future<void> showQuickSearch(BuildContext context) {
  return showDialog<void>(context: context, builder: (_) => _QuickSearch(parent: context));
}

class _QuickSearch extends StatefulWidget {
  const _QuickSearch({required this.parent});
  final BuildContext parent;
  @override
  State<_QuickSearch> createState() => _QuickSearchState();
}

class _QuickSearchState extends State<_QuickSearch> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final res = searchCalculators(q);
    void open(CalculatorEntry e) {
      Navigator.of(context).pop();
      if (widget.parent.mounted) openCalculator(widget.parent, e);
    }

    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.only(top: 80, left: 16, right: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 460),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search calculators'),
              onChanged: (v) => setState(() => q = v),
              onSubmitted: (_) {
                if (res.isNotEmpty) open(res.first);
              },
            ),
          ),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final e in res)
                ListTile(
                  dense: true,
                  leading: Icon(categoryByChip(e.category).icon, size: 18, color: categoryByChip(e.category).color),
                  title: Text(e.title),
                  subtitle: Text(e.category),
                  onTap: () => open(e),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Case-insensitive "contains" match on the calculator title (all entries when [q] is blank).
List<CalculatorEntry> searchCalculators(String q) {
  final t = q.trim().toLowerCase();
  if (t.isEmpty) return calculators;
  return calculators.where((e) => e.title.toLowerCase().contains(t)).toList();
}
