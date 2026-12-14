import 'package:flutter/material.dart';

import '../models/beach.dart';
import '../services/beach_scope.dart';
import '../services/navigation_requests.dart';
import '../services/recent_searches.dart';
import '../widgets/beach_list_row.dart';
import '../widgets/brand.dart';
import '../widgets/site_chrome.dart';
import '../widgets/tide_transition.dart';

/// Search page: type a beach, town or region and the list narrows as you type.
/// With nothing typed it shows the beaches you opened from search before (newest first),
/// or a few example searches the first time. (It no longer lists every beach: that list
/// would get too long as more beaches are added.)
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    RecentSearches.instance.slugs.addListener(_recentChanged);
    // Home's search box asks for the keyboard each time it's tapped.
    searchFocusRequests.addListener(_focusBox);
  }

  void _focusBox() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _focus.requestFocus();
  });

  @override
  void dispose() {
    searchFocusRequests.removeListener(_focusBox);
    RecentSearches.instance.slugs.removeListener(_recentChanged);
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  void _recentChanged() => setState(() {});

  /// Open a beach from search, and remember it for next time.
  void _open(Beach b) {
    RecentSearches.instance.add(b.slug);
    openBeach(context, b.slug);
  }

  /// Pressing "Search" on the keyboard opens the top result, or the "not one of ours" page.
  void _submit(List<Beach> results) {
    final q = _text.text.trim();
    if (q.isEmpty) return;
    if (results.isNotEmpty) {
      _open(results.first);
    } else {
      openBeach(context, q);
    }
  }

  /// Fill the box with an example search (from the "Try" chips).
  void _try(String q) {
    _text.text = q;
    _text.selection = TextSelection.collapsed(offset: q.length);
  }

  @override
  Widget build(BuildContext context) {
    final repo = BeachScope.of(context);
    final query = _text.text.trim();
    final results = repo.search(query);

    final rows = <Widget>[];
    if (query.isEmpty) {
      final recent = [
        for (final slug in RecentSearches.instance.slugs.value) ?repo.bySlug(slug), // skips removed beaches
      ];
      if (recent.isNotEmpty) {
        // Nothing typed: the beaches opened from search before, newest first.
        rows.add(
          Padding(
            padding: const EdgeInsets.only(top: 22, bottom: 4),
            child: Row(
              children: [
                Expanded(child: Semantics(header: true, child: Text('Recent', style: Brand.title(24)))),
                TextButton(
                  onPressed: RecentSearches.instance.clear,
                  child: Text('Clear', style: TextStyle(fontWeight: FontWeight.w800, color: Brand.ocean)),
                ),
              ],
            ),
          ),
        );
        rows.addAll([
          for (final b in recent)
            BeachListRow(beach: b, subtitle: '${b.area} · ${repo.placeOf(b)}', onTap: () => _open(b)),
        ]);
      } else {
        // First time: a hint and a few example searches to tap.
        rows.add(
          Padding(
            padding: const EdgeInsets.only(top: 24, bottom: 12),
            child: Text(
              'Search ${repo.beaches.length} beaches in ${repo.regionsLabel} by name, town or region. '
              'Beaches you open from here show up here next time.',
              style: TextStyle(fontSize: 16, height: 1.45, color: Brand.inkSoft),
            ),
          ),
        );
        rows.add(
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final q in ['Cape May', 'Waikīkī', 'Florida', 'Bondi', 'Greece', 'Tulum'])
                ActionChip(
                  label: Text(q, style: TextStyle(fontWeight: FontWeight.w700, color: Brand.ink)),
                  avatar: Icon(Icons.search_rounded, size: 18, color: Brand.ocean),
                  backgroundColor: Brand.surface,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  onPressed: () => _try(q),
                ),
            ],
          ),
        );
      }
    } else if (results.isEmpty) {
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
            'No beaches match “$query”. We cover ${repo.beaches.length} beaches in ${repo.regionsLabel} so far.',
            style: const TextStyle(fontSize: 16, height: 1.4),
          ),
        ),
      );
    } else {
      rows.add(_RegionHeading(results.length == 1 ? '1 beach' : '${results.length} beaches'));
      rows.addAll([for (final b in results) BeachListRow(beach: b, onTap: () => _open(b))]);
    }

    return Title(
      title: 'Search · Shore Thing',
      color: Brand.ink,
      child: Scaffold(
        body: Column(
          children: [
            TopBar(leading: Logo(onStripes: true)),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  PageWidth(
                    vertical: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          decoration: Brand.card(shadow: 3, radius: 16),
                          child: TextField(
                            controller: _text,
                            focusNode: _focus,
                            autofocus: true,
                            maxLength: 100,
                            onSubmitted: (_) => _submit(results),
                            textInputAction: TextInputAction.search,
                            style: TextStyle(fontSize: 18, color: Brand.ink),
                            decoration: InputDecoration(
                              hintText: 'Beach, town or region',
                              counterText: '',
                              border: InputBorder.none,
                              prefixIcon: Icon(Icons.search_rounded, color: Brand.ink),
                              suffixIcon: query.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Clear',
                                      icon: Icon(Icons.close_rounded, color: Brand.ink),
                                      onPressed: _text.clear,
                                    ),
                              contentPadding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                        ...rows,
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
}

class _RegionHeading extends StatelessWidget {
  const _RegionHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 4),
    child: Semantics(header: true, child: Text(text, style: Brand.title(24))),
  );
}
