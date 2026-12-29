/// Invented sample data for the public demo, in the exact shape of the API.
/// Nobody is quoted: categories, answers, scores and comments are made up.
class DemoData {
  DemoData._();

  static const user = <String, dynamic>{
    'id': 0,
    'nom': 'Compte demo',
    'email': 'demo@exemple.cat',
    'data_creacio': '2026-11-14T10:00:00',
    'url_foto': null,
  };

  static const categories = <Map<String, dynamic>>[
    {
      'id': 1,
      'nom': 'Enginyeria de Software',
      'descripcio': 'Algorismes, arquitectura i sistemes',
    },
    {
      'id': 2,
      'nom': 'Disseny UX/UI',
      'descripcio': 'UX/UI, prototipatge i recerca',
    },
    {
      'id': 3,
      'nom': 'General',
      'descripcio': 'Preguntes que surten a qualsevol entrevista',
    },
    {
      'id': 4,
      'nom': 'Màrqueting',
      'descripcio': 'Campanyes, marca i resultats',
    },
    {
      'id': 5,
      'nom': 'Finances',
      'descripcio': 'Comptabilitat, anàlisi i pressupostos',
    },
    {
      'id': 6,
      'nom': 'Recursos humans i administració de personal',
      'descripcio': 'Selecció, equips i conflictes',
    },
  ];

  static const questions = <Map<String, dynamic>>[
    {
      'id': 1,
      'text_pregunta': 'Com decideixes que un codi ja està prou bé per publicar-lo?',
      'id_categoria': 1,
    },
    {
      'id': 2,
      'text_pregunta': 'Com sabries si un disseny confon la gent?',
      'id_categoria': 2,
    },
    {
      'id': 3,
      'text_pregunta': 'Explica’m un repte que hagis resolt recentment.',
      'id_categoria': 3,
    },
    {
      'id': 4,
      'text_pregunta': 'Com sabries si una campanya ha funcionat?',
      'id_categoria': 4,
    },
    {
      'id': 5,
      'text_pregunta': 'Com explicaries un pressupost a algú que no hi entén?',
      'id_categoria': 5,
    },
    {
      'id': 6,
      'text_pregunta': 'Com gestionaries un conflicte entre dues persones de l’equip?',
      'id_categoria': 6,
    },
    {
      'id': 7,
      'text_pregunta': 'Quines són les teves principals fortaleses?',
      'id_categoria': 3,
    },
    {
      'id': 8,
      'text_pregunta': 'On et veus d’aquí a cinc anys?',
      'id_categoria': 3,
    },
  ];

  /// Reports from this id on exist only to be opened after a mock interview:
  /// they are not part of the history, the mean or the chart.
  static const firstExampleId = 8;

  /// Newest first.
  static const interviews = <Map<String, dynamic>>[
    {
      'id': 1,
      'id_usuari': 0,
      'id_pregunta': 3,
      'data_hora': '2026-12-18T10:00:00',
      'url_video': null,
      'url_informe_pdf': null,
      'estat_proces': 'completat',
      'metriques': {
        'transcript': 'A pràctiques, l’aplicació trigava vuit segons a obrir-se. Vaig mesurar cada pas, vaig trobar una consulta repetida i la vaig agrupar. Vam baixar a dos segons. El que més em va costar va ser convèncer l’equip de mesurar abans de tocar res…',
        'audio_metrics': {
          'duration_total': 60,
          'active_speech_time': 47.5,
          'confidence_index': {
            'score': 0.72,
          },
          'communication_rhythm_wpm': 142,
        },
        'text_metrics': {
          'question_alignment': 0.78,
          'discourse_coherence': {
            'global_coherence': 0.75,
          },
          'information_density': 0.65,
          'specificity_index': 0.7,
          'lexical_richness': 0.68,
        },
        'video_metrics': {
          'emotion_distribution': {
            'positive': 25,
            'neutral': 60,
            'tense': 15,
          },
          'dominant_emotion': 'neutral',
          'emotional_stability': 0.22,
        },
        'llm_feedback': 'Expliques un cas real i dones xifres, i això fa creïble la resposta. La situació, però, arriba després de la solució. Comença pel context en una frase i segueix el mètode STAR: situació, tasca, acció i resultat.',
        'answer_quality_score': 0.72,
      },
    },
    {
      'id': 2,
      'id_usuari': 0,
      'id_pregunta': 1,
      'data_hora': '2026-12-16T10:00:00',
      'url_video': null,
      'url_informe_pdf': null,
      'estat_proces': 'processant',
      'metriques': null,
    },
    {
      'id': 3,
      'id_usuari': 0,
      'id_pregunta': 1,
      'data_hora': '2026-12-12T10:00:00',
      'url_video': null,
      'url_informe_pdf': null,
      'estat_proces': 'completat',
      'metriques': {
        'transcript': 'Primer miro que faci el que toca i que hi hagi proves dels casos que fallen més. Després demano una revisió. Si el que queda són detalls d’estil, ho apunto i ho publico…',
        'audio_metrics': {
          'duration_total': 64,
          'active_speech_time': 50,
          'confidence_index': {
            'score': 0.66,
          },
          'communication_rhythm_wpm': 158,
        },
        'text_metrics': {
          'question_alignment': 0.74,
          'discourse_coherence': {
            'global_coherence': 0.68,
          },
          'information_density': 0.71,
          'specificity_index': 0.64,
          'lexical_richness': 0.7,
        },
        'video_metrics': {
          'emotion_distribution': {
            'positive': 16,
            'neutral': 66,
            'tense': 18,
          },
          'dominant_emotion': 'neutral',
          'emotional_stability': 0.31,
        },
        'llm_feedback': 'Dones un criteri clar i es nota que l’has fet servir. Hi falta un exemple concret: explica una vegada que vas decidir esperar i què va passar. El ritme s’accelera quan parles de proves.',
        'answer_quality_score': 0.67,
      },
    },
    {
      'id': 4,
      'id_usuari': 0,
      'id_pregunta': 4,
      'data_hora': '2026-12-05T10:00:00',
      'url_video': null,
      'url_informe_pdf': null,
      'estat_proces': 'error',
      'metriques': null,
    },
    {
      'id': 5,
      'id_usuari': 0,
      'id_pregunta': 7,
      'data_hora': '2026-11-28T10:00:00',
      'url_video': null,
      'url_informe_pdf': null,
      'estat_proces': 'completat',
      'metriques': {
        'transcript': 'Diria que soc una persona organitzada i que aprenc de pressa. També treballo bé en equip… m’adapto força. Quan hi ha molta feina, faig llistes i ho vaig tancant per ordre…',
        'audio_metrics': {
          'duration_total': 61,
          'active_speech_time': 37,
          'confidence_index': {
            'score': 0.6,
          },
          'communication_rhythm_wpm': 116,
        },
        'text_metrics': {
          'question_alignment': 0.7,
          'discourse_coherence': {
            'global_coherence': 0.64,
          },
          'information_density': 0.57,
          'specificity_index': 0.52,
          'lexical_richness': 0.65,
        },
        'video_metrics': {
          'emotion_distribution': {
            'positive': 18,
            'neutral': 55,
            'tense': 27,
          },
          'dominant_emotion': 'neutral',
          'emotional_stability': 0.3,
        },
        'llm_feedback': 'Les fortaleses són bones però queden com una llista. Tria’n una, la que més encaixi amb la feina, i explica un moment en què es va notar. Prepara la primera frase per evitar les pauses del començament.',
        'answer_quality_score': 0.64,
      },
    },
    {
      'id': 6,
      'id_usuari': 0,
      'id_pregunta': 4,
      'data_hora': '2026-11-21T10:00:00',
      'url_video': null,
      'url_informe_pdf': null,
      'estat_proces': 'completat',
      'metriques': {
        'transcript': 'Miraria les vendes, i també quanta gent nova ha arribat. Dependria de l’objectiu, perquè si és donar a conèixer la marca potser les vendes no es mouen de seguida…',
        'audio_metrics': {
          'duration_total': 58,
          'active_speech_time': 41,
          'confidence_index': {
            'score': 0.58,
          },
          'communication_rhythm_wpm': 176,
        },
        'text_metrics': {
          'question_alignment': 0.68,
          'discourse_coherence': {
            'global_coherence': 0.61,
          },
          'information_density': 0.6,
          'specificity_index': 0.55,
          'lexical_richness': 0.62,
        },
        'video_metrics': {
          'emotion_distribution': {
            'positive': 21,
            'neutral': 48,
            'tense': 31,
          },
          'dominant_emotion': 'neutral',
          'emotional_stability': 0.43,
        },
        'llm_feedback': 'Relaciones la mesura amb l’objectiu, que és el que es busca. Parles molt de pressa i les idees s’atropellen. Tria un objectiu, digues una sola mesura i explica com la seguiries.',
        'answer_quality_score': 0.61,
      },
    },
    {
      'id': 7,
      'id_usuari': 0,
      'id_pregunta': 8,
      'data_hora': '2026-11-14T10:00:00',
      'url_video': null,
      'url_informe_pdf': null,
      'estat_proces': 'completat',
      'metriques': {
        'transcript': 'Doncs… no ho sé ben bé. M’agradaria tenir una feina estable i continuar aprenent. Potser portar algun equip, si surt l’oportunitat…',
        'audio_metrics': {
          'duration_total': 55,
          'active_speech_time': 29,
          'confidence_index': {
            'score': 0.49,
          },
          'communication_rhythm_wpm': 98,
        },
        'text_metrics': {
          'question_alignment': 0.59,
          'discourse_coherence': {
            'global_coherence': 0.55,
          },
          'information_density': 0.48,
          'specificity_index': 0.41,
          'lexical_richness': 0.57,
        },
        'video_metrics': {
          'emotion_distribution': {
            'positive': 12,
            'neutral': 57,
            'tense': 31,
          },
          'dominant_emotion': 'neutral',
          'emotional_stability': 0.38,
        },
        'llm_feedback': 'És una resposta sincera però poc concreta. Pensa en una etapa: què vols haver après d’aquí a dos anys i com hi ajuda aquesta feina. Hi ha silencis llargs a l’inici; assaja les dues primeres frases.',
        'answer_quality_score': 0.54,
      },
    },
    {
      'id': 8,
      'id_usuari': 0,
      'id_pregunta': 2,
      'data_hora': '2026-12-18T10:00:00',
      'url_video': null,
      'url_informe_pdf': null,
      'estat_proces': 'completat',
      'metriques': {
        'transcript': 'Ho provaria amb cinc persones i els demanaria una tasca concreta, sense ajudar-les. Si dubten al mateix lloc, el problema és del disseny i no seu…',
        'audio_metrics': {
          'duration_total': 59,
          'active_speech_time': 46,
          'confidence_index': {
            'score': 0.68,
          },
          'communication_rhythm_wpm': 138,
        },
        'text_metrics': {
          'question_alignment': 0.76,
          'discourse_coherence': {
            'global_coherence': 0.7,
          },
          'information_density': 0.63,
          'specificity_index': 0.66,
          'lexical_richness': 0.67,
        },
        'video_metrics': {
          'emotion_distribution': {
            'positive': 27,
            'neutral': 58,
            'tense': 15,
          },
          'dominant_emotion': 'neutral',
          'emotional_stability': 0.26,
        },
        'llm_feedback': 'Proposes una prova concreta i dius què hi buscaries. Hi falta què faries després: explica com canviaries el disseny i com comprovaries que ha millorat.',
        'answer_quality_score': 0.7,
      },
    },
    {
      'id': 9,
      'id_usuari': 0,
      'id_pregunta': 5,
      'data_hora': '2026-12-18T10:00:00',
      'url_video': null,
      'url_informe_pdf': null,
      'estat_proces': 'completat',
      'metriques': {
        'transcript': 'Començaria per tres xifres: quant entra, quant surt i què queda. Després ho compararia amb les despeses de casa, que tothom coneix…',
        'audio_metrics': {
          'duration_total': 62,
          'active_speech_time': 44,
          'confidence_index': {
            'score': 0.63,
          },
          'communication_rhythm_wpm': 128,
        },
        'text_metrics': {
          'question_alignment': 0.73,
          'discourse_coherence': {
            'global_coherence': 0.72,
          },
          'information_density': 0.61,
          'specificity_index': 0.58,
          'lexical_richness': 0.64,
        },
        'video_metrics': {
          'emotion_distribution': {
            'positive': 20,
            'neutral': 63,
            'tense': 17,
          },
          'dominant_emotion': 'neutral',
          'emotional_stability': 0.29,
        },
        'llm_feedback': 'L’ordre és clar i la comparació ajuda a entendre-ho. Afegeix-hi un exemple amb números i acaba amb la decisió que es pot prendre a partir del pressupost.',
        'answer_quality_score': 0.68,
      },
    },
    {
      'id': 10,
      'id_usuari': 0,
      'id_pregunta': 6,
      'data_hora': '2026-12-18T10:00:00',
      'url_video': null,
      'url_informe_pdf': null,
      'estat_proces': 'completat',
      'metriques': {
        'transcript': 'Primer parlaria amb cadascuna per separat per entendre què ha passat. Després les reuniria i buscaríem un acord sobre com treballar a partir d’ara…',
        'audio_metrics': {
          'duration_total': 61,
          'active_speech_time': 45,
          'confidence_index': {
            'score': 0.65,
          },
          'communication_rhythm_wpm': 134,
        },
        'text_metrics': {
          'question_alignment': 0.75,
          'discourse_coherence': {
            'global_coherence': 0.69,
          },
          'information_density': 0.6,
          'specificity_index': 0.57,
          'lexical_richness': 0.66,
        },
        'video_metrics': {
          'emotion_distribution': {
            'positive': 17,
            'neutral': 60,
            'tense': 23,
          },
          'dominant_emotion': 'neutral',
          'emotional_stability': 0.32,
        },
        'llm_feedback': 'Escoltes les dues parts abans d’actuar i ho expliques per ordre. Concreta-ho amb un cas viscut i digues com faries el seguiment de l’acord.',
        'answer_quality_score': 0.67,
      },
    },
  ];
}
