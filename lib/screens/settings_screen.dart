import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/settings_service.dart';
import '../widgets/brand.dart';
import '../widgets/site_chrome.dart';

/// Settings: Appearance (Automatic / Light / Dark), plus About links.
/// Opened from the small gear icon on Home; sits on top of the tabs with a Back button.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _site = 'https://rishiaggarwal06-afk.github.io/shore-thing';

  @override
  Widget build(BuildContext context) => Title(
    title: 'Settings · Shore Thing',
    color: Brand.ink,
    child: Scaffold(
      body: Column(
        children: [
          const TopBar(leading: HomeButton()),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 28),
              children: [
                PageWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(header: true, child: Text('Settings', style: Brand.title(30))),
                      const SizedBox(height: 22),
                      Text('Appearance', style: Brand.eyebrow),
                      const SizedBox(height: 8),
                      ValueListenableBuilder<Appearance>(
                        valueListenable: SettingsService.instance.appearance,
                        builder: (context, current, _) => Container(
                          decoration: Brand.card(shadow: 2.5),
                          child: Column(
                            children: [
                              for (final (a, icon, label, detail) in [
                                (Appearance.automatic, Icons.brightness_auto_rounded, 'Automatic', 'Matches your iPhone'),
                                (Appearance.light, Icons.light_mode_rounded, 'Light', 'Cream and teal'),
                                (Appearance.dark, Icons.dark_mode_rounded, 'Dark', 'Easier on the eyes at night'),
                              ])
                                _ChoiceRow(
                                  icon: icon,
                                  label: label,
                                  detail: detail,
                                  selected: current == a,
                                  last: a == Appearance.dark,
                                  onTap: () => SettingsService.instance.setAppearance(a),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      Text('About', style: Brand.eyebrow),
                      const SizedBox(height: 8),
                      Container(
                        decoration: Brand.card(shadow: 2.5),
                        child: Column(
                          children: [
                            _LinkRow(Icons.privacy_tip_outlined, 'Privacy policy', '$_site/privacy.html'),
                            _LinkRow(Icons.help_outline_rounded, 'Help & contact', '$_site/support.html'),
                            _CreditsRow(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      FutureBuilder<PackageInfo>(
                        future: PackageInfo.fromPlatform(),
                        builder: (context, snap) => Text(
                          snap.hasData ? 'Shore Thing ${snap.data!.version} (${snap.data!.buildNumber})' : 'Shore Thing',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: Brand.inkSoft),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// One appearance option with a tick when it's the current one.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.icon,
    required this.label,
    required this.detail,
    required this.selected,
    required this.onTap,
    this.last = false,
  });
  final IconData icon;
  final String label, detail;
  final bool selected, last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '$label. $detail',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: Brand.teal, width: 1)),
        ),
        child: Row(
          children: [
            Icon(icon, color: Brand.ocean),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  Text(detail, style: TextStyle(fontSize: 13.5, color: Brand.inkSoft)),
                ],
              ),
            ),
            AnimatedOpacity(
              opacity: selected ? 1 : 0,
              duration: const Duration(milliseconds: 150),
              child: Icon(Icons.check_circle_rounded, color: Brand.ocean),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A row that opens a web page (privacy policy, support).
class _LinkRow extends StatelessWidget {
  const _LinkRow(this.icon, this.label, this.url);
  final IconData icon;
  final String label, url;

  @override
  Widget build(BuildContext context) => _row(
    icon,
    label,
    Icons.open_in_new_rounded,
    () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
  );
}

/// Opens the same "Credits & sources" panel as the beach pages.
class _CreditsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      _row(Icons.info_outline_rounded, 'Credits & sources', Icons.chevron_right_rounded, () => showCredits(context, null), last: true);
}

Widget _row(IconData icon, String label, IconData trailing, VoidCallback onTap, {bool last = false}) => InkWell(
  onTap: onTap,
  child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: Brand.teal, width: 1))),
    child: Row(
      children: [
        Icon(icon, color: Brand.ocean),
        const SizedBox(width: 14),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        Icon(trailing, color: Brand.inkSoft, size: 20),
      ],
    ),
  ),
);
