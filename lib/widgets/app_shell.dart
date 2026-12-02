import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'brand.dart';

/// The frame around the three main tabs: the page on top and a tab bar along the
/// bottom (Home · Map · Search), like most phone apps. Each tab remembers where you
/// were, so the map keeps its position when you pop over to Home and back.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  /// go_router's tab container: knows which tab is showing and switches between them.
  final StatefulNavigationShell shell;

  static const _tabs = [
    (icon: Icons.home_outlined, on: Icons.home_rounded, label: 'Home'),
    (icon: Icons.map_outlined, on: Icons.map_rounded, label: 'Map'),
    (icon: Icons.search_rounded, on: Icons.manage_search_rounded, label: 'Search'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: shell,
    bottomNavigationBar: _TabBar(
      index: shell.currentIndex,
      // Tapping the tab you're already on takes that tab back to its start.
      onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
    ),
  );
}

/// Tab bar in the brand style: cream background, a mango pill behind the current tab.
/// Built by hand (not Material's NavigationBar) so it grows with the user's text size
/// instead of clipping the labels.
class _TabBar extends StatelessWidget {
  const _TabBar({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Brand.surface,
      boxShadow: [BoxShadow(color: Brand.ink.withValues(alpha: .08), blurRadius: 12, offset: const Offset(0, -2))],
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        child: Row(
          children: [
            for (var i = 0; i < AppShell._tabs.length; i++)
              Expanded(child: _tab(AppShell._tabs[i], i == index, () => onTap(i))),
          ],
        ),
      ),
    ),
  );

  Widget _tab(({IconData icon, IconData on, String label}) t, bool selected, VoidCallback tap) => Semantics(
    button: true,
    selected: selected,
    label: '${t.label} tab',
    excludeSemantics: true,
    child: InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? Brand.orange.withValues(alpha: .35) : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(selected ? t.on : t.icon, size: 24, color: selected ? Brand.ink : Brand.inkSoft),
            ),
            const SizedBox(height: 3),
            Text(
              t.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? Brand.ink : Brand.inkSoft,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
