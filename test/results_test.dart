// The report: its states, its tabs and what the first two of them say.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:app/screens/results_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/widgets/app_tabs.dart';
import 'package:app/widgets/metric_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sentence = 'El teu punt fort és la veu. On més pots guanyar és en el llenguatge.';
const _noComment = 'El comentari escrit no està disponible per a aquesta sessió.';
const _desktop = Size(1440, 900);

/// What a signed-in visitor's report answers with.
Map<String, dynamic> _metrics({String? feedback = 'Molt bé.', bool video = true}) => {
      'transcript': 'Una API és un contracte entre dos programes.',
      'audio_metrics': {
        'duration_total': 60,
        'active_speech_time': 48,
        'confidence_index': {'score': .7},
        'communication_rhythm_wpm': 140,
      },
      'text_metrics': {
        'question_alignment': .8,
        'discourse_coherence': {'global_coherence': .7},
        'information_density': .6,
        'specificity_index': .65,
        'lexical_richness': .55,
      },
      if (video)
        'video_metrics': {
          'emotion_distribution': {'positive': 30, 'neutral': 60, 'tense': 10},
          'emotional_stability': .2,
        },
      'llm_feedback': feedback,
      'answer_quality_score': .75,
    };

/// An API with report 7 of category 1. [report] replaces the answer for the report itself.
void _api({Map<String, dynamic>? metrics, http.Response Function()? report, List<String>? calls}) {
  http.Response json(Object body) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), 200, headers: {'content-type': 'application/json'});
  ApiService.httpClient = MockClient((request) async {
    calls?.add(request.url.path);
    return switch (request.url.path) {
      '/entrevistas/7/informe' => report?.call() ??
          json({'id_entrevista': 7, 'estat_proces': 'completat', 'metriques': metrics ?? _metrics()}),
      '/entrevistas/7' => json(
          {'id': 7, 'id_pregunta': 1, 'data_hora': '2026-02-01T09:30:00', 'estat_proces': 'completat'}),
      '/preguntas' => json([
          {'id': 1, 'text_pregunta': 'Què és una API?', 'id_categoria': 1}
        ]),
      '/categorias' => json([
          {'id': 1, 'nom': 'Programació'}
        ]),
      _ => http.Response('{}', 404),
    };
  });
}

late GoRouter _router;

Future<void> _open(
  WidgetTester tester,
  String location, {
  Size size = _desktop,
  bool demo = false,
  bool still = false,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  ApiService.demo = demo;
  addTearDown(() => ApiService.demo = false);
  final prefix = demo ? '/demo' : '';
  _router = GoRouter(
    initialLocation: '$prefix$location',
    routes: [
      GoRoute(path: '$prefix/results/:id', builder: (_, s) => ResultsScreen(sessionId: s.pathParameters['id']!)),
      for (final path in ['/home', '/profile', '/interview/:id'])
        GoRoute(path: '$prefix$path', builder: (_, __) => const SizedBox()),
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
  // Not pumpAndSettle: the spinner of the loading state never stands still.
  if (settle) await _wait(tester);
}

Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

String get _address => '${_router.routerDelegate.currentConfiguration.uri}';

Finder _tab(String label) => find.descendant(of: find.byType(AppTabs), matching: find.text(label));

Finder _row(String name) => find.widgetWithText(MetricRow, name);

Finder _in(String row, String text) => find.descendant(of: _row(row), matching: find.text(text));

Future<void> _press(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await _wait(tester);
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await _wait(tester);
}

/// The tab that has the keyboard.
String? _focused(WidgetTester tester) {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return null;
  final text = find.descendant(of: find.byElementPredicate((e) => e == context), matching: find.byType(Text));
  return text.evaluate().length == 1 ? tester.widget<Text>(text).data : null;
}

/// Where the middle of [key] stands on the range bar, as a part of its width.
double _at(WidgetTester tester, String key, [double Function(Rect)? edge]) {
  final part = find.byKey(ValueKey(key));
  final track = tester.getRect(find.ancestor(of: part, matching: find.byType(Stack)).first);
  final rect = tester.getRect(part);
  return ((edge?.call(rect) ?? rect.center.dx) - track.left) / track.width;
}

const _disclosure = 'De què surt el contingut';

SemanticsData _disclosureSemantics(WidgetTester tester) =>
    tester.getSemantics(find.text(_disclosure)).getSemanticsData();

double _chevron(WidgetTester tester) => tester
    .widget<RotationTransition>(
        find.descendant(of: find.byType(AnimatedRotation), matching: find.byType(RotationTransition)))
    .turns
    .value;

double _panelHeight(WidgetTester tester) =>
    tester.getSize(find.ancestor(of: find.byType(AnimatedSize), matching: find.byType(DecoratedBox)).first).height;

void main() {
  // The test font is one em wide per character, which would overflow where the real fonts fit.
  setUpAll(() async {
    for (final (family, file) in [
      ('Satoshi', 'Satoshi/Satoshi-Variable.ttf'),
      ('Gambetta', 'Gambetta/Gambetta-Variable.ttf'),
    ]) {
      final bytes = File('assets/fonts/$file').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _api();
  });

  testWidgets('a report of the demo: its score, the three readings and the sentence', (tester) async {
    await _open(tester, '/results/1', demo: true);
    expect(find.bySemanticsLabel('Puntuació global: 72 de 100.'), findsOneWidget);
    expect(find.text('General'), findsOneWidget);
    expect(find.text('18 de desembre de 2026'), findsOneWidget);
    expect(find.text('Global, correcte'), findsOneWidget);
    expect(find.text(_sentence), findsOneWidget);
    for (final (name, word, value) in [('Veu', 'fort', '80'), ('Llenguatge', 'correcte', '72'), ('Expressió', 'fort', '78')]) {
      expect(_in(name, word), findsOneWidget);
      expect(_in(name, value), findsOneWidget);
    }
    expect(find.textContaining('A la demo no s’envia res.'), findsOneWidget);
    expect(find.text('Informe d’exemple'), findsNothing);
  });

  testWidgets('an example report of the demo has no date', (tester) async {
    await _open(tester, '/results/8', demo: true);
    expect(find.text('Informe d’exemple'), findsOneWidget);
    expect(find.textContaining('de 2026'), findsNothing);
  });

  testWidgets('a signed-in report: the date, the PDF by mail and the whole transcript', (tester) async {
    await _open(tester, '/results/7');
    expect(find.text('Programació'), findsOneWidget);
    expect(find.text('1 de febrer de 2026'), findsOneWidget);
    expect(find.text('Aquest informe també s’envia en PDF al teu correu.'), findsOneWidget);
    await _press(tester, 'Resposta');
    expect(find.text('Què és una API?'), findsOneWidget);
    expect(find.text('Què en diu l’anàlisi'), findsOneWidget);
    expect(find.text('La teva resposta'), findsOneWidget);
    expect(find.text('«Una API és un contracte entre dos programes.»'), findsOneWidget);
  });

  testWidgets('the demo calls its transcript a fragment', (tester) async {
    await _open(tester, '/results/1?tab=resposta', demo: true);
    expect(find.text('La teva resposta, fragment'), findsOneWidget);
  });

  for (final (name, feedback, shown) in [
    ('emoji are left out', 'Bé 👍🏽', 'Bé'),
    ('an error text of the server is no comment', "[Error] No s'ha pogut generar el feedback automàtic.", _noComment),
    ('a missing key is no comment', "No s'ha configurat la clau GEMINI_API_KEY al servidor.", _noComment),
    ('nothing is no comment', null, _noComment),
  ]) {
    testWidgets('the written comment: $name', (tester) async {
      _api(metrics: _metrics(feedback: feedback));
      await _open(tester, '/results/7?tab=resposta');
      expect(find.text(shown), findsOneWidget);
    });
  }

  testWidgets('the quality of a failed text analysis is no data, not 0', (tester) async {
    _api(metrics: _metrics()..['answer_quality_score'] = 0);
    await _open(tester, '/results/7?tab=llenguatge');
    expect(_in('Qualitat de la resposta', 'Sense dades'), findsOneWidget);
    expect(find.descendant(of: _row('Qualitat de la resposta'), matching: find.byType(LinearProgressIndicator)), findsNothing);
  });

  testWidgets('a missing measure says so, has no bar and no part in the sentence', (tester) async {
    _api(metrics: _metrics(video: false));
    await _open(tester, '/results/7');
    expect(_in('Expressió', 'Sense dades'), findsOneWidget);
    expect(find.descendant(of: _row('Expressió'), matching: find.byType(LinearProgressIndicator)), findsNothing);
    expect(find.descendant(of: _row('Veu'), matching: find.byType(LinearProgressIndicator)), findsOneWidget);
    expect(find.textContaining('El teu punt fort és'), findsOneWidget);
    expect(find.textContaining('l’expressió'), findsNothing);
  });

  testWidgets('arrows, Home and End choose a tab, keep it in the address and move the focus', (tester) async {
    await _open(tester, '/results/1', demo: true);
    await _press(tester, 'Resposta');
    await _press(tester, 'Resum');
    expect(_address, '/demo/results/1');
    for (final (key, tab, query) in [
      (LogicalKeyboardKey.arrowRight, 'Resposta', '?tab=resposta'),
      (LogicalKeyboardKey.end, 'Expressió', '?tab=expressio'),
      (LogicalKeyboardKey.arrowRight, 'Resum', ''),
      (LogicalKeyboardKey.arrowLeft, 'Expressió', '?tab=expressio'),
      (LogicalKeyboardKey.home, 'Resum', ''),
    ]) {
      await _key(tester, key);
      expect(_address, '/demo/results/1$query', reason: key.keyLabel);
      expect(_focused(tester), tab, reason: key.keyLabel);
    }
  });

  testWidgets('Tab stops on the current tab only', (tester) async {
    await _open(tester, '/results/1?tab=veu', demo: true);
    final stops = <String>[];
    for (var i = 0; i < 12; i++) {
      await _key(tester, LogicalKeyboardKey.tab);
      final tab = _focused(tester);
      if (['Resum', 'Resposta', 'Veu', 'Llenguatge', 'Expressió'].contains(tab)) stops.add(tab!);
    }
    expect(stops.toSet(), {'Veu'});
  });

  testWidgets('the address opens its tab, and an unknown one the summary', (tester) async {
    await _open(tester, '/results/1?tab=veu', demo: true);
    expect(_row('Fluïdesa'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _open(tester, '/results/1?tab=res', demo: true);
    expect(find.text(_sentence), findsOneWidget);
  });

  testWidgets('a row of the summary leads to its tab, which gets the focus', (tester) async {
    await _open(tester, '/results/1', demo: true);
    await tester.tap(_row('Llenguatge'));
    await _wait(tester);
    expect(_address, '/demo/results/1?tab=llenguatge');
    expect(_focused(tester), 'Llenguatge');
    expect(_row('Riquesa lèxica'), findsOneWidget);
  });

  testWidgets('a new interview is of the same category', (tester) async {
    await _open(tester, '/results/1', demo: true);
    await _press(tester, 'Nova entrevista');
    expect(_address, '/demo/interview/3?name=General');
  });

  for (final demo in [false, true]) {
    testWidgets('the back button leads to the reports${demo ? ' of the demo' : ''}', (tester) async {
      await _open(tester, demo ? '/results/1' : '/results/7', demo: demo);
      await tester.tap(find.bySemanticsLabel('Torna al perfil'));
      await _wait(tester);
      expect(_address, '${demo ? '/demo' : ''}/profile?tab=informes');
    });
  }

  testWidgets('while it waits it says what for', (tester) async {
    var ready = false;
    _api(report: () => http.Response(
        jsonEncode({'id_entrevista': 7, 'estat_proces': ready ? 'completat' : 'processant', 'metriques': _metrics()}), 200));
    await _open(tester, '/results/7', settle: false);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Informe'), findsOneWidget);
    expect(find.text('Obtenint els resultats de l’anàlisi…'), findsOneWidget);
    ready = true;
    await tester.pump(const Duration(seconds: 2));
    await _wait(tester);
    expect(find.textContaining('Global, '), findsOneWidget);
  });

  testWidgets('not ready in time: says so, and trying again asks again', (tester) async {
    var status = 'processant';
    final calls = <String>[];
    _api(
      calls: calls,
      report: () => http.Response(jsonEncode({'estat_proces': status, 'metriques': {}}), 200),
    );
    await _open(tester, '/results/7');
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(seconds: 2));
    }
    await _wait(tester);
    expect(find.text('No s’han pogut carregar els resultats'), findsOneWidget);
    expect(find.textContaining('S’ha esgotat el temps d’espera'), findsOneWidget);
    status = 'completat';
    await _press(tester, 'Torna-ho a provar');
    expect(find.textContaining('Global, '), findsOneWidget);
  });

  for (final (name, report) in [
    ('a server error', () => http.Response('{}', 500)),
    ('no connection', () => throw http.ClientException('Failed to fetch')),
  ]) {
    testWidgets('$name: says so, not that the analysis goes on', (tester) async {
      _api(report: report);
      await _open(tester, '/results/7');
      expect(find.text('No s’han pogut carregar els resultats'), findsOneWidget);
      expect(find.text('El servidor no ha pogut respondre. Comprova la connexió i torna-ho a provar.'), findsOneWidget);
      expect(find.textContaining('encara s’està processant'), findsNothing);
      expect(find.text('Torna-ho a provar'), findsOneWidget);
      await _press(tester, 'Torna al perfil');
      expect(_address, '/profile');
    });
  }

  testWidgets('a failed analysis: says so and repeats the category', (tester) async {
    _api(report: () => http.Response('{"estat_proces":"error"}', 200));
    await _open(tester, '/results/7');
    expect(find.text('No s’ha pogut analitzar la resposta'), findsOneWidget);
    expect(find.text('La gravació no s’ha pogut processar. Pots repetir l’entrevista.'), findsOneWidget);
    expect(find.text('Torna-ho a provar'), findsNothing);
    await _press(tester, 'Repeteix l’entrevista');
    expect(_address, '/interview/1?name=Programaci%C3%B3');
  });

  for (final status in [404, 403]) {
    testWidgets('a report that is not there or not yours ($status)', (tester) async {
      final calls = <String>[];
      _api(calls: calls, report: () => http.Response('{}', status));
      await _open(tester, '/results/7');
      expect(find.text('No s’ha trobat l’informe'), findsOneWidget);
      expect(find.text('Comprova l’enllaç o obre’l des del teu perfil.'), findsOneWidget);
      expect(find.text('Torna-ho a provar'), findsNothing);
      expect(calls, ['/entrevistas/7/informe']);
      await _press(tester, 'Torna al perfil');
      expect(_address, '/profile');
    });
  }

  testWidgets('a tab change fades in while the card takes its new height in 280 ms', (tester) async {
    await _open(tester, '/results/1', demo: true);
    final before = _panelHeight(tester);
    await tester.tap(_tab('Llenguatge'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));
    final half = _panelHeight(tester);
    final opacity = tester.widget<Opacity>(find.ancestor(of: _row('Estructura'), matching: find.byType(Opacity)).first);
    expect(opacity.opacity, inExclusiveRange(0, 1));
    await _wait(tester);
    final after = _panelHeight(tester);
    expect(half, inExclusiveRange(min(before, after), max(before, after)));
  });

  testWidgets('with reduced motion a new tab is there at once', (tester) async {
    await _open(tester, '/results/1', demo: true, still: true);
    await tester.tap(_tab('Llenguatge'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(AnimatedSize), findsNothing);
    final opacity = tester.widget<Opacity>(find.ancestor(of: _row('Estructura'), matching: find.byType(Opacity)).first);
    expect(opacity.opacity, 1);
  });

  testWidgets('a category name that wraps stands left, like the lines under it', (tester) async {
    await _open(tester, '/results/1', demo: true);
    expect(tester.widget<Text>(find.text('General')).textAlign, TextAlign.start);
  });

  for (final (wpm, position, at) in [
    (60, 'per sota del', .01),
    (98, 'per sota del', 18 / 120),
    (119, 'per sota del', 39 / 120),
    (120, 'dins del', 40 / 120),
    (142, 'dins del', 62 / 120),
    (170, 'dins del', 90 / 120),
    (171, 'per sobre del', 91 / 120),
    (176, 'per sobre del', 96 / 120),
    (230, 'per sobre del', .99),
  ]) {
    testWidgets('$wpm words per minute: $position rang ideal, marker on the bar', (tester) async {
      final metrics = _metrics();
      (metrics['audio_metrics'] as Map)['communication_rhythm_wpm'] = wpm;
      _api(metrics: metrics);
      await _open(tester, '/results/7?tab=veu');
      expect(find.text('$wpm paraules per minut, $position rang ideal', findRichText: true), findsOneWidget);
      expect(_at(tester, 'marker'), closeTo(at, .001));
      expect(_at(tester, 'ideal', (r) => r.left), closeTo(40 / 120, .001));
      expect(_at(tester, 'ideal', (r) => r.right), closeTo(90 / 120, .001));
      for (final label in ['120', 'ideal', '170']) {
        expect(find.text(label), findsOneWidget);
      }
    });
  }

  testWidgets('the speaking time and its parts are written out', (tester) async {
    await _open(tester, '/results/7?tab=veu');
    expect(find.text('80 % de la gravació', findRichText: true), findsOneWidget);
    expect(find.text('Parlant 80 %'), findsOneWidget);
    expect(find.text('Pauses 20 %'), findsOneWidget);
  });

  testWidgets('without audio measures the voice says so and draws nothing', (tester) async {
    _api(metrics: _metrics()..remove('audio_metrics'));
    await _open(tester, '/results/7?tab=veu');
    // Fluency, confidence, rhythm and speaking time.
    expect(find.text('Sense dades'), findsNWidgets(4));
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byKey(const ValueKey('marker')), findsNothing);
    expect(find.textContaining('Parlant'), findsNothing);
    expect(find.text('120'), findsNothing);
  });

  testWidgets('the measures of the language, and those of the content behind a button', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, '/results/7?tab=llenguatge');
    for (final (name, value) in [
      ('Contingut', '68'),
      ('Estructura', '70'),
      ('Riquesa lèxica', '55'),
      ('Qualitat de la resposta', '75'),
    ]) {
      expect(_in(name, value), findsOneWidget);
    }
    expect(_row('Densitat informativa'), findsNothing);
    var semantics = _disclosureSemantics(tester);
    expect(semantics.hasFlag(SemanticsFlag.hasExpandedState), isTrue);
    expect(semantics.hasFlag(SemanticsFlag.isExpanded), isFalse);
    expect(semantics.hasFlag(SemanticsFlag.isButton), isTrue);
    expect(semantics.hasAction(SemanticsAction.tap), isTrue);

    await _press(tester, _disclosure);
    for (final (name, value) in [
      ('Alineació amb la pregunta', '80'),
      ('Densitat informativa', '60'),
      ('Índex d’especificitat', '65'),
    ]) {
      expect(_in(name, value), findsOneWidget);
    }
    expect(_disclosureSemantics(tester).hasFlag(SemanticsFlag.isExpanded), isTrue);
    expect(_chevron(tester), .5);

    // It stays open while another tab is looked at.
    await tester.tap(_tab('Veu'));
    await _wait(tester);
    await tester.tap(_tab('Llenguatge'));
    await _wait(tester);
    expect(_row('Densitat informativa'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the keyboard opens and closes the content measures', (tester) async {
    await _open(tester, '/results/1?tab=llenguatge', demo: true);
    for (var i = 0; i < 12 && _focused(tester) != _disclosure; i++) {
      await _key(tester, LogicalKeyboardKey.tab);
    }
    expect(_focused(tester), _disclosure);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(_row('Densitat informativa'), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.space);
    expect(_row('Densitat informativa'), findsNothing);
  });

  for (final still in [false, true]) {
    testWidgets('the chevron ${still ? 'is turned at once with reduced motion' : 'turns in 250 ms'}', (tester) async {
      await _open(tester, '/results/1?tab=llenguatge', demo: true, still: still);
      await tester.ensureVisible(find.text(_disclosure));
      await tester.tap(find.text(_disclosure));
      await tester.pump();
      await tester.pump(still ? Duration.zero : const Duration(milliseconds: 100));
      expect(_chevron(tester), still ? .5 : inExclusiveRange(0, .5));
    });
  }

  testWidgets('the expression is that of the largest share, in Catalan', (tester) async {
    final metrics = _metrics();
    (metrics['video_metrics'] as Map)
      ..['emotion_distribution'] = {'positive': 20, 'neutral': 25, 'tense': 55}
      ..['dominant_emotion'] = 'neutral';
    _api(metrics: metrics);
    await _open(tester, '/results/7?tab=expressio');
    expect(find.text('Expressió tensa el 55 % de l’estona'), findsOneWidget);
    for (final entry in ['Positiva 20 %', 'Neutral 25 %', 'Tensa 55 %']) {
      expect(find.text(entry), findsOneWidget);
    }
    for (final word in ['tense', 'neutral', 'positive']) {
      expect(find.text(word), findsNothing);
    }
    expect(_in('Estabilitat emocional', '80'), findsOneWidget);
  });

  testWidgets('a share of nothing has no piece in the bar, and a tie keeps the order', (tester) async {
    final metrics = _metrics();
    (metrics['video_metrics'] as Map)['emotion_distribution'] = {'positive': 0, 'neutral': 50, 'tense': 50};
    _api(metrics: metrics);
    await _open(tester, '/results/7?tab=expressio');
    expect(find.text('Expressió neutral el 50 % de l’estona'), findsOneWidget);
    expect(find.text('Positiva 0 %'), findsOneWidget);
    final pieces = find.descendant(
        of: find.byWidgetPredicate((w) => w is SizedBox && w.height == 12), matching: find.byType(DecoratedBox));
    expect(pieces, findsNWidgets(2));
  });

  for (final (name, video) in [
    ('all shares are 0', {'emotion_distribution': {'positive': 0.0, 'neutral': 0.0, 'tense': 0.0}, 'dominant_emotion': 'neutral', 'emotional_stability': 0.0}),
    ('there are no video measures', null),
  ]) {
    testWidgets('no face read when $name', (tester) async {
      _api(metrics: _metrics(video: false)..addAll({if (video != null) 'video_metrics': video}));
      await _open(tester, '/results/7?tab=expressio');
      expect(find.text('No s’ha pogut llegir l’expressió en aquesta gravació.'), findsOneWidget);
      expect(find.textContaining('de l’estona'), findsNothing);
      expect(find.textContaining('Neutral'), findsNothing);
      expect(_in('Estabilitat emocional', 'Sense dades'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });
  }

  for (final (size, columns) in const [(Size(390, 844), 1), (Size(844, 390), 2), (Size(1440, 900), 2)]) {
    testWidgets('${size.width.toInt()}x${size.height.toInt()}: the measures stand in $columns columns', (tester) async {
      await _open(tester, '/results/1?tab=llenguatge', demo: true, size: size);
      final first = tester.getTopLeft(_row('Contingut')), second = tester.getTopLeft(_row('Estructura'));
      expect(second.dy == first.dy, columns == 2);
      expect(second.dx > first.dx, columns == 2);
    });
  }

  testWidgets('on a phone on its side the summary stands left of the panel', (tester) async {
    await _open(tester, '/results/1', demo: true, size: const Size(844, 390));
    final title = tester.getRect(find.text('General'));
    final sentence = tester.getRect(find.text(_sentence));
    expect(title.right, lessThan(sentence.left));
    expect(tester.getRect(_tab('Resum')).right, lessThan(sentence.left));
  });

  for (final size in const [
    Size(1440, 900),
    Size(1366, 650),
    Size(768, 1024),
    Size(390, 844),
    Size(360, 740),
    Size(844, 390),
  ]) {
    testWidgets('${size.width.toInt()}x${size.height.toInt()}: every tab fits', (tester) async {
      for (final query in ['', '?tab=resposta', '?tab=veu', '?tab=llenguatge', '?tab=expressio']) {
        await _open(tester, '/results/1$query', demo: true, size: size);
        expect(tester.takeException(), isNull, reason: query);
        expect(find.byType(AppTabs), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
