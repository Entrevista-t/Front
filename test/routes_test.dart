// The real app's routes, for a signed-in visitor; one file, because the router and the mode live as long as the page.
import 'dart:convert';

import 'package:app/main.dart';
import 'package:app/screens/faq_screen.dart';
import 'package:app/screens/home_screen.dart';
import 'package:app/screens/landing_screen.dart';
import 'package:app/screens/privacy_policy_screen.dart';
import 'package:app/screens/results_screen.dart';
import 'package:app/services/web_bridge_stub.dart';
import 'package:app/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the app has its pages, and going to the demo loads the page again', (t) async {
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final jwt = ['{"alg":"HS256"}', '{"sub":"1","exp":4102444800}', 'x']
        .map((s) => base64Url.encode(utf8.encode(s)).replaceAll('=', ''))
        .join('.');
    SharedPreferences.setMockInitialValues(
        {'auth_token': jwt, 'home_onboarding_shown': true, 'interview_onboarding_shown': true});
    ApiService.httpClient = MockClient((r) async =>
        http.Response(r.url.path == '/usuarios/me' ? '{"id":1,"nom":"Real","email":"r@x.cat"}' : '[]', 200));

    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 150));
      }
    }

    await t.pumpWidget(const EntrevistatApp());
    await settle();
    final router = GoRouter.of(t.element(find.byType(Scaffold).first));
    Future<void> opens(String address, Type screen, [String? endsAt]) async {
      router.go(address);
      await settle();
      t.takeException(); // the mocked report has no body
      expect(find.byType(screen), findsOneWidget, reason: address);
      expect('${router.routerDelegate.currentConfiguration.uri}', endsAt ?? address);
    }

    await opens('/home', HomeScreen);
    await opens('/landing', HomeScreen, '/home');
    await opens('/faq', FaqScreen);
    await opens('/privacy', PrivacyPolicyScreen);
    await opens('/results/1', ResultsScreen);
    final report = t.state(find.byType(ResultsScreen));
    await opens('/results/1?tab=veu', ResultsScreen);
    expect(t.state(find.byType(ResultsScreen)), same(report));
    await opens('/results/3', ResultsScreen);
    expect(t.state(find.byType(ResultsScreen)), isNot(same(report)));
    await opens('/nope', HomeScreen, '/home'); // /landing, and from there home
    expect(find.byType(LandingScreen), findsNothing);
    expect(reloadedAt, isNull);

    router.go('/demo/home#x');
    await settle();
    expect(reloadedAt, '/demo/home');
    expect(ApiService.demo, isFalse);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
