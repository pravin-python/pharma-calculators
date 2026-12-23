import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../calculators/registry.dart';
import 'categories.dart';
import 'settings.dart';
import 'shell.dart';

/// Home: header + search, Recently used, category chips with counts, Favourites, category sections of tiles.
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _search = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final q = _search.text.trim();
    final selected = s.homeCategory;
    final recents = [for (final slug in s.recents) if (calculatorBySlug(slug) != null) calculatorBySlug(slug)!];
    final favs = [for (final slug in s.favourites) if (calculatorBySlug(slug) != null) calculatorBySlug(slug)!];

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.keyK, control: true): _focus.requestFocus},
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final pad = w < 600 ? 14.0 : 28.0;
        final inner = w - pad * 2;
        final cols = inner >= 1000 ? 3 : (inner >= 640 ? 2 : 1);
        const gap = 22.0;
        final tileW = (inner - gap * (cols - 1)) / cols;

        Widget grid(List<CalculatorEntry> list) => Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [for (final e in list) SizedBox(width: tileW, height: 176, child: CalculatorTile(entry: e))],
            );

        final sections = <Widget>[];
        if (q.isNotEmpty) {
          final res = searchCalculators(q);
          sections.add(_SectionHeader(title: 'Results for "$q"', count: res.length, color: cs.primary, trailing: 'Enter opens the first result'));
          sections.add(grid(res));
        } else {
          if (favs.isNotEmpty) {
            sections.add(_SectionHeader(title: 'Favourites', count: favs.length, color: Colors.orange));
            sections.add(grid(favs));
            sections.add(const SizedBox(height: 28));
          }
          for (final cat in categories) {
            if (selected.isNotEmpty && selected != cat.chip) continue;
            final list = calculators.where((e) => e.category == cat.chip).toList();
            sections.add(_SectionHeader(
              title: cat.title,
              count: list.length,
              color: cat.color,
              trailing: favs.isEmpty ? 'Click ☆ on a tile to pin it under Favourites' : null,
            ));
            sections.add(grid(list));
            sections.add(const SizedBox(height: 28));
          }
        }

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(pad, 20, pad, 40),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 12,
              spacing: 16,
              children: [
                Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Text('Pharma Calculators', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  Container(width: 1, height: 20, margin: const EdgeInsets.symmetric(horizontal: 10), color: cs.outlineVariant),
                  const Text('Calculators', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 12),
                  Text('$_greeting · ${calculators.length} calculators', style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.6))),
                ]),
                SizedBox(
                  width: w < 600 ? inner : 400,
                  child: TextField(
                    controller: _search,
                    focusNode: _focus,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search, size: 18),
                      hintText: 'Search ${calculators.length} calculators',
                      suffixIcon: q.isNotEmpty
                          ? IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(_search.clear))
                          : const Padding(padding: EdgeInsets.all(12), child: KeyHint('Ctrl K')),
                      suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 36),
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) {
                      final res = searchCalculators(_search.text);
                      if (_search.text.trim().isNotEmpty && res.isNotEmpty) openCalculator(context, res.first);
                    },
                  ),
                ),
              ],
            ),
            if (recents.isNotEmpty && q.isEmpty) ...[
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  Text('Recently used', style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.6))),
                  const SizedBox(width: 10),
                  for (final e in recents)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        key: ValueKey('recent-${e.slug}'),
                        avatar: Icon(categoryByChip(e.category).icon, size: 14, color: categoryByChip(e.category).color),
                        label: Text(e.title),
                        onPressed: () => openCalculator(context, e),
                      ),
                    ),
                ]),
              ),
            ],
            const SizedBox(height: 16),
            _ChipBar(selected: selected, onSelect: (v) => s.selectHomeCategory(v)),
            const SizedBox(height: 22),
            ...sections,
          ]),
        );
      }),
    );
  }
}

class _ChipBar extends StatelessWidget {
  const _ChipBar({required this.selected, required this.onSelect});
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget chip(String label, String key, int count, IconData icon, {Color? color}) {
      final sel = selected == key;
      return InkWell(
        onTap: () => onSelect(key),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: sel ? cs.onSurface.withValues(alpha: 0.08) : null,
            borderRadius: BorderRadius.circular(10),
            border: sel ? Border(bottom: BorderSide(color: cs.onSurface, width: 2)) : null,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 4),
              Text('$count', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ]),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: sel ? FontWeight.w700 : FontWeight.w400)),
          ]),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(color: cs.surface, border: Border.all(color: cs.outlineVariant), borderRadius: BorderRadius.circular(12)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          chip('All', '', calculators.length, Icons.apps),
          for (final cat in categories) chip(cat.chip, cat.chip, calculators.where((e) => e.category == cat.chip).length, cat.icon, color: cat.color),
        ]),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count, required this.color, this.trailing});
  final String title;
  final int count;
  final Color color;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(children: [
        Container(width: 4, height: 20, color: color),
        const SizedBox(width: 10),
        Flexible(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(color: cs.onSurface.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
          child: Text('$count', style: const TextStyle(fontSize: 11)),
        ),
        if (trailing != null) ...[
          const Spacer(),
          Flexible(child: Text(trailing!, style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6)), overflow: TextOverflow.ellipsis)),
        ],
      ]),
    );
  }
}

/// A calculator card: category-coloured gradient, icon square, title, description, star, Open + What it does.
class CalculatorTile extends StatelessWidget {
  const CalculatorTile({super.key, required this.entry});
  final CalculatorEntry entry;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final cat = categoryByChip(entry.category);
    final fav = s.isFavourite(entry.slug);
    final hsl = HSLColor.fromColor(cat.color);
    final dark = hsl.withLightness((hsl.lightness - 0.08).clamp(0, 1)).toColor();
    final light = hsl.withLightness((hsl.lightness + 0.18).clamp(0, 1)).withSaturation((hsl.saturation * 0.6).clamp(0, 1)).toColor();
    return Container(
      key: ValueKey('tile-${entry.slug}'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(colors: [dark, light], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Icon(entry.icon, color: cat.color, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(entry.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
          InkResponse(
            key: ValueKey('fav-${entry.slug}'),
            onTap: () => s.toggleFavourite(entry.slug),
            child: Tooltip(
              message: fav ? 'Remove from favourites' : 'Add to favourites',
              child: Icon(fav ? Icons.star : Icons.star_border, color: fav ? Colors.amber : Colors.white, size: 20),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        Expanded(child: Text(entry.description, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12.5, height: 1.3))),
        Row(children: [
          FilledButton(
            key: ValueKey('open-${entry.slug}'),
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: cat.color, minimumSize: const Size(0, 34), padding: const EdgeInsets.symmetric(horizontal: 16)),
            onPressed: () => openCalculator(context, entry),
            child: const Text('Open', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () => _whatItDoes(context),
            child: const Text('What it does', style: TextStyle(decoration: TextDecoration.underline, fontWeight: FontWeight.w700)),
          ),
        ]),
      ]),
    );
  }

  void _whatItDoes(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${entry.category} / ${entry.title}'),
        content: Text(entry.description.isEmpty ? 'No description has been written for this calculator yet.' : entry.description),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              openCalculator(context, entry);
            },
            child: const Text('Open calculator'),
          ),
        ],
      ),
    );
  }
}
