import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app/screens/login_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/widgets/app_button.dart';
import 'package:app/widgets/app_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sizes = [Size(1440, 900), Size(1366, 650), Size(768, 1024), Size(390, 844), Size(360, 740), Size(844, 390)];

const _nameError = 'Escriu el teu nom.';
const _emailError = 'Escriu un correu com ara nom@exemple.cat.';
const _passwordUp = 'La contrasenya ha de complir els quatre criteris.';
const _passwordIn = 'Escriu la contrasenya.';
const _consentError = 'Per crear el compte cal acceptar la política.';
const _noConnection = 'No s’ha pogut connectar amb el servidor. Comprova la connexió i torna-ho a provar.';
const _wrong = 'El correu o la contrasenya no són correctes. Revisa’ls i torna-ho a provar.';
const _refused = 'No s’ha pogut crear el compte. Revisa les dades i torna-ho a provar.';
const _made = 'S’ha creat el compte. Inicia sessió per continuar.';
const _english = 'ensure this value has at least 8 characters';

// Test values only.
const _address = 'ada@example.test';
const _secret = 'Secret123';

late GoRouter _router;
final _sent = <http.Request>[];

/// Answers by path, after noting the request.
void _answer(Future<http.Response> Function(String path) handler) =>
    ApiService.httpClient = MockClient((request) {
      _sent.add(request);
      return handler(request.url.path);
    });

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

Future<http.Response> _account(String path) async => switch (path) {
      '/auth/login' => _json({'access_token': 'tok'}),
      '/auth/register' => _json({'id': 1}, 201),
      _ => _json({'id': 1, 'nom': 'Ada Prova', 'email': _address}),
    };

/// The background loops, so pumpAndSettle would not return.
Future<void> _wait(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _open(WidgetTester tester, {bool signUp = false, Size size = const Size(1440, 900), bool still = false}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _router = GoRouter(
    initialLocation: signUp ? '/login?mode=register' : '/login',
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, state) => LoginScreen(initialSignUp: state.uri.queryParameters['mode'] == 'register'),
      ),
      for (final path in ['/landing', '/home', '/demo/home', '/privacy'])
        GoRoute(path: path, builder: (_, __) => const SizedBox()),
    ],
  );
  await tester.pumpWidget(MaterialApp.router(
    theme: AppTheme.light(),
    routerConfig: _router,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: still),
      child: child!,
    ),
  ));
  await _wait(tester);
}

String get _at => _router.routerDelegate.currentConfiguration.uri.toString();

Finder _field(String label) =>
    find.descendant(of: find.widgetWithText(AppField, label), matching: find.byType(TextField));

TextField _input(WidgetTester tester, String label) => tester.widget<TextField>(_field(label));

bool _focused(WidgetTester tester, String label) => _input(tester, label).focusNode!.hasFocus;

Future<void> _type(WidgetTester tester, String label, String value) async {
  await tester.enterText(_field(label), value);
  await tester.pump();
}

Future<void> _fill(WidgetTester tester, {bool signUp = false, bool consent = true}) async {
  if (signUp) await _type(tester, 'Nom', 'Ada Prova');
  await _type(tester, 'Correu electrònic', _address);
  await _type(tester, 'Contrasenya', _secret);
  if (signUp && consent) await _press(tester, find.byType(Checkbox));
}

Future<void> _press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
}

Finder _button(String label) => find.widgetWithText(AppButton, label);

Future<void> _submit(WidgetTester tester, {bool signUp = false}) async {
  await _press(tester, _button(signUp ? 'Crea un compte' : 'Inicia sessió'));
  await _wait(tester);
}

void main() {
  // The test font is one em wide per character, which would wrap where the real fonts do not.
  setUpAll(() async {
    for (final (family, file) in [
      ('Satoshi', 'Satoshi/Satoshi-Variable.ttf'),
      ('Gambetta', 'Gambetta/Gambetta-Variable.ttf'),
    ]) {
      final bytes = File('assets/fonts/$file').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiService.logout();
    _sent.clear();
    _answer(_account);
  });

  testWidgets('sign in, empty form: says what is missing, goes there and sends nothing', (tester) async {
    await _open(tester);
    expect(find.text(_emailError), findsNothing);
    await _submit(tester);
    expect(find.text(_emailError), findsOneWidget);
    expect(find.text(_passwordIn), findsOneWidget);
    expect(_focused(tester, 'Correu electrònic'), isTrue);
    expect(_sent, isEmpty);
  });

  testWidgets('registration: the focus goes to the first wrong field, and typing checks again', (tester) async {
    await _open(tester, signUp: true);
    await _submit(tester, signUp: true);
    for (final error in [_nameError, _emailError, _passwordUp, _consentError]) {
      expect(find.text(error), findsOneWidget);
    }
    expect(_focused(tester, 'Nom'), isTrue);

    await _type(tester, 'Nom', 'Ada Prova');
    expect(find.text(_nameError), findsNothing);
    await _submit(tester, signUp: true);
    expect(_focused(tester, 'Correu electrònic'), isTrue);

    await _type(tester, 'Correu electrònic', 'ada@');
    expect(find.text(_emailError), findsOneWidget);
    await _type(tester, 'Correu electrònic', ' $_address ');
    expect(find.text(_emailError), findsNothing);
    await _submit(tester, signUp: true);
    expect(_focused(tester, 'Contrasenya'), isTrue);

    await _type(tester, 'Contrasenya', _secret);
    await _submit(tester, signUp: true);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).focusNode!.hasFocus, isTrue);
    expect(_sent, isEmpty);
  });

  testWidgets('registration without consent sends nothing', (tester) async {
    await _open(tester, signUp: true);
    await _fill(tester, signUp: true, consent: false);
    await _submit(tester, signUp: true);
    expect(find.text(_consentError), findsOneWidget);
    expect(_sent, isEmpty);

    await _press(tester, find.byType(Checkbox));
    expect(find.text(_consentError), findsNothing);
  });

  testWidgets('a tap beside the box ticks it, and the link does not', (tester) async {
    await _open(tester, signUp: true);
    bool? ticked() => tester.widget<Checkbox>(find.byType(Checkbox)).value;
    await _press(tester, find.text('Accepto la'));
    expect(ticked(), isTrue);
    await _press(tester, find.text('Accepto la'));
    expect(ticked(), isFalse);
    await _press(tester, find.text('política de privacitat'));
    await _wait(tester);
    expect(_at, '/privacy');
  });

  testWidgets('a second click or Enter while waiting sends nothing more', (tester) async {
    final answer = Completer<http.Response>();
    _answer((_) => answer.future);
    await _open(tester);
    await _fill(tester);
    await _press(tester, _button('Inicia sessió'));
    await tester.tap(_button('Inicia sessió'), warnIfMissed: false);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(_sent, hasLength(1));
    expect(tester.widget<AppButton>(_button('Inicia sessió')).onPressed, isNull);
    expect(find.byType(AppSpinner), findsOneWidget);
    expect(find.bySemanticsLabel('S’està enviant…'), findsOneWidget);
    for (final label in ['Correu electrònic', 'Contrasenya']) {
      expect(_input(tester, label).enabled, isFalse);
    }

    answer.complete(_json({'detail': 'no'}, 401));
    await _wait(tester);
    expect(find.byType(AppSpinner), findsNothing);
    expect(_input(tester, 'Contrasenya').enabled, isTrue);
  });

  testWidgets('signing in sends what was typed and goes home', (tester) async {
    await _open(tester);
    await _fill(tester);
    await _submit(tester);
    expect(_sent.first.bodyFields, {'username': _address, 'password': _secret});
    expect(_at, '/home');
  });

  testWidgets('registering sends what was typed, signs in and goes home', (tester) async {
    await _open(tester, signUp: true);
    await _fill(tester, signUp: true);
    await _submit(tester, signUp: true);
    expect(jsonDecode(_sent.first.body), {'nom': 'Ada Prova', 'email': _address, 'password': _secret});
    expect(_sent.map((r) => r.url.path), ['/auth/register', '/auth/login', '/usuarios/me']);
    expect(_at, '/home');
  });

  testWidgets('wrong password: says so and keeps what was typed', (tester) async {
    _answer((_) async => _json({'detail': 'Incorrect password'}, 401));
    await _open(tester);
    await _fill(tester);
    await _submit(tester);
    expect(find.text(_wrong), findsOneWidget);
    expect(find.textContaining('Incorrect'), findsNothing);
    expect(_input(tester, 'Correu electrònic').controller!.text, _address);
    expect(_at, '/login');
  });

  for (final signUp in [false, true]) {
    testWidgets('no connection while ${signUp ? 'registering' : 'signing in'}', (tester) async {
      _answer((_) async => throw http.ClientException('Failed to fetch'));
      await _open(tester, signUp: signUp);
      await _fill(tester, signUp: signUp);
      await _submit(tester, signUp: signUp);
      expect(find.text(_noConnection), findsOneWidget);
      expect(find.textContaining('fetch'), findsNothing);
    });
  }

  for (final status in [400, 422]) {
    testWidgets('registration refused with $status', (tester) async {
      _answer((_) async => _json({'detail': status == 400 ? _english : [{'msg': _english}]}, status));
      await _open(tester, signUp: true);
      await _fill(tester, signUp: true);
      await _submit(tester, signUp: true);
      expect(find.text(_refused), findsOneWidget);
      expect(find.textContaining('characters'), findsNothing);
      expect(find.text(_wrong), findsNothing);
      expect(_sent, hasLength(1));
    });
  }

  testWidgets('account made but not signed in: the sign-in form, with the address', (tester) async {
    _answer((path) async => path == '/auth/login' ? _json({'detail': 'no'}, 401) : _json({'id': 1}, 201));
    await _open(tester, signUp: true);
    await _fill(tester, signUp: true);
    await _submit(tester, signUp: true);
    expect(_at, '/login');
    expect(find.text(_made), findsOneWidget);
    expect(find.text(_refused), findsNothing);
    expect(find.text('Et tornem a donar la benvinguda.'), findsOneWidget);
    expect(_input(tester, 'Correu electrònic').controller!.text, _address);
    expect(_input(tester, 'Contrasenya').controller!.text, isEmpty);
    expect(_input(tester, 'Contrasenya').enabled, isTrue);
  });

  testWidgets('the other form starts empty, with the focus on its title', (tester) async {
    await _open(tester);
    await _type(tester, 'Correu electrònic', _address);
    await _submit(tester);
    await _press(tester, find.text('Registra’t'));
    await _wait(tester);
    expect(_at, '/login?mode=register');
    expect(_input(tester, 'Correu electrònic').controller!.text, isEmpty);
    expect(find.text(_passwordUp), findsNothing);
    final focus = FocusManager.instance.primaryFocus!.context!;
    expect(find.descendant(of: find.byElementPredicate((e) => e == focus), matching: find.text('Crea un compte')),
        findsOneWidget);
  });

  testWidgets('the four criteria follow the typing', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, signUp: true);
    void expectMet(List<bool> met) {
      for (final (i, name) in ['8 caràcters', 'Una majúscula', 'Una minúscula', 'Un número'].indexed) {
        expect(find.bySemanticsLabel('$name, ${met[i] ? 'complert' : 'pendent'}'), findsOneWidget);
      }
    }

    expectMet([false, false, false, false]);
    await _type(tester, 'Contrasenya', 'Ab');
    expectMet([false, true, true, false]);
    await _type(tester, 'Contrasenya', _secret);
    expectMet([true, true, true, true]);
    semantics.dispose();
  });

  testWidgets('the eye shows the password and hands the focus back to it', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    final eye = find.bySemanticsLabel('Mostra la contrasenya');
    expect(tester.getSemantics(eye), containsSemantics(isToggled: false));
    await _press(tester, eye);
    expect(_input(tester, 'Contrasenya').obscureText, isFalse);
    expect(tester.getSemantics(eye), containsSemantics(isToggled: true));
    expect(_focused(tester, 'Contrasenya'), isTrue);
    semantics.dispose();
  });

  testWidgets('the other form fades in, and at once with reduced motion', (tester) async {
    for (final still in [false, true]) {
      await _open(tester, still: still);
      double opacity() => tester
          .widget<Opacity>(find.ancestor(of: find.byType(AutofillGroup), matching: find.byType(Opacity)).first)
          .opacity;
      expect(opacity(), 1);
      await _press(tester, find.text('Registra’t'));
      if (!still) {
        await tester.pump(const Duration(milliseconds: 150));
        expect(opacity(), allOf(greaterThan(0), lessThan(1)));
        await _wait(tester);
      }
      expect(opacity(), 1);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a wrong field out of sight comes into view with its label', (tester) async {
    await _open(tester, signUp: true, size: const Size(844, 390));
    await _submit(tester, signUp: true);
    final label = tester.getRect(find.text('Nom'));
    expect(label.top, greaterThanOrEqualTo(48)); // below the header
    expect(tester.getRect(_field('Nom')).bottom, lessThanOrEqualTo(390));
  });

  for (final size in _sizes) {
    testWidgets('${size.width.toInt()}x${size.height.toInt()}: both forms with every error fit', (tester) async {
      for (final signUp in [false, true]) {
        await _open(tester, signUp: signUp, size: size);
        await _submit(tester, signUp: signUp);
        expect(tester.takeException(), isNull);
        final side = size.height <= 500;
        // The name of the site is left out on a phone on its side.
        expect(find.text('Entrevista’t'), side ? findsNothing : findsOneWidget);
        final card = tester.getSize(find.ancestor(of: find.byType(AutofillGroup), matching: find.byType(Container)).first);
        final most = side ? 560.0 : 400.0;
        expect(card.width, size.width - 40 < most ? size.width - 40 : most);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
