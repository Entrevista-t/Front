// The app opened in the demo; one file, because the router and the mode live as long as the page.
import 'package:app/main.dart';
import 'package:app/screens/faq_screen.dart';
import 'package:app/screens/home_screen.dart';
import 'package:app/screens/privacy_policy_screen.dart';
import 'package:app/screens/results_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/services/web_bridge_stub.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the demo has its own pages, and leaving it loads the page again', (t) async {
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    t.binding.platformDispatcher.defaultRouteNameTestValue = '/demo/home';
    addTearDown(t.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    SharedPreferences.setMockInitialValues({});
    final asked = <String>[];
    ApiService.httpClient = MockClient((r) async {
      asked.add(r.url.path);
      return http.Response('{}', 401);
    });
    ApiService.demo = true; // main() reads it from the address

    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 150));
      }
    }

    await t.pumpWidget(const EntrevistatApp());
    await settle();
    expect(find.byType(HomeScreen), findsOneWidget);
    final router = GoRouter.of(t.element(find.byType(HomeScreen)));
    Future<void> opens(String address, Type screen, [String? endsAt]) async {
      router.go(address);
      await settle();
      expect(find.byType(screen), findsOneWidget, reason: address);
      expect('${router.routerDelegate.currentConfiguration.uri}', endsAt ?? address);
    }

    await opens('/demo/faq', FaqScreen);
    await opens('/demo/privacy', PrivacyPolicyScreen);
    await opens('/demo', HomeScreen, '/demo/home');
    await opens('/demo/results/1', ResultsScreen);
    final report = t.state(find.byType(ResultsScreen));
    await opens('/demo/results/1?tab=veu', ResultsScreen);
    expect(t.state(find.byType(ResultsScreen)), same(report));
    await opens('/demo/results/3', ResultsScreen);
    expect(t.state(find.byType(ResultsScreen)), isNot(same(report)));
    await opens('/demo/nope', HomeScreen, '/demo/home');
    expect(reloadedAt, isNull);

    await opens('/demo/results/2', ResultsScreen); // never ready
    router.go('/landing');
    await settle();
    expect(reloadedAt, '/landing');
    expect(find.byType(ResultsScreen), findsOneWidget, reason: 'the old page stays until the browser replaces it');
    router.go('/faq');
    await t.pump(const Duration(seconds: 70)); // longer than the report waits
    expect(reloadedAt, '/faq', reason: 'the browser drops a waiting reload when the address changes');
    expect(find.byType(ResultsScreen), findsOneWidget);
    expect(ApiService.demo, isTrue);
    expect(asked, isEmpty);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
