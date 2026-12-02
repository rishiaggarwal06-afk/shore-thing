import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';

import 'router.dart';
import 'services/beach_repository.dart';
import 'services/beach_scope.dart';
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
class _ShoreThingAppState extends State<ShoreThingApp> with WidgetsBindingObserver {
  final _settings = SettingsService.instance.appearance;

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
    super.dispose();
  }

  // The iPhone switched Light/Dark (e.g. automatic at sunset).
  @override
  void didChangePlatformBrightness() => _changed();

  void _changed() => setState(() {});

  bool get _dark => switch (_settings.value) {
    Appearance.dark => true,
    Appearance.light => false,
    Appearance.automatic =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark,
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
        routerConfig: widget.router,
        // The wave intro covers the app for its first 3 seconds while the map loads underneath.
        // KeyedSubtree: when day/night switches, every screen is rebuilt with the new colours
        // (the page you're on stays open).
        builder: (context, child) {
          final page = KeyedSubtree(key: ValueKey(Brand.dark), child: child!);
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
