import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/main.dart';
import 'package:app/screens/faq_screen.dart';
import 'package:app/screens/results_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/theme/motion.dart';
import 'package:app/widgets/dot_grid_background.dart';
import 'package:app/widgets/floating_glass_card.dart';

/// Both loops of this step, on their own.
Widget _loops(MotionNotifier motion, {bool disableAnimations = false, bool visible = true}) => MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
          child: MotionScope(
            notifier: motion,
            child: TickerMode(
              enabled: visible,
              child: const DotGridBackground(child: Center(child: FloatingGlassCard(child: Text('x')))),
            ),
          ),
        ),
      ),
    );

/// Whether anything still asks for frames a moment later.
Future<bool> _moving(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
  return tester.binding.hasScheduledFrame;
}

Future<void> _go(WidgetTester tester, String path) async {
  GoRouter.of(tester.element(find.byType(Scaffold).last)).go(path);
  await tester.pump(); // the redirect is asynchronous
  await tester.pump();
}

double _opacityOf(WidgetTester tester, Type screen) => tester
    .widget<FadeTransition>(find.ancestor(of: find.byType(screen), matching: find.byType(FadeTransition)).first)
    .opacity
    .value;

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiService.logout();
  });

  testWidgets('the loops run until motion is reduced, paused or out of sight', (tester) async {
    final motion = MotionNotifier();
    await tester.pumpWidget(_loops(motion));
    expect(await _moving(tester), isTrue);

    await tester.pumpWidget(_loops(motion, disableAnimations: true));
    expect(await _moving(tester), isFalse);

    await tester.pumpWidget(_loops(motion));
    expect(await _moving(tester), isTrue);

    motion.paused = true;
    expect(await _moving(tester), isFalse);

    motion.paused = false;
    expect(await _moving(tester), isTrue);

    await tester.pumpWidget(_loops(motion, visible: false));
    expect(await _moving(tester), isFalse);
  });

  testWidgets('with reduced motion the glows and the card are at rest in the first frame', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: const MediaQuery(
        data: MediaQueryData(size: Size(800, 600), disableAnimations: true),
        // A delay, or the card would be at rest anyway.
        child: DotGridBackground(child: Center(child: FloatingGlassCard(delay: Duration(seconds: 5), child: Text('x')))),
      ),
    ));
    final moved = tester.widgetList<Transform>(
        find.descendant(of: find.byType(DotGridBackground), matching: find.byType(Transform)));
    expect(moved, hasLength(3));
    for (final t in moved) {
      expect(t.transform.getTranslation().length, 0);
    }
  });

  testWidgets('each card goes round in its own time', (tester) async {
    Widget cards({bool disableAnimations = false}) => MaterialApp(
          theme: AppTheme.light(),
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: disableAnimations),
            child: const Column(children: [
              FloatingGlassCard(child: Text('a')),
              FloatingGlassCard(period: Duration(seconds: 24), child: Text('b')),
            ]),
          ),
        );
    double moved(String text) => tester
        .widget<Transform>(find.ancestor(of: find.text(text), matching: find.byType(Transform)).first)
        .transform
        .getTranslation()
        .length;

    await tester.pumpWidget(cards());
    await tester.pump(); // the loop starts to count from its first tick
    await tester.pump(const Duration(seconds: 22));
    expect(moved('a'), closeTo(0, .01));
    expect(moved('b'), greaterThan(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(cards(disableAnimations: true));
    expect([moved('a'), moved('b')], [0, 0]);
  });

  test('the theme and the pause are saved and read again', () async {
    EntrevistatApp.themeNotifier.setMode(ThemeMode.dark);
    EntrevistatApp.motionNotifier.paused = true;
    await pumpEventQueue();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_mode'), 'dark');
    expect(prefs.getBool('motion_paused'), isTrue);

    SharedPreferences.setMockInitialValues({'theme_mode': 'light', 'motion_paused': false});
    await EntrevistatApp.themeNotifier.load();
    await EntrevistatApp.motionNotifier.load();
    expect(EntrevistatApp.themeNotifier.mode, ThemeMode.light);
    expect(EntrevistatApp.motionNotifier.paused, isFalse);
  });

  testWidgets('a new screen fades in', (tester) async {
    await tester.pumpWidget(const EntrevistatApp());
    await tester.pump(const Duration(seconds: 2));
    await _go(tester, '/faq');
    await tester.pump(const Duration(milliseconds: 150));
    expect(_opacityOf(tester, FaqScreen), allOf(greaterThan(0), lessThan(1)));
    await tester.pump(const Duration(seconds: 1));
    expect(_opacityOf(tester, FaqScreen), 1);
    await _go(tester, '/landing');
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('with reduced motion a new screen is there at once and nothing loops', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const EntrevistatApp());
    await tester.pump(const Duration(seconds: 2));
    await _go(tester, '/faq');
    expect(_opacityOf(tester, FaqScreen), 1);
    await tester.pump(const Duration(seconds: 1));
    expect(await _moving(tester), isFalse);
    await _go(tester, '/landing');
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('another report is a new screen', (tester) async {
    final token = ['{"alg":"HS256"}', '{"sub":"1","exp":4102444800}', 'x']
        .map((part) => base64Url.encode(utf8.encode(part)).replaceAll('=', ''))
        .join('.');
    SharedPreferences.setMockInitialValues({'auth_token': token});
    ApiService.httpClient = MockClient((_) async => http.Response('{"detail":"no"}', 404));
    await tester.pumpWidget(const EntrevistatApp());
    await tester.pump(const Duration(seconds: 1));

    Future<State> open(String path) async {
      await _go(tester, path);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      return tester.state(find.byType(ResultsScreen));
    }

    final first = await open('/results/1');
    expect(await open('/results/3'), isNot(same(first)));
    await tester.pumpWidget(const SizedBox());
  });
}
