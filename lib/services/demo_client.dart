import 'dart:convert';
import 'package:http/http.dart' as http;
import 'demo_data.dart';

/// Answers every API request of the public demo from [DemoData].
///
/// It has no connection of its own, so a request made in demo mode cannot
/// leave the browser. Anything that is not a read is refused.
class DemoClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = request.method == 'GET' ? _read(request.url) : null;
    final status = request.method != 'GET' ? 403 : body == null ? 404 : 200;
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body ?? {'detail': 'No disponible a la demo'}))),
      status,
      request: request,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  }

  static Object? _read(Uri url) {
    final category = url.queryParameters['categoria_id'];
    final questions = DemoData.questions.where((q) => category == null || '${q['id_categoria']}' == category);
    switch (url.pathSegments) {
      case ['usuarios', 'me']:
        return DemoData.user;
      case ['categorias']:
        return DemoData.categories;
      case ['preguntas']:
        return questions.toList();
      case ['preguntas', 'random']:
        return questions.firstOrNull;
      case ['entrevistas', 'me']:
        return DemoData.interviews.where((i) => (i['id'] as int) < DemoData.firstExampleId).toList();
      case ['entrevistas', final id] || ['entrevistas', final id, 'informe']:
        final interview = DemoData.interviews.where((i) => '${i['id']}' == id).firstOrNull;
        return interview == null ? null : {...interview, 'id_entrevista': interview['id']};
    }
    return null;
  }
}
