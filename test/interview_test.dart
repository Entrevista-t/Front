import 'package:app/screens/interview_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/widgets/app_pressable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _open(WidgetTester tester, Size size, {bool still = true}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: still),
      child: child!,
    ),
    home: const InterviewScreen(categoryId: '1'),
  ));
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.demo = false;
    InterviewScreen.demoTutorialSeen = false;
  });
  tearDown(() {
    ApiService.demo = false;
    ApiService.httpClient = http.Client();
  });

  testWidgets('a failed question shows a retry before opening the camera', (tester) async {
    ApiService.httpClient = MockClient((request) async => request.url.path == '/preguntas/random'
        ? http.Response('{}', 500)
        : http.Response('[]', 200));
    await _open(tester, const Size(1440, 900));
    expect(find.text('No s’ha pogut carregar la pregunta'), findsOneWidget);
    expect(find.text('Torna-ho a provar'), findsOneWidget);
    expect(find.byKey(const ValueKey('camera-frame')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the camera stands to the right of the question on a sideways phone', (tester) async {
    ApiService.demo = true;
    await _open(tester, const Size(844, 390));
    final tutorial = find.text('Com funciona?');
    final camera = find.byKey(const ValueKey('camera-frame'));
    expect(tester.getTopLeft(camera).dx, greaterThan(tester.getTopRight(tutorial).dx));
    expect(tester.getTopLeft(camera).dy, lessThan(tester.getBottomLeft(tutorial).dy));
    final start = find.text('Comença a gravar');
    expect(tester.getCenter(start).dx, greaterThan(tester.getTopLeft(camera).dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the demo opens its tutorial the first time only', (tester) async {
    ApiService.demo = true;
    await _open(tester, const Size(1440, 900));
    expect(find.text('Omet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _open(tester, const Size(1440, 900));
    expect(find.text('Omet'), findsNothing);
  });

  testWidgets('a camera that fails shows no exception, and the retry keeps the question', (tester) async {
    var questions = 0;
    ApiService.httpClient = MockClient((request) async {
      if (request.url.path != '/preguntas/random') return http.Response('[]', 200);
      questions++;
      return http.Response('{"id": 1, "text_pregunta": "Una pregunta", "id_categoria": 1}', 200);
    });
    // The camera plugin of a widget test is a channel nobody answers; this one answers with an error.
    const camera = MethodChannel('plugins.flutter.io/camera');
    const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
    for (final channel in [camera, permissions]) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel, (call) async => throw PlatformException(code: 'broken'));
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    }
    await _open(tester, const Size(1440, 900));
    expect(find.text('No s’ha pogut començar la gravació'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
    await tester.tap(find.text('Torna-ho a provar'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(find.text('No s’ha pogut començar la gravació'), findsOneWidget);
    expect(questions, 1);
  });

  for (final still in [false, true]) {
    testWidgets('recording progress with reduced motion=$still', (tester) async {
      ApiService.demo = true;
      await _open(tester, const Size(1440, 900), still: still);
      await tester.tap(find.text('Omet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      final start = find.byWidgetPredicate((widget) => widget is AppPressable && widget.label == 'Comença a gravar');
      await tester.tap(start);
      await tester.pump();
      final bar = find.byKey(const ValueKey('recording-progress'));
      double progress() => tester.widget<FractionallySizedBox>(bar).widthFactor!;

      await tester.pump(const Duration(seconds: 1));
      expect(progress(), closeTo(still ? 1 / 60 : 0, .0001));
      await tester.pump(const Duration(milliseconds: 500));
      expect(progress(), closeTo(still ? 1 / 60 : 1 / 120, .0001));
      await tester.pump(const Duration(milliseconds: 59500));
      expect(find.text('1:01'), findsOneWidget);
      expect(find.text('Atura i envia'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
