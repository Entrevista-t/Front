import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/services/api_service.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

const _user = {'id': 1, 'nom': 'Prova', 'email': 'prova@example.com'};

void _answer(Future<http.Response> Function(http.Request request) handler) {
  ApiService.httpClient = MockClient(handler);
}

Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

Matcher _throwsMessage(String message) => throwsA(
    isA<Exception>().having((e) => '$e', 'message', 'Exception: $message'));

Future<void> _signIn() async {
  _answer((r) async => r.url.path == '/auth/login'
      ? _json({'access_token': 'tok'})
      : _json(_user));
  await ApiService.login('prova@example.com', 'Secret123');
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiService.logout();
  });

  test('login sends a form and stores token and profile', () async {
    final seen = <http.Request>[];
    _answer((r) async {
      seen.add(r);
      return r.url.path == '/auth/login'
          ? _json({'access_token': 'tok'})
          : _json(_user);
    });

    await ApiService.login('prova@example.com', 'Secret123');

    expect(seen.first.method, 'POST');
    expect(seen.first.bodyFields,
        {'username': 'prova@example.com', 'password': 'Secret123'});
    expect(seen.last.headers['Authorization'], 'Bearer tok');
    final prefs = await _prefs;
    expect(prefs.getString('auth_token'), 'tok');
    expect(prefs.getInt('user_id'), 1);
    expect(prefs.getString('user_name'), 'Prova');
    expect(prefs.getString('user_email'), 'prova@example.com');
  });

  test('refused login never shows the server text', () async {
    _answer((r) async => _json({'detail': 'bad credentials'}, 401));

    await expectLater(ApiService.login('prova@example.com', 'no'),
        _throwsMessage('Credencials incorrectes'));
    expect((await _prefs).getString('auth_token'), isNull);
  });

  test('401 clears the session', () async {
    await _signIn();
    final changes = ApiService.authNotifier.value;
    _answer((r) async => _json({'detail': 'expired'}, 401));

    await expectLater(ApiService.getCategories(),
        _throwsMessage('Sessio expirada. Torna a iniciar sessio.'));
    expect((await _prefs).getKeys(), isEmpty);
    expect(ApiService.userId, isNull);
    expect(ApiService.authNotifier.value, changes + 1);
  });

  test('session list is joined with questions and categories, newest first',
      () async {
    _answer((r) async => _json(switch (r.url.path) {
          '/entrevistas/me' => [
              {'id': 1, 'id_pregunta': 5, 'data_hora': '2030-01-01T10:00:00'},
              {'id': 2, 'data_hora': '2030-02-01T10:00:00'},
            ],
          '/preguntas' => [
              {'id': 5, 'text_pregunta': 'Pregunta?', 'id_categoria': 3},
            ],
          _ => [
              {'id': 3, 'nom': 'General'},
            ],
        }));

    final sessions = await ApiService.getRecentSessions();

    expect(sessions.map((s) => s.id), ['2', '1']);
    expect(sessions.last.questionText, 'Pregunta?');
    expect(sessions.last.categoryName, 'General');
  });

  test('saving the profile patches the signed-in user', () async {
    await _signIn();
    late http.Request sent;
    _answer((r) async {
      sent = r;
      return _json({..._user, 'nom': 'Nou'});
    });

    await ApiService.updateUserProfile(nom: 'Nou');

    expect(sent.method, 'PATCH');
    expect(sent.url.path, '/usuarios/1');
    expect(jsonDecode(sent.body), {'nom': 'Nou'});
    expect((await _prefs).getString('user_name'), 'Nou');
  });

  test('interview upload sends the fields and the named file', () async {
    await _signIn();
    late http.Request sent;
    _answer((r) async {
      sent = r;
      return _json({'id_entrevista': 7, 'estat_proces': 'processant'}, 202);
    });

    final id = await ApiService.submitInterview(
      questionId: '5',
      questionText: 'Pregunta?',
      videoBytes: utf8.encode('video-bytes'),
      fileName: 'recording.webm',
    );

    expect(id, '7');
    expect(sent.url.path, '/analyze');
    expect(sent.headers['Authorization'], 'Bearer tok');
    for (final part in [
      'name="question"\r\n\r\nPregunta?\r\n',
      'name="language"\r\n\r\nca\r\n',
      'name="id_pregunta"\r\n\r\n5\r\n',
      'name="video"; filename="recording.webm"',
      'content-type: video/webm',
      'video-bytes',
    ]) {
      expect(sent.body, contains(part));
    }
  });

  test('photo upload sends the named file and stores its address', () async {
    await _signIn();
    late http.Request sent;
    _answer((r) async {
      sent = r;
      return _json({'url_foto': '/avatars/1.png'});
    });

    await ApiService.uploadProfilePicture(utf8.encode('image'), 'me.png');

    expect(sent.url.path, '/usuarios/me/foto');
    expect(sent.body, contains('name="foto"; filename="me.png"'));
    expect(sent.body, contains('content-type: image/png'));
    expect((await _prefs).getString('user_photo_url'), '/avatars/1.png');
  });

  test('report polling waits until completat', () async {
    var calls = 0;
    _answer((r) async => _json({
          'id_entrevista': 7,
          'estat_proces': ++calls == 1 ? 'processant' : 'completat',
        }));

    final result = await ApiService.getResults('7');

    expect(result.status, 'completat');
    expect(calls, 2);
  });

  test('report polling stops on error', () async {
    var calls = 0;
    _answer((r) async {
      calls++;
      return _json({'estat_proces': 'error'});
    });

    await expectLater(ApiService.getResults('7'),
        _throwsMessage("Error en el processament de l'entrevista"));
    expect(calls, 1);
  });

  test('an interview loads when a name lookup gets no answer', () async {
    for (final failing in ['/preguntas', '/categorias']) {
      _answer((r) async {
        if (r.url.path == failing) throw http.ClientException('offline');
        return _json(switch (r.url.path) {
          '/preguntas' => [
              {'id': 5, 'text_pregunta': 'Primera?', 'id_categoria': 3},
            ],
          '/categorias' => [
              {'id': 3, 'nom': 'General'},
            ],
          _ => {'id': 1, 'id_pregunta': 5, 'data_hora': '2026-12-01T10:00:00'},
        });
      });

      final session = await ApiService.getInterviewById('1');

      expect(session.date, DateTime(2026, 12, 1, 10), reason: failing);
      expect(session.categoryName, isNull, reason: failing);
      expect(session.questionText, failing == '/preguntas' ? isNull : 'Primera?');
    }
  });
}
