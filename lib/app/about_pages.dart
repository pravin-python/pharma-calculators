import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'settings.dart';

Future<void> openWebsite() => launchUrl(Uri.parse('https://www.labquants.com'), mode: LaunchMode.externalApplication);

const String kDisclaimer =
    'This application is intended for educational and informational purposes only. While every effort has been made to '
    'ensure the accuracy of the calculations, the developers are not liable for any errors or damages arising from the use '
    'of this application. Users should verify all results with standard reference methods and official guidelines before '
    'use in critical environments.';

/// "About LabQuants" dialog (title, support contact, disclaimer, Privacy Policy / Close).
Future<void> showAboutLabQuants(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('About LabQuants'),
      content: const SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('LabQuants - Pharmaceutical Calculations Suite', style: TextStyle(fontWeight: FontWeight.w700)),
          SizedBox(height: 12),
          Text('Contact Support: labquants@gmail.com'),
          SizedBox(height: 12),
          Text('Disclaimer:', style: TextStyle(fontWeight: FontWeight.w700)),
          SizedBox(height: 4),
          Text(kDisclaimer),
        ]),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(ctx).pop();
            Navigator.of(context).pushNamed('/privacy');
          },
          child: const Text('Privacy Policy'),
        ),
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
      ],
    ),
  );
}

/// Appearance dialog: light/dark modes and accent colour (persisted via [AppSettings]).
Future<void> showAppearanceDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AppScope(settings: AppScope.of(context), child: const _AppearanceDialog()),
  );
}

class _AppearanceDialog extends StatelessWidget {
  const _AppearanceDialog();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    Widget modeCard(ModeDef m) {
      final sel = s.modeId == m.id;
      return InkWell(
        onTap: () => s.setMode(m.id),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 170,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: sel ? s.accent : cs.outlineVariant, width: sel ? 2 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              height: 44,
              decoration: BoxDecoration(color: m.bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: cs.outlineVariant)),
              child: Align(
                alignment: Alignment.topLeft,
                child: Container(margin: const EdgeInsets.all(6), width: 60, height: 14, decoration: BoxDecoration(color: m.surface, borderRadius: BorderRadius.circular(4))),
              ),
            ),
            const SizedBox(height: 6),
            Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            Text(m.subtitle, style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.6))),
          ]),
        ),
      );
    }

    return AlertDialog(
      title: const Text('Appearance'),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Light modes', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 10, children: [for (final m in modes.where((m) => !m.dark)) modeCard(m)]),
            const SizedBox(height: 16),
            const Text('Dark modes', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 10, children: [for (final m in modes.where((m) => m.dark)) modeCard(m)]),
            const SizedBox(height: 16),
            const Text('Accent colour', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (var i = 0; i < accents.length; i++)
                Tooltip(
                  message: accents[i].name,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => s.setAccent(i),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: accents[i].color,
                        shape: BoxShape.circle,
                        border: Border.all(color: s.accentIndex == i ? cs.onSurface : cs.outlineVariant, width: s.accentIndex == i ? 3 : 1),
                      ),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 14),
            Text('Active: ${s.mode.name} · ${accents[s.accentIndex].name}', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
          ]),
        ),
      ),
      actions: [FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done'))],
    );
  }
}

/// Full-screen Privacy Policy page (route '/privacy').
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  static const _sections = <(IconData, String, String)>[
    (Icons.info_outline, '1. Information Collection and Use',
        'LabQuants does not collect, store or transmit personal information. There are no accounts, sign-ups or user profiles. Calculations run locally on your device.'),
    (Icons.storage_outlined, '2. Local Storage and Data Persistence',
        'Preferences (theme, favourites, recently used calculators) are stored on your device only. Any PDF reports are generated locally on your device.'),
    (Icons.lock_open_outlined, '3. Permissions',
        'The app may ask for access to files (to import or save reports), the camera (optional photo import) and the internet (optional features).'),
    (Icons.auto_awesome_outlined, '4. Optional AI Scanner',
        'If you choose to scan a document with the optional AI Scanner, only that document is sent to the AI provider you configured, using your own key stored on your device. You control whether and when this happens.'),
    (Icons.extension_outlined, '5. Third-Party Services',
        'LabQuants contains no analytics and no advertising. Fonts may be loaded from Google Fonts. The optional AI Scanner uses Google Gemini.'),
    (Icons.shield_outlined, '6. Security',
        'Because data stays on your device, it is protected by your device security. Files you import are read and discarded.'),
    (Icons.child_care_outlined, "7. Children's Privacy",
        'LabQuants is not directed to children under 13 and does not knowingly collect information from them.'),
    (Icons.update, '8. Changes to This Privacy Policy',
        'This policy may be updated from time to time. The date at the top shows when it was last changed.'),
    (Icons.mail_outline, '9. Contact Us', 'Questions: support@labquants.com · www.labquants.com'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B1B1F),
        foregroundColor: Colors.white,
        title: const Text('Privacy Policy'),
        actions: const [Padding(padding: EdgeInsets.only(right: 16), child: Icon(Icons.shield_outlined))],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Text('Last updated: November 1, 2026', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6))),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFFE6F4EA), borderRadius: BorderRadius.circular(12)),
              child: const Text(
                'LabQuants does NOT collect any personal data. All calculations are processed locally on your device. '
                'Only documents you choose to scan with the optional AI Scanner are sent to Google.',
                style: TextStyle(color: Color(0xFF1B5E20), fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 12),
            for (final (icon, head, body) in _sections)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Icon(icon, size: 20), const SizedBox(width: 10), Expanded(child: Text(head, style: const TextStyle(fontWeight: FontWeight.w700)))]),
                      const SizedBox(height: 8),
                      Text(body),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
