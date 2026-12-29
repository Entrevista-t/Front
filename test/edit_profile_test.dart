import 'dart:convert';
import 'dart:typed_data';

import 'package:app/screens/edit_profile_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/widgets/app_field.dart';
import 'package:app/widgets/profile_avatar.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a failed save leaves the name and email in their fields',
      (tester) async {
    // Signed in: ApiService reads the token and the id again before it writes.
    SharedPreferences.setMockInitialValues({'auth_token': 'made-up', 'user_id': 1});
    final writes = _mockApi();
    final router = await _open(tester);
    final name = _field('Nom');
    final email = _field('Correu electrònic');
    expect(_value(tester, name), 'Ada Prova');
    expect(_value(tester, email), 'ada@example.test');

    await tester.enterText(name, 'Ada Canviada');
    await tester.enterText(email, 'canviada@example.test');
    await tester.tap(find.text('Desa els canvis'));
    await tester.pumpAndSettle();

    expect(writes, [
      {'nom': 'Ada Canviada', 'email': 'canviada@example.test'}
    ]);
    expect(
        router.routerDelegate.currentConfiguration.uri.path, '/profile/edit');
    expect(find.textContaining('No s’han pogut desar els canvis.'),
        findsOneWidget);
    expect(_value(tester, name), 'Ada Canviada');
    expect(_value(tester, email), 'canviada@example.test');
  });

  testWidgets('invalid edits focus the first bad field and send nothing',
      (tester) async {
    final writes = _mockApi();
    await _open(tester);
    final name = _field('Nom');
    final email = _field('Correu electrònic');
    await tester.enterText(name, 'A');
    await tester.enterText(email, 'malament');
    await tester.tap(find.text('Desa els canvis'));
    await tester.pumpAndSettle();

    expect(find.text('El nom ha de tenir com a mínim 2 caràcters.'),
        findsOneWidget);
    expect(
        find.text('Escriu un correu com ara nom@exemple.cat.'), findsOneWidget);
    expect(tester.widget<EditableText>(name).focusNode.hasFocus, isTrue);
    expect(writes, isEmpty);
  });

  testWidgets('on a phone on its side the card and the picture keep their size', (tester) async {
    await _open(tester, demo: true, size: const Size(844, 390));
    expect(tester.getSize(find.byType(ProfileAvatar)).width, 76);
    // The fields fill the card: 440 less its border and padding.
    expect(tester.getSize(find.byType(AppField).first).width, 440 - 2 - 2 * 26);
  });

  for (final (name, bytes) in const [('gran.png', 5 * 1024 * 1024 + 1), ('cv.pdf', 10)]) {
    testWidgets('$name is refused and nothing is sent', (tester) async {
      final writes = _mockApi();
      _pick(name, bytes);
      await _open(tester);
      await tester.tap(find.text('Canvia la foto'));
      await tester.pumpAndSettle();
      expect(find.text('Tria una imatge JPEG, PNG, WebP o GIF de fins a 5 MB.'), findsOneWidget);
      expect(writes, isEmpty);
      await tester.pump(const Duration(seconds: 4));
    });
  }

  testWidgets('a photo of 5 MB is sent once, and a failed upload says so', (tester) async {
    SharedPreferences.setMockInitialValues({'auth_token': 'made-up', 'user_id': 1});
    final writes = _mockApi();
    _pick('gran.png', 5 * 1024 * 1024);
    await _open(tester);
    await tester.tap(find.text('Canvia la foto'));
    await tester.pumpAndSettle();
    expect(writes, ['POST /usuarios/me/foto']);
    expect(find.text('No s’ha pogut pujar la foto. Torna-ho a provar.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('editing in the demo validates first and stores nothing',
      (tester) async {
    final router = await _open(tester, demo: true);
    expect(_value(tester, _field('Nom')), 'Compte demo');
    await tester.tap(find.text('Canvia la foto'));
    await tester.pump();
    expect(find.text('La demo no puja fotos'), findsOneWidget);

    await tester.enterText(_field('Nom'), '');
    await tester.tap(find.text('Desa els canvis'));
    await tester.pumpAndSettle();
    expect(find.text('Escriu el teu nom.'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path,
        '/demo/profile/edit');

    await tester.enterText(_field('Nom'), 'Nom de prova');
    await tester.tap(find.text('Desa els canvis'));
    await tester.pumpAndSettle();
    expect(find.text('Demo: els canvis no es desen'), findsOneWidget);
    expect(
        router.routerDelegate.currentConfiguration.uri.path, '/demo/profile');
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    await tester.pump(const Duration(seconds: 4));
  });
}

List<Object?> _mockApi() {
  final writes = <Object?>[];
  ApiService.httpClient = MockClient((request) async {
    if (request.method == 'GET' && request.url.path == '/usuarios/me') {
      return http.Response(
          '{"id":1,"nom":"Ada Prova","email":"ada@example.test"}', 200);
    }
    if (request.method == 'POST' && request.url.path == '/usuarios/me/foto') {
      writes.add('${request.method} ${request.url.path}');
      return http.Response('{}', 500);
    }
    if (request.method == 'PATCH' && request.url.path == '/usuarios/1') {
      writes.add(jsonDecode(request.body));
      return http.Response('{}', 500);
    }
    throw StateError('Unexpected request: ${request.url}');
  });
  return writes;
}

void _pick(String name, int size) => FilePicker.platform = _Picker(PlatformFile(name: name, size: size, bytes: Uint8List(size)));

/// The file dialog, answering with one file.
class _Picker extends FilePicker {
  final PlatformFile file;

  _Picker(this.file);

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async =>
      FilePickerResult([file]);
}

Finder _field(String label) => find.descendant(
      of: find.byWidgetPredicate(
          (widget) => widget is AppField && widget.label == label),
      matching: find.byType(EditableText),
    );

String _value(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(field).controller.text;

Future<GoRouter> _open(WidgetTester tester, {bool demo = false, Size size = const Size(1440, 900)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  ApiService.demo = demo;
  addTearDown(() => ApiService.demo = false);
  final prefix = demo ? '/demo' : '';
  final router = GoRouter(
    initialLocation: '$prefix/profile/edit',
    routes: [
      GoRoute(
          path: '$prefix/profile/edit',
          builder: (_, __) => const EditProfileScreen()),
      GoRoute(path: '$prefix/profile', builder: (_, __) => const SizedBox()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(
    theme: AppTheme.light(),
    routerConfig: router,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: child!,
    ),
  ));
  await tester.pumpAndSettle();
  return router;
}
