// T17. The interview asks before it is left, in the same mode and when crossing into the demo. The crossing comes
// last: after it the page takes no address any more.
import 'dart:async';
import 'dart:convert';

import 'package:app/main.dart';
import 'package:app/screens/home_screen.dart';
import 'package:app/screens/interview_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/services/web_bridge_stub.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the interview asks once and stays, or goes', (t) async {
    final jwt = ['{"alg":"HS256"}', '{"sub":"1","exp":4102444800}', 'x']
        .map((part) => base64Url.encode(utf8.encode(part)).replaceAll('=', '')).join('.');
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues(
        {'auth_token': jwt, 'home_onboarding_shown': true, 'interview_onboarding_shown': true});
    ApiService.httpClient = MockClient((_) async => http.Response('[]', 200));
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 150));
      }
      t.takeException(); // the camera plugin does not exist in a widget test
    }

    await t.pumpWidget(const EntrevistatApp());
    await settle();
    final router = GoRouter.of(t.element(find.byType(Scaffold).first));
    const interview = '/interview/1?name=General';
    String address() => '${router.routerDelegate.currentConfiguration.uri}';

    for (final to in ['/home', '/demo/home']) {
      router.go(interview);
      await settle();
      final page = t.state(find.byType(InterviewScreen));
      var questions = 0;
      var answer = Completer<bool>();
      InterviewScreen.confirmExit = () {
        questions++;
        return answer.future;
      };
      router.go(to);
      await settle();
      router.go(to);
      await settle();
      expect(questions, 1, reason: to);
      answer.complete(false);
      await settle();
      expect(t.state(find.byType(InterviewScreen)), same(page), reason: to);
      expect(address(), interview);
      expect(reloadedAt, isNull);

      answer = Completer<bool>()..complete(true);
      router.go(to);
      await settle();
      expect(questions, 2, reason: to);
      InterviewScreen.confirmExit = null;
    }
    expect(find.byType(HomeScreen), findsNothing, reason: 'nothing of the demo is built in this page');
    expect(reloadedAt, '/demo/home');
    expect(ApiService.demo, isFalse);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
