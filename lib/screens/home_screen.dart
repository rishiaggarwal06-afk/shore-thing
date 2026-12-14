import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/beach.dart';
import '../models/beach_filter.dart';
import '../models/month_conditions.dart';
import '../services/beach_of_the_week.dart';
import '../services/beach_scope.dart';
import '../services/best_this_month.dart';
import '../services/directions.dart';
import '../services/navigation_requests.dart';
import '../widgets/beach_scene.dart';
import '../widgets/brand.dart';
import '../widgets/sandcastle.dart';
import '../widgets/site_chrome.dart';
import '../widgets/tide_transition.dart';

/// The first screen: a starting point that lets you choose how to find a beach.
///
/// From the top: a greeting, a search box, the "Beaches of the week" carousel
/// (the promoted spot), activity tiles that open the map already filtered, a big
/// "Explore the map" card, this month's warmest picks, and the regions.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// Switch to the Map tab, optionally with a filter on or a region in view.
  static void openMap(BuildContext context, {String? filter, String? region}) {
    if (filter != null || region != null) mapRequests.value = MapRequest(filter: filter, region: region);
    context.go('/map');
  }

  @override
  Widget build(BuildContext context) {
    final repo = BeachScope.of(context);
    final now = DateTime.now();
    final best = bestThisMonth(repo.beaches, now);
    final activities = [
      for (final f in BeachFilter.activities)
        if (repo.beaches.any(f.matches)) f,
    ];

    return Title(
      title: 'Shore Thing · beach finder',
      color: Brand.ink,
      child: Scaffold(
        body: Column(
          children: [
            TopBar(leading: Logo(onStripes: true), trailing: SettingsButton()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 28),
                children: [
                  _Pad(
                    top: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_greeting(now), style: Brand.eyebrow),
                        const SizedBox(height: 2),
                        Semantics(header: true, child: Text('Where to today?', style: Brand.title(30))),
                        const SizedBox(height: 14),
                        const _SearchBox(),
                        const SizedBox(height: 10),
                        const _QuickButtons(),
                      ],
                    ),
                  ),
                  const _SectionTitle('Beaches of the week', 'New picks every Monday'),
                  _WeekCarousel(beaches: beachesOfTheWeek(repo.beaches, now)),
                  const _SectionTitle('What are you in the mood for?', 'Opens the map with just those beaches'),
                  _Pad(child: _ActivityGrid(filters: activities)),
                  const SizedBox(height: 22),
                  _Pad(
                    child: _MapCard(count: repo.beaches.length, regions: repo.regions.length),
                  ),
                  if (best.isNotEmpty) ...[
                    _SectionTitle(
                      'Best in ${monthNames[now.month - 1]}',
                      'Warm water, little rain, typical for this month',
                    ),
                    _BestRow(picks: best),
                  ],
                  _SectionTitle('Explore by region', '${repo.regions.length} regions so far'),
                  const _RegionRow(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _greeting(DateTime now) => switch (now.hour) {
    < 5 => 'Up late?',
    < 12 => 'Good morning',
    < 17 => 'Good afternoon',
    _ => 'Good evening',
  };
}

/// Standard side gutter (16px), content capped at the page width on big screens.
class _Pad extends StatelessWidget {
  const _Pad({required this.child, this.top = 0});
  final Widget child;
  final double top;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1132),
      child: SizedBox(
        width: double.infinity,
        child: Padding(padding: EdgeInsets.fromLTRB(16, top, 16, 0), child: child),
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.subtitle);
  final String title, subtitle;

  @override
  Widget build(BuildContext context) => _Pad(
    top: 26,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: Brand.title(22))),
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(fontSize: 14, color: Brand.inkSoft)),
        ],
      ),
    ),
  );
}

/// Two buttons under the search box: "Surprise me" (a random beach on the map) and
/// the "Find your beach" quiz. Side by side, or stacked when the text is very large.
class _QuickButtons extends StatelessWidget {
  const _QuickButtons();

  static void surprise(BuildContext context) {
    final all = BeachScope.of(context).beaches;
    // Never the same beach twice in a row.
    Beach pick;
    do {
      pick = all[_random.nextInt(all.length)];
    } while (all.length > 1 && pick.slug == _lastSurprise);
    _lastSurprise = pick.slug;
    mapRequests.value = MapRequest(beach: pick.slug);
    context.go('/map');
  }

  static final _random = math.Random();
  static String? _lastSurprise;

  @override
  Widget build(BuildContext context) {
    final big = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    final a = _button(context, Icons.casino_rounded, 'Surprise me', Brand.sunTint, () => surprise(context));
    final b = _button(
      context,
      Icons.auto_awesome_rounded,
      'Find your beach',
      Brand.lagoonTint,
      () => context.push('/quiz'),
    );
    return big
        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 10), b])
        : Row(
            children: [
              Expanded(child: a),
              const SizedBox(width: 10),
              Expanded(child: b),
            ],
          );
  }

  Widget _button(BuildContext context, IconData icon, String label, Color tint, VoidCallback onTap) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: Brand.card(color: tint, shadow: 2, radius: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: Brand.ink),
              const SizedBox(width: 8),
              Flexible(
                child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Looks like a search box; tapping it opens the Search tab with the keyboard up.
class _SearchBox extends StatelessWidget {
  const _SearchBox();

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Search beaches',
    excludeSemantics: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        searchFocusRequests.value++;
        context.go('/search');
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: Brand.card(shadow: 3, radius: 16),
        child: Row(
          children: [
            Icon(Icons.search_rounded, color: Brand.ink),
            SizedBox(width: 10),
            Expanded(
              child: Text('Search a beach, town or region', style: TextStyle(fontSize: 16, color: Brand.inkSoft)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Big swipeable photo cards for this week's picks. Slides on by itself every 5 seconds,
/// except while your finger is on it or when Reduce Motion is on.
class _WeekCarousel extends StatefulWidget {
  const _WeekCarousel({required this.beaches});
  final List<Beach> beaches;

  @override
  State<_WeekCarousel> createState() => _WeekCarouselState();
}

class _WeekCarouselState extends State<_WeekCarousel> {
  // Start far into an endless strip so it can be swiped either way.
  late final _pages = PageController(initialPage: widget.beaches.length * 500);
  Timer? _timer;
  int _page = 0;
  bool _held = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_held || !mounted || !_pages.hasClients || MediaQuery.disableAnimationsOf(context)) return;
      // Only move while this card is on screen (TickerMode is off in hidden tabs).
      if (!TickerMode.valuesOf(context).enabled) return;
      _pages.nextPage(duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.beaches;
    if (list.isEmpty) return const SizedBox.shrink();
    final width = MediaQuery.sizeOf(context).width;
    final phone = Brand.isPhone(context);
    // Taller with bigger text, so the name and place always fit on the photo.
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.2);
    final height = (phone ? 300.0 : 360.0) + (scale - 1) * 120;
    return Column(
      children: [
        Listener(
          onPointerDown: (_) => _held = true,
          onPointerUp: (_) => _held = false,
          onPointerCancel: (_) => _held = false,
          child: SizedBox(
            height: height,
            child: PageView.builder(
              controller: _pages,
              padEnds: true,
              // Swipe with a mouse too (web), not just a finger.
              scrollBehavior: ScrollConfiguration.of(context).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
              onPageChanged: (i) => setState(() => _page = i % list.length),
              itemBuilder: (context, i) {
                final b = list[i % list.length];
                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: phone ? 16 : math.max(16, (width - 900) / 2)),
                  child: _WeekCard(beach: b, rank: i % list.length + 1, of: list.length),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Dots: which pick you're on.
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < list.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 20 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == _page ? Brand.ocean : Brand.ink.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One "Beach of the week": full photo, a dark fade at the bottom for the words,
/// the photo credit (its license requires it), and the beach's name and place.
class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.beach, required this.rank, required this.of});
  final Beach beach;
  final int rank, of;

  @override
  Widget build(BuildContext context) {
    final b = beach;
    final repo = BeachScope.of(context);
    final photo = b.photos.isEmpty ? null : b.photos.first;
    return Semantics(
      button: true,
      label: 'Beach of the week, $rank of $of: ${b.name}, ${repo.placeOf(b)}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => openBeach(context, b.slug),
        child: Container(
          decoration: Brand.card(shadow: 5, radius: 24),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (photo != null)
                Image.asset(photo.asset, fit: BoxFit.cover, cacheWidth: 1200, errorBuilder: (_, _, _) => _scene(b))
              else
                _scene(b),
              // Fade to dark at the bottom so white text reads on any photo.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [.35, 1],
                    colors: [Color(0x00000000), Color(0xC0172220)],
                  ),
                ),
              ),
              // Top: the "Beach of the week" badge on the left, Directions on the right.
              // Both shrink a little rather than overlap at big text sizes.
              Positioned(
                left: 14,
                right: 14,
                top: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: Brand.card(color: Brand.orange, shadow: 2, radius: 999),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.wb_sunny_rounded, size: 16, color: Brand.onAccent),
                              SizedBox(width: 6),
                              Text(
                                'Beach of the week',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Brand.onAccent),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: DirectionsButton(beach: b, onDark: true, small: true),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tagline(b.tag),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Brand.yellow),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      b.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Brand.title(28, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.place_rounded, size: 16, color: Colors.white),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${b.area} · ${repo.placeOf(b)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    if (photo != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        photo.credit,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10, color: Colors.white.withValues(alpha: .8)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _scene(Beach b) => ClipRect(
    child: FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: 600,
        child: BeachScene(palette: b.color, view: 0, label: b.name),
      ),
    ),
  );
}

/// "THE PRASLIN STAR" → "The Praslin star" (no shouty capitals in the design).
/// Names and abbreviations in the taglines keep their capitals.
String tagline(String s) {
  const keep = {
    'LBI': 'LBI',
    'USA': 'USA',
    'PRASLIN': 'Praslin',
    'SYDNEY': 'Sydney',
    'KEYS': 'Keys',
    'VICTORIAN': 'Victorian',
  };
  final words = s.split(' ');
  return [
    for (var i = 0; i < words.length; i++)
      keep[words[i]] ??
          (i == 0 && words[i].isNotEmpty ? words[i][0] + words[i].substring(1).toLowerCase() : words[i].toLowerCase()),
  ].join(' ');
}

/// One icon and colour per activity filter.
final _activityLook = {
  'Calm swimming': (Icons.pool_rounded, Brand.lagoonTint),
  'Snorkeling': (Icons.scuba_diving_rounded, Brand.sunTint),
  'Surf spots': (Icons.surfing_rounded, Brand.coralTint),
  'Quiet escapes': (Icons.self_improvement_rounded, Brand.sandTint),
  'Boardwalk fun': (Icons.attractions_rounded, Brand.coralTint),
  'Nature & wildlife': (Icons.forest_rounded, Brand.lagoonTint),
};

/// Activity tiles, 2 across on phones (3 on wide screens). Each opens the map filtered.
class _ActivityGrid extends StatelessWidget {
  const _ActivityGrid({required this.filters});
  final List<BeachFilter> filters;

  @override
  Widget build(BuildContext context) {
    final repo = BeachScope.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final cols = box.maxWidth > 700 ? 3 : 2;
        // Rows of tiles; tiles in the same row share the height of the tallest.
        return Column(
          children: [
            for (var i = 0; i < filters.length; i += cols)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var j = i; j < i + cols; j++) ...[
                        if (j > i) const SizedBox(width: 10),
                        Expanded(
                          child: j < filters.length
                              ? _ActivityTile(filter: filters[j], count: repo.beaches.where(filters[j].matches).length)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.filter, required this.count});
  final BeachFilter filter;
  final int count;

  @override
  Widget build(BuildContext context) {
    final look = _activityLook[filter.label] ?? (Icons.beach_access_rounded, Brand.sandTint);
    return Semantics(
      button: true,
      label: '${filter.label}, $count beaches. Opens the map.',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => HomeScreen.openMap(context, filter: filter.label),
          child: Ink(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            decoration: Brand.card(shadow: 2.5),
            // Icon on top, words underneath: the name gets the tile's full width, so
            // "Boardwalk fun" or "Nature & wildlife" stay on one line instead of breaking.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: look.$2, shape: BoxShape.circle),
                  child: Icon(look.$1, size: 22, color: Brand.ink),
                ),
                const SizedBox(height: 10),
                Text(
                  filter.label,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, height: 1.2),
                ),
                const SizedBox(height: 2),
                Text('$count beaches', style: TextStyle(fontSize: 13, color: Brand.inkSoft)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Big teal card with little sandcastles on sand islands: "Explore the map".
class _MapCard extends StatelessWidget {
  const _MapCard({required this.count, required this.regions});
  final int count, regions;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Explore the map: $count beaches in $regions regions',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: () => HomeScreen.openMap(context),
      child: Container(
        decoration: Brand.card(color: Brand.water, shadow: 4, radius: 24),
        clipBehavior: Clip.antiAlias,
        child: CustomPaint(
          painter: const _IslandsPainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 112), // room for the islands drawn above the words
                // White words on the dark teal sea (same colour as the map).
                Text('Explore the map', style: Brand.title(24, color: Colors.white)),
                const SizedBox(height: 2),
                Text(
                  '$count beaches · tap a sandcastle to open one',
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  decoration: Brand.card(color: Brand.paper, shadow: 2, radius: 999),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Open map',
                        style: TextStyle(color: Brand.ink, fontWeight: FontWeight.w800),
                      ),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward_rounded, size: 18, color: Brand.ink),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Sand islands with sandcastles, in the top-right of the map card.
class _IslandsPainter extends CustomPainter {
  const _IslandsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sand = Paint()..color = Brand.sand;
    final edge = Paint()
      ..color = Brand.mapInk.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    // Light ripples on the water.
    final ripple = Paint()
      ..color = Colors.white.withValues(alpha: .25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < 3; i++) {
      final y = 26.0 + i * 24;
      final path = Path()..moveTo(18, y);
      for (var x = 18.0; x < size.width * .38; x += 24) {
        path.relativeQuadraticBezierTo(6, -5, 12, 0);
        path.relativeQuadraticBezierTo(6, 5, 12, 0);
      }
      canvas.drawPath(path, ripple);
    }
    final islands = [
      (Offset(size.width - 78, 50), 50.0, 25.0),
      (Offset(size.width - 186, 86), 34.0, 16.0),
      (Offset(size.width - 34, 106), 26.0, 13.0),
    ];
    for (final (c, rx, ry) in islands) {
      final r = Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);
      canvas.drawOval(r, sand);
      canvas.drawOval(r, edge);
    }
    // A castle standing on each island (the castle drawing is 52 × 56 units, base 50 down).
    for (final (c, _, ry) in islands) {
      final k = ry / 24;
      canvas.save();
      canvas.translate(c.dx - 26 * k, c.dy + ry * .3 - 50 * k);
      const SandcastlePainter().paint(canvas, Size(52 * k, 56 * k));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_IslandsPainter old) => true; // colours can change (night mode)
}

/// "Best in (month)": small photo cards with the typical water temperature and rain.
class _BestRow extends StatelessWidget {
  const _BestRow({required this.picks});
  final List<({Beach beach, MonthConditions month})> picks;

  @override
  Widget build(BuildContext context) {
    final t = MediaQuery.textScalerOf(context);
    const w = 170.0;
    // Photo + name + one info line (two at big text sizes) + padding. The name gets a second
    // line only if one of the names really needs it, so short names don't leave a gap.
    int linesFor(String text, double size, FontWeight weight) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: TextStyle(fontFamily: Brand.font, fontSize: size, fontWeight: weight)),
        textDirection: TextDirection.ltr,
        textScaler: t,
        maxLines: 2,
      )..layout(maxWidth: w - 20);
      return tp.computeLineMetrics().length.clamp(1, 2);
    }

    final nameLines = picks.map((p) => linesFor(p.beach.name, 14, FontWeight.w800)).fold(1, (a, b) => a > b ? a : b);
    final infoLines = picks
        .map((p) => linesFor('Water ${p.month.waterF}°F · ${rainWords(p.month.rainIn)}', 13, FontWeight.w700))
        .fold(1, (a, b) => a > b ? a : b);
    final h = 104 + 8 + t.scale(14) * 1.3 * nameLines + 4 + t.scale(13) * 1.35 * infoLines + 14 + 8;
    return SizedBox(
      height: h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: picks.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final b = picks[i].beach;
          final m = picks[i].month;
          return Semantics(
            button: true,
            label: '${b.name}: water about ${m.waterF} degrees, ${rainWords(m.rainIn)}',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => openBeach(context, b.slug),
              child: Container(
                width: w,
                decoration: Brand.card(shadow: 3),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 104,
                      width: w,
                      child: _Thumb(beach: b),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                      child: Text(
                        b.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, height: 1.25),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
                      child: Text(
                        'Water ${m.waterF}°F · ${rainWords(m.rainIn)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: Brand.ocean, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A beach's first photo (or its illustration), cropped to fill.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.beach});
  final Beach beach;

  @override
  Widget build(BuildContext context) {
    final scene = ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: 300,
          child: BeachScene(palette: beach.color, view: 1, label: beach.name),
        ),
      ),
    );

    if (beach.photos.isEmpty) return scene;
    return Image.asset(
      beach.photos.first.asset,
      fit: BoxFit.cover,
      cacheWidth: 400,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => scene,
    );
  }
}

/// One card per region; tapping flies the map there.
class _RegionRow extends StatelessWidget {
  const _RegionRow();

  @override
  Widget build(BuildContext context) {
    final repo = BeachScope.of(context);
    final t = MediaQuery.textScalerOf(context);
    final h = 96 + t.scale(15) * 1.3 + t.scale(13) * 1.3 + 20;
    final regions = repo.regions.values.toList();
    return SizedBox(
      height: h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: regions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final r = regions[i];
          final inRegion = repo.beaches.where((b) => b.region == r.id).toList();
          // Prefer a beach with a real photo for the cover.
          final cover = inRegion.firstWhere((b) => b.photos.isNotEmpty, orElse: () => inRegion.first);
          return Semantics(
            button: true,
            label: '${r.name}, ${inRegion.length} beaches. Opens the map there.',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => HomeScreen.openMap(context, region: r.id),
              child: Container(
                width: 150,
                decoration: Brand.card(shadow: 3),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 88, width: 150, child: _Thumb(beach: cover)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                      child: Text(
                        r.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
                      child: Text(
                        inRegion.length == 1 ? '1 beach' : '${inRegion.length} beaches',
                        style: TextStyle(fontSize: 13, color: Brand.inkSoft),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
