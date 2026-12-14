import 'dart:io';

import 'package:beach_finder/main.dart';
import 'package:beach_finder/services/beach_repository.dart';
import 'package:beach_finder/screens/beach_detail_screen.dart';
import 'package:beach_finder/screens/home_map_screen.dart';
import 'package:beach_finder/screens/home_screen.dart';
import 'package:beach_finder/screens/settings_screen.dart';
import 'package:beach_finder/services/recent_searches.dart';
import 'package:beach_finder/services/settings_service.dart';
import 'package:beach_finder/widgets/beach_list_row.dart';
import 'package:beach_finder/widgets/brand.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:beach_finder/widgets/wave_intro.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Opens each page on an iPhone-sized screen at normal and large text sizes.
/// Text spilling out of its box throws an error, which fails the test.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Tests normally draw every letter as a wide square; load the app's real fonts so widths match a phone.
  setUpAll(() async {
    for (final (family, files) in [
      ('PlusJakartaSans', ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'].map((w) => 'assets/fonts/PlusJakartaSans-$w.ttf')),
      ('DejaVuSans', ['assets/fonts/DejaVuSans.ttf', 'assets/fonts/DejaVuSans-Bold.ttf']),
      ('MaterialIcons', ['${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']),
    ]) {
      final loader = FontLoader(family);
      for (final f in files) {
        final file = File(f);
        if (file.existsSync()) loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
      }
      await loader.load();
    }
  });

  for (final path in ['/', '/map', '/search', '/quiz', '/settings', '/beach/asbury-park', '/beach/myrtle-beach']) {
    testWidgets('$path fits on an iPhone at large text sizes', (tester) async {
      final repo = (await tester.runAsync(BeachRepository.load))!;
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      for (final scale in [1.0, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpWidget(ShoreThingApp(repo: repo, intro: false));
        await tester.pump();
        GoRouter.of(tester.element(find.byType(Scaffold).first)).go(path);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull, reason: '$path at text scale $scale');
        // Tests can't reach the internet, so beach pages show the typical-month fallback.
        if (path == '/beach/asbury-park') {
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(seconds: 10));
          }
          expect(find.text('Live forecast unavailable right now.'), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'fallback at text scale $scale');
        }
      }
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }

  Future<void> settle(WidgetTester tester, [int frames = 10]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('Home: a beach of the week opens its page, and Back returns Home', (tester) async {
    final repo = (await tester.runAsync(BeachRepository.load))!;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    for (final scale in [1.0, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpWidget(ShoreThingApp(repo: repo, intro: false));
      await settle(tester);
      expect(find.text('Where to today?'), findsOneWidget);
      // The top of the first card (its "Beach of the week" badge), which is on screen even at big text sizes.
      await tester.scrollUntilVisible(find.byType(PageView), 150, scrollable: find.byType(Scrollable).first);
      await tester.pump();
      await tester.tapAt(tester.getTopLeft(find.byType(PageView)) + const Offset(60, 40));
      await settle(tester, 30); // tide transition
      expect(find.byType(BeachDetailScreen), findsOneWidget);
      await tester.tap(find.text('Back'));
      await settle(tester);
      expect(find.byType(BeachDetailScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'text scale $scale');
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });

  testWidgets('Home: an activity tile opens the map with that filter on', (tester) async {
    final repo = (await tester.runAsync(BeachRepository.load))!;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ShoreThingApp(repo: repo, intro: false));
    await settle(tester);
    final tile = find.text('Snorkeling');
    await tester.scrollUntilVisible(tile, 200, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(tile);
    await settle(tester, 20);
    expect(find.byType(HomeMapScreen), findsOneWidget);
    // The Snorkeling chip is now the selected one.
    final selectedChip = find.ancestor(
      of: find.text('Snorkeling'),
      matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.selected == true),
    );
    expect(selectedChip, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Quiz: four taps give three beaches, at normal and large text', (tester) async {
    final repo = (await tester.runAsync(BeachRepository.load))!;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    for (final scale in [1.0, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpWidget(ShoreThingApp(repo: repo, intro: false));
      await settle(tester);
      GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/quiz');
      await settle(tester);
      for (final answer in ['Snorkeling', 'Friends', 'Jul', 'Anywhere']) {
        await tester.tap(find.text(answer));
        await settle(tester, 5);
      }
      expect(find.text('Your top 3'), findsOneWidget);
      expect(find.text('Best match'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'text scale $scale');
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });

  testWidgets('Settings: choosing Dark switches every screen to night colours', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final repo = (await tester.runAsync(BeachRepository.load))!;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(() => SettingsService.instance.appearance.value = Appearance.light);
    await tester.pumpWidget(ShoreThingApp(repo: repo, intro: false));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Settings'));
    await settle(tester);
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await settle(tester);
    expect(Brand.dark, isTrue);
    expect(find.byType(SettingsScreen), findsOneWidget); // still on the same page
    final bg = tester.widget<Scaffold>(find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scaffold)));
    expect(bg.backgroundColor ?? Theme.of(tester.element(find.byType(SettingsScreen))).scaffoldBackgroundColor,
        Brand.paper);
    await tester.tap(find.text('Light'));
    await settle(tester);
    expect(Brand.dark, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Search: no full list; a beach you open shows under Recent next time', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await RecentSearches.instance.clear();
    final repo = (await tester.runAsync(BeachRepository.load))!;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(RecentSearches.instance.clear);
    await tester.pumpWidget(ShoreThingApp(repo: repo, intro: false));
    await settle(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/search');
    await settle(tester);
    expect(find.byType(BeachListRow), findsNothing); // no list of every beach
    expect(find.text('Bondi'), findsOneWidget); // an example search to tap
    await tester.enterText(find.byType(TextField), 'bondi');
    await settle(tester);
    await tester.tap(find.text('Bondi Beach'));
    await settle(tester, 30);
    expect(find.byType(BeachDetailScreen), findsOneWidget);
    await tester.tap(find.text('Back'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '');
    await settle(tester);
    expect(find.text('Recent'), findsOneWidget);
    expect(find.widgetWithText(BeachListRow, 'Bondi Beach'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wave intro plays over the map, then goes away', (tester) async {
    final repo = (await tester.runAsync(BeachRepository.load))!;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ShoreThingApp(repo: repo));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(WaveIntro), findsOneWidget);
    // 3 s of intro, plus a moment for it to start once the first frames are drawn.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(WaveIntro), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
