import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';

import 'router.dart';
import 'services/beach_repository.dart';
import 'services/beach_scope.dart';
import 'services/recent_searches.dart';
import 'services/settings_service.dart';
import 'widgets/brand.dart';
import 'widgets/wave_intro.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Clean web addresses (/beach/asbury-park instead of /#/beach/asbury-park).
  // HASH_URLS=true keeps addresses after a # (needed when hosted inside another page).
  if (!const bool.fromEnvironment('HASH_URLS')) usePathUrlStrategy();
  final repo = await BeachRepository.load();
  await SettingsService.instance.load(); // Light / Dark / Automatic, saved on the phone
  await RecentSearches.instance.load(); // beaches opened from Search before
  runApp(ShoreThingApp(repo: repo));
}

class ShoreThingApp extends StatefulWidget {
  ShoreThingApp({super.key, required this.repo, this.intro = true}) : router = buildRouter(repo);

  final BeachRepository repo;
  final GoRouter router;

  /// Play the wave intro on top of the first screen (tests turn it off).
  final bool intro;

  @override
  State<ShoreThingApp> createState() => _ShoreThingAppState();
}

/// Picks day or night colours: the Settings choice, or the iPhone's own Dark Mode when
/// the choice is "Automatic". Listens for both changing while the app is open.
class _ShoreThingAppState extends State<ShoreThingApp> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final _settings = SettingsService.instance.appearance;

  // Smooth day/night switch: a snapshot of the screen as it was, faded out on top of the
  // newly coloured screen (like the iPhone's own Dark Mode switch).
  final _screen = GlobalKey();
  ui.Image? _before;
  late final _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 350))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        setState(() {
          _before?.dispose();
          _before = null;
        });
      }
    });

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settings.addListener(_changed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings.removeListener(_changed);
    _fade.dispose();
    _before?.dispose();
    super.dispose();
  }

  // The iPhone switched Light/Dark (e.g. automatic at sunset).
  @override
  void didChangePlatformBrightness() => _changed();

  void _changed() {
    if (_dark != Brand.dark && !MediaQuery.disableAnimationsOf(context)) {
      // Photograph the screen before the colours change, then fade that photo away.
      final boundary = _screen.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null && boundary.hasSize) {
        try {
          _before?.dispose();
          _before = boundary.toImageSync(pixelRatio: View.of(context).devicePixelRatio);
          _fade.forward(from: 0);
        } catch (_) {
          _before = null; // no snapshot: just switch
        }
      }
    }
    setState(() {});
    // Redraw every widget on screen with the new colours (including ones that never
    // change on their own), without closing pages or losing scroll positions.
    void redraw(Element e) {
      e.markNeedsBuild();
      e.visitChildren(redraw);
    }

    (context as Element).visitChildren(redraw);
  }

  bool get _dark => switch (_settings.value) {
    Appearance.dark => true,
    Appearance.light => false,
    Appearance.automatic => WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark,
  };

  @override
  Widget build(BuildContext context) {
    Brand.dark = _dark;
    return BeachScope(
      repo: widget.repo,
      child: MaterialApp.router(
        title: 'Shore Thing',
        debugShowCheckedModeBanner: false,
        theme: Brand.theme(),
        themeAnimationDuration: Duration.zero, // the snapshot fade below does the animating
        routerConfig: widget.router,
        // The wave intro covers the app for its first 3 seconds while the map loads underneath.
        // When day/night switches, every screen redraws with the new colours (see _changed)
        // and the old look fades away on top.
        builder: (context, child) {
          final before = _before;
          final page = Stack(
            children: [
              RepaintBoundary(key: _screen, child: child!),
              if (before != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: FadeTransition(
                      opacity: ReverseAnimation(CurvedAnimation(parent: _fade, curve: Curves.easeOut)),
                      child: RawImage(image: before, fit: BoxFit.fill),
                    ),
                  ),
                ),
            ],
          );
          return widget.intro ? _IntroGate(child: page) : page;
        },
      ),
    );
  }
}

/// Shows [WaveIntro] over the app once, then removes it.
class _IntroGate extends StatefulWidget {
  const _IntroGate({required this.child});
  final Widget child;

  @override
  State<_IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<_IntroGate> {
  bool _showing = true;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      if (_showing) Positioned.fill(child: WaveIntro(onDone: () => setState(() => _showing = false))),
    ],
  );
}
