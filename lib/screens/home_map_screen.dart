import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:latlong2/latlong.dart';

import '../models/beach.dart';
import '../models/beach_filter.dart';
import '../services/beach_scope.dart';
import '../services/map_tiles.dart';
import '../services/best_this_month.dart';
import '../services/directions.dart';
import '../widgets/basemap_layers.dart';
import '../widgets/beach_scene.dart';
import '../services/navigation_requests.dart';
import '../widgets/beach_list_row.dart';
import '../widgets/brand.dart';
import '../widgets/brand_sheet.dart';
import '../widgets/castle_layer.dart';
import '../widgets/site_chrome.dart';
import '../widgets/tide_transition.dart';

/// The Map tab: the map fills the screen under the awning, with filter chips floating
/// at the top and region chips at the bottom. Tapping a castle opens a small card
/// (swipe for the next beach; tap it to open the beach page). Tapping a numbered castle lists the
/// beaches in it (two taps to any beach). The Home tab can open it with a filter
/// switched on or a region in view (see [mapRequests]).
class HomeMapScreen extends StatefulWidget {
  const HomeMapScreen({super.key});

  @override
  State<HomeMapScreen> createState() => _HomeMapScreenState();
}

class _HomeMapScreenState extends State<HomeMapScreen> with SingleTickerProviderStateMixin {
  final _map = MapController();
  late final _fly = AnimationController(vsync: this);
  final _cards = PageController();
  BeachFilter _filter = BeachFilter.all;
  String? _region; // region chip that's on (null = World)
  Beach? _selected; // beach whose card is showing
  List<Beach> _cardOrder = const []; // the beaches the card swipes through
  bool _touched = false;
  bool _ready = false;

  /// Zoomed in close (town level): the card then offers Directions.
  bool _closeUp = false;
  static const _closeUpZoom = 9.5; // town level (a hair under 10, so zooming in to 10 always counts)

  /// Space the awning + filter chips take at the top, and the cards/chips/credits at the bottom.
  double _topInset = 0, _bottomInset = 0;

  // Current fly-to animation.
  LatLng _fromC = const LatLng(0, 0), _toC = const LatLng(0, 0);
  double _fromZ = 0, _toZ = 0;
  double _dip = 0; // how far to zoom out mid-flight on long hops (e.g. Jersey → Hawaiʻi)

  List<Beach> get _beaches => BeachScope.of(context).beaches;
  List<Beach> get _shown => _beaches.where(_filter.matches).toList();

  @override
  void initState() {
    super.initState();
    // If MapTiler refuses the key, redraw with the built-in map.
    MapTiles.checkKey().then((changed) {
      if (changed && mounted) setState(() {});
    });
    mapRequests.addListener(_handleRequest);
    _fly.addListener(() {
      final t = Curves.easeInOutCubic.transform(_fly.value);
      _map.move(
        LatLng(
          _fromC.latitude + (_toC.latitude - _fromC.latitude) * t,
          _fromC.longitude + (_toC.longitude - _fromC.longitude) * t,
        ),
        _fromZ + (_toZ - _fromZ) * t - _dip * math.sin(math.pi * _fly.value),
      );
    });
  }

  @override
  void dispose() {
    mapRequests.removeListener(_handleRequest);
    _fly.dispose();
    _cards.dispose();
    super.dispose();
  }

  /// Camera that fits [list] inside the free area, leaving room for castles and name tags.
  ({LatLng center, double zoom}) _fitTarget(List<Beach> list, {double? maxZoom}) {
    if (list.isEmpty) list = _beaches;
    final bottom = _bottomInset;
    final fit = CameraFit.coordinates(
      coordinates: [for (final b in list) LatLng(b.lat, b.lon)],
      // Room around the edges for castles and their name tags (and the zoom buttons).
      padding: Brand.isPhone(context)
          ? EdgeInsets.fromLTRB(40, _topInset + 44, 60, bottom + 16) // right: clear of the zoom buttons
          : EdgeInsets.fromLTRB(70, _topInset + 50, 100, bottom + 40),
      maxZoom: maxZoom ?? (list.length > 1 ? 16 : 13), // one castle gets a neighbourhood view
    ).fit(_map.camera);
    return (center: fit.center, zoom: fit.zoom);
  }

  void _flyTo(LatLng center, double zoom, {int ms = 650}) {
    final cam = _map.camera;
    zoom = zoom.clamp(1.0, 18.0);
    if (MediaQuery.disableAnimationsOf(context)) {
      _map.move(center, zoom);
      return;
    }
    _fromC = cam.center;
    _fromZ = cam.zoom;
    _toC = center;
    _toZ = zoom;
    // Long hop: zoom out on the way so you can see where you're going, like a plane taking off.
    final lowZ = math.min(_fromZ, _toZ);
    final apart = (cam.projectAtZoom(_fromC, lowZ) - cam.projectAtZoom(_toC, lowZ)).distance;
    final view = cam.nonRotatedSize.shortestSide;
    _dip = apart > view * .6 ? (math.log(apart / (view * .6)) / math.ln2).clamp(0.0, 6.0) : 0.0;
    if (_dip > 0) ms = math.max(ms, 1100);
    _fly
      ..duration = Duration(milliseconds: ms)
      ..forward(from: 0);
  }

  void _flyToFit(List<Beach> list) {
    final t = _fitTarget(list);
    _flyTo(t.center, t.zoom);
  }

  void _setFilter(BeachFilter f) {
    setState(() => _filter = f);
    final shown = _shown;
    if (shown.isNotEmpty) _flyToFit(shown);
  }

  /// The Home tab asked for a filter or a region: switch it on and fly there.
  /// (If the map isn't drawn yet, this runs again once it is.)
  void _handleRequest() {
    final r = mapRequests.value;
    if (r == null || !_ready || !mounted) return;
    mapRequests.value = null;
    setState(() => _touched = true);
    if (r.filter != null) {
      final all = [BeachFilter.all, ...BeachFilter.activities, ...BeachFilter.amenities];
      _setFilter(all.firstWhere((f) => f.label == r.filter, orElse: () => BeachFilter.all));
    } else if (r.region != null) {
      setState(() => _filter = BeachFilter.all);
      _setRegion(r.region);
    } else if (r.beach != null) {
      final b = BeachScope.of(context).bySlug(r.beach!);
      if (b == null) return;
      setState(() {
        _filter = BeachFilter.all; // make sure its castle is showing
        _region = null;
      });
      _select(b, zoom: 9);
    }
  }

  /// A list of beaches in a panel; tapping one closes the panel and opens the beach.
  void _showList(String title, String subtitle, List<Beach> list, {Widget? top}) {
    final repo = BeachScope.of(context);
    showBrandSheet(
      context,
      title: title,
      subtitle: subtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?top,
          for (final b in list)
            BeachListRow(
              beach: b,
              subtitle: '${b.area} · ${repo.placeOf(b)}',
              onTap: () {
                Navigator.of(context).pop();
                openBeach(context, b.slug);
              },
            ),
        ],
      ),
    );
  }

  /// A numbered castle: list its beaches (one more tap opens any of them),
  /// with a button to zoom in on them instead.
  void _openCluster(List<Beach> members, double spreadPx) {
    setState(() => _touched = true);
    _showList(
      '${members.length} beaches here',
      'Tap one to open it',
      members,
      top: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              _zoomToCluster(members, spreadPx);
            },
            icon: const Icon(Icons.zoom_in_rounded, color: Brand.ocean),
            label: const Text(
              'Zoom in on the map instead',
              style: TextStyle(fontWeight: FontWeight.w700, color: Brand.ocean),
            ),
          ),
        ),
      ),
    );
  }

  /// Zoom in just far enough for a cluster's castles to stand apart.
  void _zoomToCluster(List<Beach> members, double spreadPx) {
    setState(() => _touched = true);
    final factor = math.min(8.0, math.max(1.6, 150 / math.max(spreadPx, 1)));
    final lat = members.fold(0.0, (s, b) => s + b.lat) / members.length;
    final lon = members.fold(0.0, (s, b) => s + b.lon) / members.length;
    _flyTo(LatLng(lat, lon), _map.camera.zoom + math.log(factor) / math.ln2, ms: 800);
  }

  /// Region chip tapped (null = the whole world): fly there and close any open card.
  void _setRegion(String? region) {
    setState(() {
      _region = region;
      _selected = null;
      _touched = true;
    });
    final list = region == null ? _shown : _beaches.where((b) => b.region == region).toList();
    final inFilter = list.where(_filter.matches).toList();
    _flyToFit(inFilter.isNotEmpty ? inFilter : list);
  }

  /// The beaches the card can swipe through: those on the map, the open beach's region first.
  List<Beach> get _cardBeaches {
    final shown = _shown;
    if (_selected == null) return shown;
    final region = _selected!.region;
    return [...shown.where((b) => b.region == region), ...shown.where((b) => b.region != region)];
  }

  /// A castle was tapped: open its card and slide the map so the castle sits above it.
  void _select(Beach b, {bool fromSwipe = false, double? zoom}) {
    final keepOrder = fromSwipe ? _cardOrder : null;
    setState(() {
      _selected = b;
      _touched = true;
      _cardOrder = keepOrder ?? _cardBeaches;
    });
    if (!fromSwipe) {
      final i = _cardOrder.indexWhere((x) => x.slug == b.slug);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_cards.hasClients && i >= 0) _cards.jumpToPage(i);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Keep the zoom (at least close enough to see the coast) and slide the castle into the clear.
      final z = zoom ?? math.max(_map.camera.zoom, 6.0);
      final t = _fitTarget([b], maxZoom: z);
      _flyTo(t.center, z);
    });
  }

  void _closeCard() {
    if (_selected != null) setState(() => _selected = null);
  }

  @override
  Widget build(BuildContext context) {
    final phone = Brand.isPhone(context);
    final repo = BeachScope.of(context);
    final tiles = MapTiles.current;
    final textScale = MediaQuery.textScalerOf(context);
    final shown = _shown;
    final safeTop = MediaQuery.paddingOf(context).top;
    // What floats over the map, so "fit these beaches" leaves them in the clear part.
    // Top: the awning (logo pill) and the filter chips. Bottom: region chips or the beach card, and the credits.
    _topInset = safeTop + 10 + textScale.scale(22) + 16 + 20 + 8 + textScale.scale(14) * 1.4 + 16 + 8;
    final creditsH = math.max(16.0, textScale.scale(11) * 1.25) + 8;
    final cardH = _BeachCard.heightFor(context);
    final regionsH = textScale.scale(14) * 1.4 + 16 + 20;
    _bottomInset = creditsH + (_selected != null ? cardH + 16 : regionsH);

    return Title(
      title: 'Map · Shore Thing',
      color: Brand.ink,
      child: Scaffold(
        backgroundColor: Brand.water,
        body: Stack(
          children: [
            Positioned.fill(
              child: Listener(
                onPointerDown: (_) {
                  if (!_touched) setState(() => _touched = true);
                  _fly.stop();
                },
                child: FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    backgroundColor: Brand.water,
                    initialCameraFit: CameraFit.coordinates(
                      coordinates: [for (final b in repo.beaches) LatLng(b.lat, b.lon)],
                      padding: const EdgeInsets.all(80),
                    ),
                    minZoom: 1,
                    maxZoom: 18,
                    onTap: (_, _) => _closeCard(),
                    onPositionChanged: (camera, _) {
                      final close = camera.zoom >= _closeUpZoom;
                      if (close != _closeUp) setState(() => _closeUp = close);
                    },
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                    onMapReady: () => WidgetsBinding.instance.addPostFrameCallback((_) {
                      // Re-fit once the map knows its real size.
                      final t = _fitTarget(repo.beaches);
                      _map.move(t.center, t.zoom);
                      setState(() => _ready = true);
                      _handleRequest(); // e.g. "Snorkeling" tapped on Home before the map existed
                    }),
                  ),
                  children: [
                    // No MapTiler key (e.g. the shared web preview): draw the built-in map.
                    if (tiles.builtIn)
                      const BasemapLayers()
                    else
                      TileLayer(
                        urlTemplate: tiles.urlTemplate,
                        retinaMode: RetinaMode.isHighDensity(context), // sharper map on iPhone screens
                        userAgentPackageName: 'com.shorething.beach_finder',
                        tileBuilder: (context, tile, _) => ColorFiltered(colorFilter: tiles.tint, child: tile),
                      ),
                    if (_ready)
                      CastleLayer(
                        beaches: repo.beaches,
                        visible: {for (final b in shown) b.slug},
                        selected: _selected?.slug,
                        onBeachTap: _select,
                        onClusterTap: _openCluster,
                      ),
                  ],
                ),
              ),
            ),
            // Top: the awning hanging over the map, then the filter chips floating on it.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Column(
                children: [
                  const TopBar(leading: Logo(onStripes: true), overMap: true),
                  _FilterBar(
                    phone: phone,
                    filters: [
                      for (final f in [BeachFilter.all, ...BeachFilter.activities, ...BeachFilter.amenities])
                        // A chip that would show an empty map isn't worth a tap.
                        if (repo.beaches.any(f.matches)) f,
                    ],
                    selected: _filter,
                    onFilter: (f) {
                      setState(() {
                        _selected = null;
                        _region = null;
                      });
                      _setFilter(f);
                    },
                  ),
                ],
              ),
            ),
            if (shown.isEmpty)
              Positioned(
                top: _topInset,
                left: 12,
                right: 12,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: Brand.card(color: Colors.white, shadow: 3),
                    child: Text(
                      'None of our beaches are listed for “${_filter.label}” yet.',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            // Zoom controls, on the right above whatever is at the bottom.
            Positioned(
              right: 14,
              top: phone ? null : _topInset,
              bottom: phone ? _bottomInset + 12 : null,
              child: Column(
                children: [
                  _RoundButton(
                    Icons.add_rounded,
                    'Zoom in',
                    () => _flyTo(_map.camera.center, _map.camera.zoom + 1, ms: 350),
                  ),
                  const SizedBox(height: 7),
                  _RoundButton(
                    Icons.remove_rounded,
                    'Zoom out',
                    () => _flyTo(_map.camera.center, _map.camera.zoom - 1, ms: 350),
                  ),
                  const SizedBox(height: 7),
                  _RoundButton(Icons.public_rounded, 'Show the whole world', () => _setRegion(null)),
                ],
              ),
            ),
            // Bottom: the beach card (after tapping a castle) or the region chips, then the credits.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0, .15), end: Offset.zero).animate(a),
                        child: child,
                      ),
                    ),
                    child: _selected != null
                        ? SizedBox(
                            key: const ValueKey('card'),
                            height: cardH + 16,
                            child: PageView.builder(
                              controller: _cards,
                              // Swipe with a mouse too (web), not just a finger.
                              scrollBehavior: ScrollConfiguration.of(context)
                                  .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
                              itemCount: _cardOrder.length,
                              onPageChanged: (i) => _select(_cardOrder[i], fromSwipe: true),
                              itemBuilder: (context, i) => Padding(
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                                child: _BeachCard(beach: _cardOrder[i], onClose: _closeCard, directions: _closeUp),
                              ),
                            ),
                          )
                        : _RegionBar(
                            key: const ValueKey('regions'),
                            regions: repo.regions.values.toList(),
                            selected: _region,
                            onRegion: _setRegion,
                          ),
                  ),
                  // Required credits (and MapTiler's logo, on its free plan).
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                      decoration: BoxDecoration(
                        color: Brand.paper.withValues(alpha: .85),
                        borderRadius: const BorderRadius.only(topLeft: Radius.circular(8)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (tiles.usesMapTiler) ...[
                            Semantics(
                              label: 'MapTiler',
                              child: SvgPicture.asset('assets/images/brand/maptiler-logo.svg', height: 16),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Text(tiles.credit, style: const TextStyle(fontSize: 11)),
                        ],
                      ),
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

/// Region chips floating along the bottom of the map: "World", then each region.
class _RegionBar extends StatelessWidget {
  const _RegionBar({super.key, required this.regions, required this.selected, required this.onRegion});
  final List<Region> regions;
  final String? selected;
  final ValueChanged<String?> onRegion;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
    child: Row(
      children: [
        _chip('World', selected == null, () => onRegion(null), icon: Icons.public_rounded),
        for (final r in regions) _chip(r.name, selected == r.id, () => onRegion(r.id)),
      ],
    ),
  );

  Widget _chip(String label, bool on, VoidCallback tap, {IconData? icon}) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: Semantics(
      button: true,
      selected: on,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: on ? Brand.card(color: Brand.ink, shadow: 3, radius: 999) : Brand.card(shadow: 3, radius: 999),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: on ? Colors.white : Brand.ink),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: on ? Colors.white : Brand.ink),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The card that slides up when you tap a castle: photo, name, place, this month's
/// typical water and rain, and a "View beach" button. Swipe sideways for the next beach.
class _BeachCard extends StatelessWidget {
  const _BeachCard({required this.beach, required this.onClose, this.directions = false});
  final Beach beach;
  final VoidCallback onClose;

  /// Show a Directions button too (only when zoomed in close on the map).
  final bool directions;

  /// Card height: grows with the user's text size so nothing is cut off.
  static double heightFor(BuildContext context) {
    final t = MediaQuery.textScalerOf(context);
    final text =
        t.scale(17) * 1.25 * 2 +
        4 +
        t.scale(13.5) * 1.35 +
        6 +
        t.scale(13.5) * 1.35 * (t.scale(1) > 1.2 ? 2 : 1) +
        10 +
        t.scale(14) * 1.3 +
        16;
    return math.max(132.0, text + 24);
  }

  @override
  Widget build(BuildContext context) {
    final b = beach;
    final repo = BeachScope.of(context);
    final m = b.monthly.length == 12 ? b.monthly[DateTime.now().month - 1] : null;
    final photo = b.photos.isEmpty ? null : b.photos.first;
    return Semantics(
      container: true,
      label: b.name,
      child: GestureDetector(
        onTap: () => openBeach(context, b.slug),
        child: Container(
          decoration: Brand.card(shadow: 6, radius: 22),
          clipBehavior: Clip.antiAlias,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 112,
                child: photo == null
                    ? ClipRect(
                        // Keep the drawing inside its box (it's wider than the box before cropping).
                        child: FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: 300,
                            child: BeachScene(palette: b.color, view: 0, label: b.name),
                          ),
                        ),
                      )
                    : Image.asset(
                        photo.asset,
                        fit: BoxFit.cover,
                        cacheWidth: 300,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) => const ColoredBox(color: Brand.sand),
                      ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.25),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        repo.placeOf(b),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13.5, color: Brand.inkSoft),
                      ),
                      if (m != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${m.month}: water ${m.waterF}°F · ${rainWords(m.rainIn).toLowerCase()}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13.5, color: Brand.ocean, fontWeight: FontWeight.w700),
                        ),
                      ],
                      const Spacer(),
                      // Buttons scale down a little rather than spill out at big text sizes.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              decoration: Brand.card(color: Brand.ink, shadow: 0, radius: 999),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'View beach',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(Icons.arrow_forward_rounded, size: 16, color: Colors.white),
                                ],
                              ),
                            ),
                            if (directions) ...[const SizedBox(width: 6), DirectionsButton(beach: b, small: true)],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  tooltip: 'Close',
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded, color: Brand.inkSoft, size: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Strip of filter chips under the top bar. Scrolls sideways on phones, wraps on wide screens.
class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.phone, required this.filters, required this.selected, required this.onFilter});

  final bool phone;
  final List<BeachFilter> filters;
  final BeachFilter selected;
  final ValueChanged<BeachFilter> onFilter;

  @override
  Widget build(BuildContext context) {
    final chips = [for (final f in filters) _chip(f)];
    // No background: the chips float on the map.
    return SizedBox(
      width: double.infinity,
      child: phone
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Row(
                children: [for (final c in chips) Padding(padding: const EdgeInsets.only(right: 6), child: c)],
              ),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Wrap(spacing: 6, runSpacing: 6, children: chips),
            ),
    );
  }

  Widget _chip(BeachFilter f) {
    final on = f.label == selected.label;
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => onFilter(f),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: on ? Brand.card(color: Brand.orange, shadow: 2, radius: 999) : Brand.card(shadow: 3, radius: 999),
          child: Text(
            f.label,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Brand.ink),
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: Brand.card(shadow: 3, radius: 21),
        child: Icon(icon, size: 22, color: Brand.ink),
      ),
    ),
  );
}
