import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/models/interview_models.dart';
import 'package:app/services/api_service.dart';
import 'package:app/services/demo_data.dart';

// Invented measures in the shape of the API. `stability` is a deviation: 1 minus the score.
Map<String, dynamic> _metrics(
  num speaking,
  num total,
  num confidence,
  num wpm,
  List<num> text, // alignment, coherence, density, specificity
  num lexical,
  num quality,
  num stability,
  List<num> shares,
) =>
    {
      'audio_metrics': {
        'duration_total': total,
        'active_speech_time': speaking,
        'confidence_index': {'score': confidence},
        'communication_rhythm_wpm': wpm,
      },
      'text_metrics': {
        'question_alignment': text[0],
        'discourse_coherence': {'global_coherence': text[1]},
        'information_density': text[2],
        'specificity_index': text[3],
        'lexical_richness': lexical,
      },
      'video_metrics': {
        'emotion_distribution': {'positive': shares[0], 'neutral': shares[1], 'tense': shares[2]},
        'emotional_stability': stability,
      },
      'answer_quality_score': quality,
    };

InterviewResult _result(Map<String, dynamic> metrics) =>
    InterviewResult.fromJson({'id_entrevista': 1, 'estat_proces': 'completat', 'metriques': metrics});

InterviewSession _session(int id, String category, Map<String, dynamic>? metrics, [String status = 'completat']) =>
    InterviewSession(id: '$id', date: DateTime(2026, 12, 1), status: status, metriques: metrics, categoryName: category);

const _software = 'Enginyeria de Software';

final _rows = {
  1: _metrics(47.5, 60, 0.72, 142, [0.78, 0.75, 0.65, 0.70], 0.68, 0.72, 0.22, [25, 60, 15]),
  3: _metrics(50, 64, 0.66, 158, [0.74, 0.68, 0.71, 0.64], 0.70, 0.67, 0.31, [16, 66, 18]),
  5: _metrics(37, 61, 0.60, 116, [0.70, 0.64, 0.57, 0.52], 0.65, 0.64, 0.30, [18, 55, 27]),
  6: _metrics(41, 58, 0.58, 176, [0.68, 0.61, 0.60, 0.55], 0.62, 0.61, 0.43, [21, 48, 31]),
  7: _metrics(29, 55, 0.49, 98, [0.59, 0.55, 0.48, 0.41], 0.57, 0.54, 0.38, [12, 57, 31]),
  8: _metrics(46, 59, 0.68, 138, [0.76, 0.70, 0.63, 0.66], 0.67, 0.70, 0.26, [27, 58, 15]),
  9: _metrics(44, 62, 0.63, 128, [0.73, 0.72, 0.61, 0.58], 0.64, 0.68, 0.29, [20, 63, 17]),
  10: _metrics(45, 61, 0.65, 134, [0.75, 0.69, 0.60, 0.57], 0.66, 0.67, 0.32, [17, 60, 23]),
};

void main() {
  // content, fluency, structure, confidence, lexical, quality, stability, overall, voice, language, expression, speak %
  const expected = <int, List<double>>{
    1: [71, 88.55, 75, 72, 68, 72, 78, 72, 80.27, 71.5, 78, 79],
    3: [69.67, 84.58, 68, 66, 70, 67, 69, 69, 75.29, 68.67, 69, 78],
    5: [59.67, 70.33, 64, 60, 65, 64, 70, 64, 65.16, 63.17, 70, 61],
    6: [61, 74.66, 61, 58, 62, 61, 57, 61, 66.33, 61.25, 57, 71],
    7: [49.33, 60.16, 55, 49, 57, 54, 62, 55, 54.58, 53.83, 62, 53],
    8: [68.33, 86.57, 70, 68, 67, 70, 74, 70, 77.28, 68.83, 74, 78],
    9: [64, 79.62, 72, 63, 64, 68, 71, 68, 71.31, 67, 71, 71],
    10: [64, 83.09, 69, 65, 66, 67, 68, 67, 74.05, 66.5, 68, 74],
  };

  for (final MapEntry(key: id, value: row) in expected.entries) {
    test('session $id has the figures of the design', () {
      final r = _result(_rows[id]!);
      final actual = [
        r.contentScore, r.fluencyScore, r.structureScore, r.confidenceScore, r.lexicalScore,
        r.answerQualityPercent, r.emotionalConsistencyScore!, r.overallScore, r.voiceScore!,
        r.languageScore!, r.expressionScore!, r.speechRatio.roundToDouble(),
      ];
      for (var i = 0; i < row.length; i++) {
        expect(actual[i], closeTo(row[i], 0.01), reason: 'column $i');
      }
      expect(r.label, 'Correcte');
    });

    test('demo interview $id has the same figures', () {
      final interview = DemoData.interviews.singleWhere((i) => i['id'] == id);
      final r = _result(interview['metriques'] as Map<String, dynamic>);
      expect(r.overallScore, closeTo(row[7], 0.01));
      expect(r.voiceScore, closeTo(row[8], 0.01));
      expect(r.languageScore, closeTo(row[9], 0.01));
      expect(r.expressionScore, closeTo(row[10], 0.01));
    });
  }

  test('sessions 2 and 4, in progress and failed, have no score', () {
    expect(_session(2, _software, null, 'processant').overallScore, isNull);
    expect(_session(4, 'Màrqueting', _rows[1], 'error').overallScore, isNull);
  });

  test('mean and best of the history', () {
    final history = [
      _session(1, 'General', _rows[1]),
      _session(2, _software, null, 'processant'),
      _session(3, _software, _rows[3]),
      _session(4, 'Màrqueting', null, 'error'),
      _session(5, 'General', _rows[5]),
      _session(6, 'Màrqueting', _rows[6]),
      _session(7, 'General', _rows[7]),
    ];

    expect(meanScore(history), 64);
    expect(bestScore(history, _software), 69);
    expect(bestScore(history, 'General'), 72);
    expect(bestScore(history, 'Màrqueting'), 61);
    expect(bestScore(history, 'Finances'), isNull);
    expect(meanScore([]), isNull);
  });

  test('the demo history has the mean and best of the design', () {
    SharedPreferences.setMockInitialValues({});
    ApiService.demo = true;
    addTearDown(() => ApiService.demo = false);
    return ApiService.getHome().then((home) {
      expect(meanScore(home.sessions), 64);
      expect(bestScore(home.sessions, _software), 69);
      expect(bestScore(home.sessions, 'General'), 72);
      expect(bestScore(home.sessions, 'Màrqueting'), 61);
    });
  });

  final noStability = <String, void Function(Map<String, dynamic>)>{
    'emotional_stability missing': (m) => (m['video_metrics'] as Map).remove('emotional_stability'),
    'emotion_distribution missing': (m) => (m['video_metrics'] as Map).remove('emotion_distribution'),
    'video_metrics missing': (m) => m.remove('video_metrics'),
    'three shares 0': (m) => m['video_metrics'] = {
          'emotion_distribution': {'positive': 0.0, 'neutral': 0.0, 'tense': 0.0},
          'emotional_stability': 0.0,
        },
  };
  for (final MapEntry(key: name, value: change) in noStability.entries) {
    test('no stability score with $name', () {
      final metrics = jsonDecode(jsonEncode(_rows[3])) as Map<String, dynamic>;
      change(metrics);
      final r = _result(metrics);

      expect(r.emotionalConsistencyScore, isNull);
      expect(r.expressionScore, isNull);
      // Median of 66, 67, 68, 69.67, 70, 84.58: counting stability as 69 or 100 would give another value.
      expect(r.overallScore, closeTo(68.83, 0.01));
      expect(r.readingExtremes, (best: 'la veu', worst: 'el llenguatge'));
    });
  }

  test('metrics with missing keys do not throw', () {
    for (final metrics in <Map<String, dynamic>>[
      {},
      {'audio_metrics': <String, dynamic>{}, 'text_metrics': <String, dynamic>{}, 'video_metrics': <String, dynamic>{}},
    ]) {
      final r = _result(metrics);
      expect(r.overallScore, 0);
      expect(r.voiceScore, isNull);
      expect(r.languageScore, isNull);
      expect(r.expressionScore, isNull);
      expect(r.readingExtremes, isNull);
      expect(_session(1, 'General', metrics).overallScore, isNull);
    }
  });

  test('the summary names the strongest and weakest reading; ties keep the order', () {
    expect(_result(_rows[1]!).readingExtremes, (best: 'la veu', worst: 'el llenguatge'));
    final tie = _result({
      'audio_metrics': {'confidence_index': 0.5},
      'text_metrics': {'lexical_richness': 0.5},
      'video_metrics': {
        'emotion_distribution': {'neutral': 100},
        'emotional_stability': 0.5,
      },
    });
    expect(tie.readingExtremes, (best: 'la veu', worst: 'l’expressió'));
    expect(_result({'audio_metrics': {'confidence_index': 0.5}}).readingExtremes, isNull);
  });

  test('a failed text analysis, which sends quality 0, does not count against the language', () {
    final metrics = jsonDecode(jsonEncode(_rows[1])) as Map<String, dynamic>;
    metrics['answer_quality_score'] = 0.0;
    // Content, structure and lexical richness: 71, 75 and 68.
    expect(_result(metrics).languageScore, closeTo(214 / 3, 0.01));
    expect(_result({'answer_quality_score': 0.0}).languageScore, isNull);
  });

  test('labels change at 75 and 50', () {
    expect([75, 74.9, 50, 49.9].map((v) => scoreLabel(v.toDouble())),
        ['Fort', 'Correcte', 'Correcte', 'A treballar']);
  });

  test('Catalan dates', () {
    expect(shortDate(DateTime(2026, 12, 18)), '18 des.');
    expect(longDate(DateTime(2026, 12, 18)), '18 de desembre de 2026');
    expect(longDate(DateTime(2027, 4, 1)), '1 d’abril de 2027');
  });

  test('home data asks each list once and keeps one sample question per category', () async {
    SharedPreferences.setMockInitialValues({});
    final asked = <String>[];
    ApiService.httpClient = MockClient((request) async {
      asked.add(request.url.path);
      return http.Response(
        jsonEncode(switch (request.url.path) {
          '/entrevistas/me' => [
              {'id': 1, 'id_pregunta': 5, 'data_hora': '2026-12-01T10:00:00'},
            ],
          '/preguntas' => [
              {'id': 5, 'text_pregunta': 'Primera?', 'id_categoria': 3},
              {'id': 6, 'text_pregunta': 'Segona?', 'id_categoria': 3},
              {'id': 7, 'text_pregunta': 'Sense categoria?', 'id_categoria': null},
            ],
          _ => [
              {'id': 3, 'nom': 'General'},
            ],
        }),
        200,
      );
    });

    final home = await ApiService.getHome();

    expect(asked..sort(), ['/categorias', '/entrevistas/me', '/preguntas']);
    expect(home.categories.single.name, 'General');
    expect(home.sessions.single.categoryName, 'General');
    expect(home.samples, {'3': 'Primera?'});
  });
}
