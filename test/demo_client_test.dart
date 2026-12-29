import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/models/interview_models.dart';
import 'package:app/services/api_service.dart';
import 'package:app/services/demo_client.dart';
import 'package:app/services/demo_data.dart';
import 'package:app/theme/motion.dart';
import 'package:app/theme/theme_notifier.dart';

final _demo = DemoClient();
Uri _url(String path) => Uri.parse('http://localhost:4422$path');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => ApiService.demo = false);

  test('everything but a read is refused', () async {
    final url = _url('/usuarios/1');
    final multipart = http.MultipartRequest('POST', _url('/analyze'));
    for (final response in [
      await _demo.post(url),
      await _demo.patch(url),
      await _demo.put(url),
      await _demo.delete(url),
      await http.Response.fromStream(await _demo.send(multipart)),
    ]) {
      expect(response.statusCode, 403);
    }
  });

  test('an unknown id or address is not found', () async {
    for (final path in ['/entrevistas/99', '/entrevistas/99/informe', '/nope']) {
      expect((await _demo.get(_url(path))).statusCode, 404, reason: path);
    }
    final questions = jsonDecode((await _demo.get(_url('/preguntas?categoria_id=3'))).body) as List;
    expect(questions.map((q) => q['id']), [3, 7, 8]);
  });

  test('every read parses, also when a test has set a client', () async {
    var asked = 0;
    ApiService.httpClient = MockClient((_) async {
      asked++;
      return http.Response('', 500);
    });
    ApiService.demo = true;

    expect((await ApiService.getUserProfile())['nom'], 'Compte demo');
    expect(await ApiService.getCategories(), hasLength(6));
    expect(await ApiService.getQuestions('1'), hasLength(1));
    expect((await ApiService.getRandomQuestion('1')).id, '1');
    expect(await ApiService.getRecentSessions(), hasLength(7));
    expect((await ApiService.getHome()).samples, hasLength(6));
    for (final interview in DemoData.interviews) {
      final id = '${interview['id']}';
      final session = await ApiService.getInterviewById(id);
      expect(session.categoryName, isNotNull, reason: id);
      expect(session.questionText, isNotNull, reason: id);
      // The one in progress would be polled for a minute, and the failed one has no report.
      if (session.status == 'completat') {
        expect((await ApiService.getResults(id)).interviewId, interview['id']);
      } else {
        expect(InterviewResult.fromJson((jsonDecode((await _demo.get(_url('/entrevistas/$id/informe'))).body))).status,
            session.status);
      }
    }
    expect(asked, 0);
  });

  for (final demo in [true, false]) {
    test('theme and motion ${demo ? 'change without being saved in the demo' : 'are saved outside the demo'}', () async {
      SharedPreferences.setMockInitialValues({});
      ApiService.demo = demo;
      final theme = ThemeNotifier();
      final motion = MotionNotifier();

      theme.toggle();
      motion.paused = true;
      await pumpEventQueue(); // the save is not awaited

      expect(theme.mode, ThemeMode.dark);
      expect(motion.paused, isTrue);
      expect((await SharedPreferences.getInstance()).getKeys(), demo ? isEmpty : {'theme_mode', 'motion_paused'});
    });
  }
}
