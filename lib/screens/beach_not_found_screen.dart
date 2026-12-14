import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/beach_of_the_week.dart';
import '../services/beach_scope.dart';
import '../services/navigation_requests.dart';
import '../widgets/beach_list_row.dart';
import '../widgets/brand.dart';
import '../widgets/tide_transition.dart';
import 'beach_detail_screen.dart';

/// Shown when a search (or a typed-in web address) doesn't match any of our beaches.
/// Points to Search and the map, plus this week's picks (not a list of every beach,
/// which would get too long as beaches are added).
class BeachNotFoundScreen extends StatelessWidget {
  const BeachNotFoundScreen({super.key, required this.query});
  final String query;

  /// "myrtle-beach" → "Myrtle Beach" (web addresses use dashes).
  static String pretty(String q) => q
      .replaceAll(RegExp(r'[-_]+'), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');

  @override
  Widget build(BuildContext context) {
    final repo = BeachScope.of(context);
    final picks = beachesOfTheWeek(repo.beaches, DateTime.now());
    return SitePage(
      children: [
        DetailHead(
          eyebrow: 'Not one of our ${repo.beaches.length} beaches (yet)',
          title: pretty(query),
          text: 'We don’t have a guide for that beach yet. We cover ${repo.beaches.length} beaches in '
              '${repo.regionsLabel} so far, with more on the way.',
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _Pill(Icons.search_rounded, 'Search beaches', dark: true, onTap: () {
              searchFocusRequests.value++;
              context.go('/search');
            }),
            _Pill(Icons.map_outlined, 'Explore the map', onTap: () => context.go('/map')),
          ],
        ),
        const SizedBox(height: 30),
        Text('Beaches of the week', style: Brand.title(24)),
        const SizedBox(height: 4),
        for (final b in picks)
          BeachListRow(beach: b, subtitle: '${b.area} · ${repo.placeOf(b)}', onTap: () => openBeach(context, b.slug)),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.icon, this.label, {required this.onTap, this.dark = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: Brand.card(color: dark ? Brand.ink : Brand.lagoonTint, shadow: 0, radius: 999),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: dark ? Brand.onInk : Brand.ink),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: dark ? Brand.onInk : Brand.ink),
            ),
          ],
        ),
      ),
    ),
  );
}
