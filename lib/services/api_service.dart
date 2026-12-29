import 'dart:convert';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/interview_models.dart';
import 'demo_client.dart';

class ApiService {
  static const String passwordCriteriaMessage =
      "The password doesn't meet the criteria: It should have at least 8 characters, one uppercase letter, one lowercase letter, and one number.";

  static const String _baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://api-entrevistat.kire.ovh',
  );

  // Every request leaves through this client, so tests can answer it.
  static http.Client _http = http.Client();
  static final _demoClient = DemoClient();
  static http.Client get _client => demo ? _demoClient : _http;

  @visibleForTesting
  static set httpClient(http.Client client) => _http = client;

  /// Whether this page is the public demo. Set once, in main(), before runApp: crossing loads the page again.
  static bool demo = false;

  static String? _token;
  static int? _userId;
  static String? _userName;
  static String? _userEmail;
  static String? _userCreatedAt;
  static String? _userPhotoUrl;

  /// Notifies GoRouter when auth state changes (login/logout/expiry).
  /// GoRouter listens via `refreshListenable` and re-evaluates its redirect.
  static final authNotifier = ValueNotifier<int>(0);

  static void _notifyAuthChange() {
    authNotifier.value++;
  }

  /// Checks if the current token's `exp` claim has passed.
  static bool _isTokenExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;
      // Decode the payload (base64url)
      String payload = parts[1];
      // Pad to multiple of 4
      switch (payload.length % 4) {
        case 2: payload += '=='; break;
        case 3: payload += '='; break;
      }
      final decoded = utf8.decode(base64Url.decode(payload));
      final map = jsonDecode(decoded) as Map<String, dynamic>;
      final exp = map['exp'] as int?;
      if (exp == null) return false;
      final expiry = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      return DateTime.now().isAfter(expiry);
    } catch (_) {
      return true;
    }
  }

  // ── Dev bypass ──────────────────────────────────────────────────────────────

  static Future<void> devBypassLogin({
    required String token,
    required String name,
    required String email,
  }) async {
    _token = token;
    _userName = name;
    _userEmail = email;
    _userId = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('user_name', name);
    await prefs.setString('user_email', email);
    await prefs.setInt('user_id', 0);
  }

  // ── User info getters ──────────────────────────────────────────────────────

  static String? get userName => _userName;
  static String? get userEmail => _userEmail;
  static int? get userId => _userId;
  static String? get userPhotoUrl => _userPhotoUrl;
  static String get baseUrl => _baseUrl;

  // ── Token / header helpers ─────────────────────────────────────────────────

  static Future<void> _loadToken() async {
    if (demo || _token != null) return;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    _userId = prefs.getInt('user_id');
    _userName = prefs.getString('user_name');
    _userEmail = prefs.getString('user_email');
    _userCreatedAt = prefs.getString('user_created_at');
    _userPhotoUrl = prefs.getString('user_photo_url');
  }

  static Map<String, String> get _jsonAuthHeaders => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };


  // ── Auth ────────────────────────────────────────────────────────────────────

  static Future<void> login(String email, String password) async {
    final res = await _client.post(
      Uri.parse('$_baseUrl/auth/login'),
      body: {'username': email, 'password': password},
    );
    if (res.statusCode == 200) {
      _token = jsonDecode(res.body)['access_token'];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);
      await _fetchAndCacheProfile();
      _notifyAuthChange();
    } else {
      throw Exception('Credencials incorrectes');
    }
  }

  static Future<void> register(String name, String email, String password) async {
    final res = await _client.post(
      Uri.parse('$_baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'nom': name, 'email': email, 'password': password}),
    );
    if (res.statusCode == 201) {
      // Backend returns UsuariResponse without token; auto-login
      try {
        await login(email, password);
      } catch (_) {
        throw Exception('Compte creat. Si us plau, inicia sessio manualment.');
      }
    } else {
      throw Exception(_errorMessage(res, fallback: 'Error en crear el compte'));
    }
  }

  static Future<void> logout() async {
    _token = null;
    _userId = null;
    _userName = null;
    _userEmail = null;
    _userCreatedAt = null;
    _userPhotoUrl = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_id');
    await prefs.remove('user_name');
    await prefs.remove('user_email');
    await prefs.remove('user_created_at');
    await prefs.remove('user_photo_url');
    _notifyAuthChange();
  }

  static Future<bool> isLoggedIn() async {
    await _loadToken();
    if (_token == null) return false;
    if (_isTokenExpired(_token!)) {
      await logout();
      return false;
    }
    return true;
  }

  // ── User Profile ───────────────────────────────────────────────────────────

  static Future<void> _fetchAndCacheProfile() async {
    final res = await _client.get(
      Uri.parse('$_baseUrl/usuarios/me'),
      headers: _jsonAuthHeaders,
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      _userId = data['id'] as int;
      _userName = data['nom'] as String?;
      _userEmail = data['email'] as String?;
      _userCreatedAt = data['data_creacio'] as String?;
      _userPhotoUrl = data['url_foto'] as String?;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('user_id', _userId!);
      if (_userName != null) await prefs.setString('user_name', _userName!);
      if (_userEmail != null) await prefs.setString('user_email', _userEmail!);
      if (_userCreatedAt != null) await prefs.setString('user_created_at', _userCreatedAt!);
      if (_userPhotoUrl != null) await prefs.setString('user_photo_url', _userPhotoUrl!);
    }
  }

  static Future<Map<String, dynamic>> getUserProfile() async {
    await _loadToken();
    final res = await _client.get(
      Uri.parse('$_baseUrl/usuarios/me'),
      headers: _jsonAuthHeaders,
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      _userId = data['id'] as int;
      _userName = data['nom'] as String?;
      _userEmail = data['email'] as String?;
      _userCreatedAt = data['data_creacio'] as String?;
      _userPhotoUrl = data['url_foto'] as String?;
      return data;
    }
    await _guard(res);
    throw Exception('Error carregant el perfil');
  }

  static Future<Map<String, dynamic>> updateUserProfile({
    String? nom,
    String? email,
    String? password,
  }) async {
    await _loadToken();
    if (_userId == null) throw Exception("ID d'usuari no disponible");
    final body = <String, dynamic>{};
    if (nom != null) body['nom'] = nom;
    if (email != null) body['email'] = email;
    if (password != null) body['password'] = password;
    final res = await _client.patch(
      Uri.parse('$_baseUrl/usuarios/$_userId'),
      headers: _jsonAuthHeaders,
      body: jsonEncode(body),
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      _userName = data['nom'] as String?;
      _userEmail = data['email'] as String?;
      final prefs = await SharedPreferences.getInstance();
      if (_userName != null) await prefs.setString('user_name', _userName!);
      if (_userEmail != null) await prefs.setString('user_email', _userEmail!);
      return data;
    }
    await _guard(res);
    throw Exception('Error actualitzant el perfil');
  }

  static Future<Map<String, dynamic>> uploadProfilePicture(
    List<int> bytes,
    String filename,
  ) async {
    await _loadToken();
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/usuarios/me/foto'),
    );
    request.headers['Authorization'] = 'Bearer $_token';
    final ext = filename.contains('.') ? filename.split('.').last.toLowerCase() : 'jpg';
    final mimeSubtype = ext == 'png' ? 'png' : ext == 'webp' ? 'webp' : ext == 'gif' ? 'gif' : 'jpeg';
    request.files.add(http.MultipartFile.fromBytes(
      'foto',
      bytes,
      filename: filename,
      contentType: MediaType('image', mimeSubtype),
    ));
    final streamed = await _client.send(request);
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      // Cache updated photo URL
      final prefs = await SharedPreferences.getInstance();
      if (data['url_foto'] != null) {
        _userPhotoUrl = data['url_foto'] as String?;
        await prefs.setString('user_photo_url', data['url_foto']);
      }
      return data;
    }
    await _guard(res);
    throw Exception('Error pujant la foto de perfil');
  }

  static Future<void> deleteAccount() async {
    await _loadToken();
    if (_userId == null) throw Exception("ID d'usuari no disponible");
    final res = await _client.delete(
      Uri.parse('$_baseUrl/usuarios/$_userId'),
      headers: _jsonAuthHeaders,
    );
    if (res.statusCode == 200) {
      await logout();
      return;
    }
    await _guard(res);
    throw Exception('Error eliminant el compte');
  }

  // ── Categories ──────────────────────────────────────────────────────────────

  static Future<List<InterviewCategory>> getCategories() async {
    await _loadToken();
    final res = await _client.get(
      Uri.parse('$_baseUrl/categorias'),
      headers: _jsonAuthHeaders,
    );
    if (res.statusCode == 200) {
      return (jsonDecode(res.body) as List)
          .map((e) => InterviewCategory.fromJson(e))
          .toList();
    }
    await _guard(res);
    throw Exception('Error carregant categories');
  }

  // ── Questions ──────────────────────────────────────────────────────────────

  static Future<List<Question>> getQuestions(String categoryId) async {
    await _loadToken();
    final res = await _client.get(
      Uri.parse('$_baseUrl/preguntas?categoria_id=$categoryId'),
      headers: _jsonAuthHeaders,
    );
    if (res.statusCode == 200) {
      return (jsonDecode(res.body) as List)
          .map((e) => Question.fromJson(e))
          .toList();
    }
    await _guard(res);
    throw Exception('Error carregant preguntes');
  }

  static Future<Question> getRandomQuestion(String categoryId) async {
    await _loadToken();
    final res = await _client.get(
      Uri.parse('$_baseUrl/preguntas/random?categoria_id=$categoryId'),
      headers: _jsonAuthHeaders,
    );
    if (res.statusCode == 200) {
      return Question.fromJson(jsonDecode(res.body));
    }
    await _guard(res);
    throw Exception('Error carregant pregunta');
  }

  // ── Interviews ──────────────────────────────────────────────────────────────

  static Future<List<InterviewSession>> getRecentSessions() async {
    await _loadToken();
    // Fetch sessions, questions and categories in parallel
    final results = await Future.wait([
      _get('/entrevistas/me'),
      _get('/preguntas'),
      _get('/categorias'),
    ]);
    return _sessions(results[0], results[1], results[2]);
  }

  /// Everything the home screen shows, with one sample question per category id.
  static Future<
      ({
        List<InterviewCategory> categories,
        List<InterviewSession> sessions,
        Map<String, String> samples,
      })> getHome() async {
    await _loadToken();
    final results = await Future.wait([
      _get('/entrevistas/me'),
      _get('/preguntas'),
      _get('/categorias'),
    ]);
    final sessions = await _sessions(results[0], results[1], results[2]);
    if (results[2].statusCode != 200) {
      await _guard(results[2]);
      throw Exception('Error carregant categories');
    }
    final samples = <String, String>{};
    if (results[1].statusCode == 200) {
      for (final q in jsonDecode(results[1].body) as List) {
        if (q['id_categoria'] != null) {
          samples.putIfAbsent('${q['id_categoria']}', () => q['text_pregunta'] as String);
        }
      }
    }
    return (
      categories: (jsonDecode(results[2].body) as List)
          .map((e) => InterviewCategory.fromJson(e))
          .toList(),
      sessions: sessions,
      samples: samples,
    );
  }

  static Future<http.Response> _get(String path) =>
      _client.get(Uri.parse('$_baseUrl$path'), headers: _jsonAuthHeaders);

  /// A request that gets no answer counts as a failed lookup.
  static Future<http.Response> _lookup(String path) =>
      _get(path).catchError((Object _) => http.Response('', 503));

  /// The session list, newest first, with its question and category names.
  static Future<List<InterviewSession>> _sessions(
    http.Response sessionsRes,
    http.Response questionsRes,
    http.Response categoriesRes,
  ) async {
    if (sessionsRes.statusCode != 200) {
      await _guard(sessionsRes);
      throw Exception('Error carregant sessions');
    }
    final list = (jsonDecode(sessionsRes.body) as List)
        .map((e) => InterviewSession.fromJson(e))
        .toList();
    _addNames(list, questionsRes, categoriesRes);
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  /// Fills in the question text and category name; a failed lookup leaves them empty.
  static void _addNames(
    List<InterviewSession> sessions,
    http.Response questionsRes,
    http.Response categoriesRes,
  ) {
    // Build lookup maps for question text and category name
    Map<int, String> questionTexts = {};
    Map<int, int> questionCategories = {};
    Map<int, String> categoryNames = {};
    if (questionsRes.statusCode == 200) {
      for (final q in jsonDecode(questionsRes.body) as List) {
        questionTexts[q['id'] as int] = q['text_pregunta'] as String;
        // A question outlives its deleted category.
        if (q['id_categoria'] != null) questionCategories[q['id'] as int] = q['id_categoria'] as int;
      }
    }
    if (categoriesRes.statusCode == 200) {
      for (final c in jsonDecode(categoriesRes.body) as List) {
        categoryNames[c['id'] as int] = c['nom'] as String;
      }
    }
    // Enrich sessions
    for (final s in sessions) {
      if (s.questionId != null) {
        s.questionText = questionTexts[s.questionId];
        final catId = questionCategories[s.questionId];
        if (catId != null) s.categoryName = categoryNames[catId];
      }
    }
  }

  static Future<InterviewSession> getInterviewById(String interviewId) async {
    await _loadToken();
    final res = await _client.get(
      Uri.parse('$_baseUrl/entrevistas/$interviewId'),
      headers: _jsonAuthHeaders,
    );
    if (res.statusCode == 200) {
      final session = InterviewSession.fromJson(jsonDecode(res.body));
      final lookups = await Future.wait([_lookup('/preguntas'), _lookup('/categorias')]);
      _addNames([session], lookups[0], lookups[1]);
      return session;
    }
    await _guard(res);
    throw Exception("Error carregant l'entrevista");
  }

  /// Uploads the interview video and returns only after the backend has
  /// received it and marked the interview as processing.
  static Future<String> submitInterview({
    required String questionId,
    required String questionText,
    required List<int> videoBytes,
    required String fileName,
  }) async {
    await _loadToken();

    final request = http.MultipartRequest('POST', Uri.parse('$_baseUrl/analyze'));
    request.headers['Authorization'] = 'Bearer $_token';
    request.fields['question'] = questionText;
    request.fields['language'] = 'ca';
    request.fields['id_pregunta'] = questionId;
    // Derive MIME subtype from filename extension
    final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'webm';
    final mimeSubtype = (ext == 'webm') ? 'webm' : (ext == 'avi') ? 'x-msvideo' : ext;
    request.files.add(http.MultipartFile.fromBytes(
      'video',
      videoBytes,
      filename: fileName,
      contentType: MediaType('video', mimeSubtype),
    ));
    final streamed = await _client.send(request);
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode == 202 || res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final status = (data['estat_proces'] as String?) ?? (data['estat'] as String?);
      final interviewId = data['id_entrevista']?.toString();
      if (interviewId != null && (status == 'processant' || status == 'completat')) {
        return interviewId;
      }
      developer.log('Unexpected analyze acknowledgement: ${res.body}');
      throw Exception("No s'ha pogut confirmar l'enviament de l'entrevista");
    }
    await _guard(res);
    throw Exception(_errorMessage(res, fallback: "Error enviant l'entrevista (${res.statusCode})"));
  }

  /// Polls until the backend has finished processing.
  static Future<InterviewResult> getResults(String interviewId) async {
    await _loadToken();
    for (int i = 0; i < 30; i++) {
      final res = await _client.get(
        Uri.parse('$_baseUrl/entrevistas/$interviewId/informe'),
        headers: _jsonAuthHeaders,
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final status = data['estat_proces'] as String? ?? '';
        if (status == 'completat') {
          return InterviewResult.fromJson(data);
        }
        if (status == 'error') {
          throw Exception("Error en el processament de l'entrevista");
        }
        await Future.delayed(const Duration(seconds: 2));
        continue;
      }
      await _guard(res);
      throw Exception('Error obtenint resultats (${res.statusCode})');
    }
    throw Exception("Temps d'espera esgotat. L'analisi encara s'esta processant.");
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  /// Checks for 401 responses globally. Call after any authenticated request.
  /// Clears auth state so GoRouter's redirect sends user to login.
  static Future<void> _guard(http.Response res) async {
    if (res.statusCode == 401) {
      await logout();
      throw Exception('Sessio expirada. Torna a iniciar sessio.');
    }
  }

  static Map<String, dynamic>? _tryDecodeBody(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static String _errorMessage(http.Response res, {required String fallback}) {
    final body = _tryDecodeBody(res.body);
    final detail = body?['detail'];
    if (detail is String) return detail;
    if (detail is List) {
      final passwordError = detail.any((item) {
        if (item is! Map) return false;
        final loc = item['loc'];
        return loc is List && loc.any((part) => part.toString() == 'password');
      });
      if (passwordError) return passwordCriteriaMessage;

      for (final item in detail.whereType<Map>()) {
        final msg = item['msg'];
        if (msg is String) return msg;
      }
    }
    return fallback;
  }
}
