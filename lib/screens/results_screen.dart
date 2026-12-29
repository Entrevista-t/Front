import 'dart:math' show min;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/interview_models.dart';
import '../services/api_service.dart';
import '../services/demo_data.dart';
import '../services/nav.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import '../widgets/account_menu.dart';
import '../widgets/app_button.dart';
import '../widgets/app_icons.dart';
import '../widgets/app_shell.dart';
import '../widgets/app_tabs.dart';
import '../widgets/message_view.dart';
import '../widgets/metric_row.dart';
import '../widgets/score_ring.dart';
import '../widgets/screen_title.dart';

/// The report of one interview: its score, and its detail in five tabs. The address keeps the tab.
class ResultsScreen extends StatefulWidget {
  final String sessionId;

  const ResultsScreen({super.key, required this.sessionId});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

/// Why there is no report to show.
enum _Failure {
  /// Not ready in time: it may still come.
  unavailable,

  /// The server did not answer as it should, or could not be reached.
  server,
  analysis,
  unknown,
}

/// The first is the address without `?tab=`.
const _tabIds = ['', 'resposta', 'veu', 'llenguatge', 'expressio'];
const _tabLabels = ['Resum', 'Resposta', 'Veu', 'Llenguatge', 'Expressió'];

final _emoji = RegExp(
  r'[\p{Extended_Pictographic}\u{1F1E6}-\u{1F1FF}\u{1F3FB}-\u{1F3FF}\u{FE0F}\u{200D}]',
  unicode: true,
);

class _ResultsScreenState extends State<ResultsScreen> {
  InterviewResult? _result;

  /// Question, category and date; the report is shown without them.
  InterviewSession? _interview;

  /// Null with no result: still loading.
  _Failure? _failure;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final phone = context.isPhone && !context.isSide;
    return AppShell(
      title: 'Informe',
      leading: AppIconButton(AppIcons.back, label: 'Torna al perfil', onPressed: _toReports),
      trailing: const [AccountMenu()],
      // The panels differ in height: anchored at the top, nothing above them moves.
      topAligned: result != null,
      padding: result != null && phone ? const EdgeInsets.fromLTRB(kS20, 2, kS20, kS6) : null,
      body: result != null
          ? _buildReport(context, result)
          : _failure != null
              ? _buildFailure(_failure!)
              : _buildLoading(context),
    );
  }

  Future<void> _load() async {
    InterviewResult? result;
    InterviewSession? interview;
    _Failure? failure;
    try {
      result = await ApiService.getResults(widget.sessionId);
    } catch (e) {
      failure = _failureOf('$e');
    }
    // A failed analysis still needs its category, to repeat the interview.
    if (failure == null || failure == _Failure.analysis) {
      try {
        interview = await ApiService.getInterviewById(widget.sessionId);
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _result = result;
      _interview = interview;
      _failure = failure;
    });
  }

  // ApiService tells the cases apart only in its messages.
  _Failure _failureOf(String message) {
    if (message.contains('processament')) return _Failure.analysis;
    // Someone else's, not there, or not a number.
    if (RegExp(r'\((403|404|422)\)').hasMatch(message)) return _Failure.unknown;
    if (message.contains('esgotat')) return _Failure.unavailable;
    return _Failure.server;
  }

  void _retry() {
    setState(() => _failure = null);
    _load();
  }

  void _toReports() => context.goApp('/profile?tab=informes');

  /// A new interview of the same category, or home when the category is not known.
  Future<void> _again() async {
    final name = _interview?.categoryName;
    var to = '/home';
    try {
      final category = (await ApiService.getCategories()).where((c) => c.name == name).firstOrNull;
      if (category != null) to = '/interview/${category.id}?name=${Uri.encodeComponent(category.name)}';
    } catch (_) {}
    if (mounted) context.goApp(to);
  }

  Widget _buildLoading(BuildContext context) {
    return Semantics(
      liveRegion: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppSpinner(),
          const SizedBox(height: 28),
          ScreenTitle(
            'Informe',
            style: Theme.of(context).textTheme.headlineLarge!.copyWith(fontSize: context.isPhone ? 30 : 36),
          ),
          const SizedBox(height: kS12),
          Text(
            'Obtenint els resultats de l’anàlisi…',
            textAlign: TextAlign.center,
            style: appText(16, 500, height: 1.55, color: context.colors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildFailure(_Failure failure) {
    final (title, body) = switch (failure) {
      _Failure.unavailable => (
          'No s’han pogut carregar els resultats',
          'S’ha esgotat el temps d’espera i l’anàlisi encara s’està processant. Torna-ho a provar d’aquí a uns minuts.',
        ),
      _Failure.server => (
          'No s’han pogut carregar els resultats',
          'El servidor no ha pogut respondre. Comprova la connexió i torna-ho a provar.',
        ),
      _Failure.analysis => (
          'No s’ha pogut analitzar la resposta',
          'La gravació no s’ha pogut processar. Pots repetir l’entrevista.',
        ),
      _Failure.unknown => ('No s’ha trobat l’informe', 'Comprova l’enllaç o obre’l des del teu perfil.'),
    };
    void toProfile() => context.goApp('/profile');
    return MessageView(
      icon: AppIcons.warn,
      alert: true,
      title: title,
      body: body,
      actions: [
        if (failure == _Failure.unavailable || failure == _Failure.server) AppButton('Torna-ho a provar', onPressed: _retry),
        if (failure == _Failure.analysis) AppButton('Repeteix l’entrevista', onPressed: _again),
        AppButton(
          'Torna al perfil',
          // The only way on for an unknown report, so it looks like one.
          kind: failure == _Failure.unknown ? AppButtonKind.primary : AppButtonKind.text,
          onPressed: toProfile,
        ),
      ],
    );
  }

  Widget _buildReport(BuildContext context, InterviewResult r) {
    final query = GoRouterState.of(context).uri.queryParameters['tab'];
    final tab = _tabIds.contains(query) ? query! : '';
    final tabs = AppTabs(
      label: 'Informe',
      ids: _tabIds,
      labels: _tabLabels,
      current: tab,
      onChange: _openTab,
    );
    final again = AppButton('Nova entrevista', onPressed: _again);
    final panel = _buildPanel(context, r, tab);

    if (context.isSide) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 230,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummary(context, r),
                  const SizedBox(height: kS8),
                  tabs,
                  const SizedBox(height: kS8),
                  again,
                ],
              ),
            ),
            const SizedBox(width: kS24),
            Expanded(child: panel),
          ],
        ),
      );
    }
    final gap = SizedBox(height: context.isPhone ? kS12 : (context.isShort ? 14 : kS20));
    return SizedBox(
      width: min(820, MediaQuery.sizeOf(context).width),
      child: Column(
        children: [_buildSummary(context, r), gap, tabs, gap, panel, gap, again],
      ),
    );
  }

  void _openTab(String id) {
    final report = '/results/${widget.sessionId}';
    // A tab is not a page: "back" leaves the report at once.
    Router.neglect(context, () => context.goApp(id.isEmpty ? report : '$report?tab=$id'));
  }

  Widget _buildSummary(BuildContext context, InterviewResult r) {
    final side = context.isSide, phone = context.isPhone;
    final size = side ? 22.0 : (phone ? 25.0 : 32.0);
    final line = appText(side ? 14 : 16, 500, height: side ? 1.4 : (phone ? 1.45 : 1.55), color: context.colors.textSecondary);
    // The examples of the demo are of no day.
    final example = inDemo && (int.tryParse(widget.sessionId) ?? 0) >= DemoData.firstExampleId;
    final date = _interview?.date;
    final day = example ? 'Informe d’exemple' : (date == null ? null : longDate(date));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ScoreRing(r.overallScore),
        SizedBox(width: side ? 14 : (phone ? 18 : 26)),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScreenTitle(
                _interview?.categoryName ?? 'Informe',
                // Beside the ring, not centred over the date, also when the name wraps.
                textAlign: TextAlign.start,
                style: Theme.of(context).textTheme.headlineLarge!.copyWith(fontSize: size, letterSpacing: size * -.015),
              ),
              if (day != null) Text(day, textAlign: TextAlign.start, style: line),
              Text(
                'Global, ${r.label.toLowerCase()}',
                textAlign: TextAlign.start,
                style: line.merge(appText(line.fontSize!, 600, height: line.height, color: context.colors.textPrimary)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The card of the current tab. A change fades the new content in while the card takes its new height.
  Widget _buildPanel(BuildContext context, InterviewResult r, String tab) {
    final c = context.colors;
    final still = MediaQuery.disableAnimationsOf(context);
    final side = context.isSide, phone = context.isPhone;
    final radius = side || phone ? kRadiusXl : kRadiusGlass;
    Widget content = Padding(
      padding: side
          ? const EdgeInsets.symmetric(horizontal: 22, vertical: kS16)
          : phone
              ? const EdgeInsets.symmetric(horizontal: 18, vertical: kS16)
              : EdgeInsets.symmetric(horizontal: context.isShort ? 28 : kS32, vertical: context.isShort ? 22 : 28),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(tab),
        tween: Tween(begin: 0, end: 1),
        duration: still ? Duration.zero : const Duration(milliseconds: 250),
        curve: Curves.ease,
        builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
        child: DefaultTextStyle.merge(
          textAlign: TextAlign.start,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: switch (tab) {
              'resposta' => _buildAnswer(context, r),
              'veu' => _buildVoice(r),
              'llenguatge' => _buildLanguage(r),
              'expressio' => _buildExpression(r),
              _ => _buildOverview(context, r),
            },
          ),
        ),
      ),
    );
    if (!still) {
      content = AnimatedSize(
        duration: const Duration(milliseconds: 280),
        curve: const Cubic(.33, 1, .68, 1),
        alignment: Alignment.topCenter,
        child: content,
      );
    }
    return Container(
      width: double.infinity,
      decoration: c.cardShadow(radius),
      // A Container, so that the border takes its own pixel as in the design.
      child: Container(
        decoration: BoxDecoration(
          color: c.glassBg,
          border: Border.all(color: c.glassBorder),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: content,
      ),
    );
  }

  Widget _buildVerdict(BuildContext context, String text) {
    final size = context.isSide ? 21.0 : (context.isPhone ? 24.0 : (context.isShort ? 25.0 : 28.0));
    return Padding(
      padding: const EdgeInsets.only(bottom: kS16),
      child: Align(
        alignment: Alignment.centerLeft,
        child: _Balanced(
          text,
          Theme.of(context).textTheme.headlineMedium!.copyWith(fontSize: size, letterSpacing: size * -.015),
        ),
      ),
    );
  }

  List<Widget> _buildOverview(BuildContext context, InterviewResult r) {
    final extremes = r.readingExtremes;
    final quiet = appText(14, 500, height: 1.55, color: context.colors.textSecondary);
    const gap = SizedBox(height: 18);
    return [
      if (extremes != null)
        _buildVerdict(context, 'El teu punt fort és ${extremes.best}. On més pots guanyar és en ${extremes.worst}.'),
      MetricRow('Veu', r.voiceScore, onPressed: () => _openTab('veu')),
      gap,
      MetricRow('Llenguatge', r.languageScore, onPressed: () => _openTab('llenguatge')),
      gap,
      MetricRow('Expressió', r.expressionScore, onPressed: () => _openTab('expressio')),
      const SizedBox(height: 22),
      Row(
        children: [
          AppIcon(AppIcons.pdf, color: context.colors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              inDemo
                  ? 'En una sessió real, l’informe també arriba en PDF per correu. A la demo no s’envia res.'
                  : 'Aquest informe també s’envia en PDF al teu correu.',
              style: quiet,
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildAnswer(BuildContext context, InterviewResult r) {
    final question = _interview?.questionText;
    final transcript = r.transcript?.trim() ?? '';
    final body = appText(16, 500, height: 1.55, color: context.colors.textSecondary);
    Widget heading(String text) => Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        );
    return [
      if (question != null) _buildVerdict(context, question),
      heading('Què en diu l’anàlisi'),
      const SizedBox(height: kS4),
      Text(_comment(r), style: body),
      const SizedBox(height: 18),
      // The demo's answers are cut short.
      heading(inDemo ? 'La teva resposta, fragment' : 'La teva resposta'),
      const SizedBox(height: kS4),
      Text(transcript.isEmpty ? 'Sense dades' : '«$transcript»', style: body),
    ];
  }

  /// The written comment without emoji; the server's own error texts count as none.
  String _comment(InterviewResult r) {
    final text = r.llmFeedback?.replaceAll(_emoji, '').trim() ?? '';
    if (text.isEmpty || text.startsWith('[Error]') || text.contains('GEMINI_API_KEY')) {
      return 'El comentari escrit no està disponible per a aquesta sessió.';
    }
    return text;
  }

  // The next three panels are lists of their measures.

  List<Widget> _buildVoice(InterviewResult r) {
    final timed = r.durationTotal != null && r.activeSpeechTime != null;
    final wpm = r.communicationRhythmWpm;
    return [
      MetricRow(
        'Fluïdesa',
        wpm != null || timed ? r.fluencyScore : null,
        description: 'Combina el ritme de parla i la proporció de temps parlant.',
      ),
      const SizedBox(height: 18),
      MetricRow(
        'Seguretat',
        r.confidenceIndex != null ? r.confidenceScore : null,
        description: 'Índex de confiança basat en el to de veu i la fermesa.',
      ),
      const SizedBox(height: 18),
      Text('Paraules per minut: ${wpm?.round() ?? 'Sense dades'}'),
      Text('Temps de parla: ${timed ? '${r.speechRatio.round()} %' : 'Sense dades'}'),
    ];
  }

  List<Widget> _buildLanguage(InterviewResult r) {
    double? percent(double? share) => share == null ? null : (share * 100).clamp(0, 100).toDouble();
    final rows = [
      (
        'Contingut',
        (r.questionAlignment ?? r.informationDensity ?? r.specificityIndex) != null ? r.contentScore : null,
        'Mitjana d’alineació amb la pregunta, densitat informativa i especificitat.',
      ),
      ('Estructura', percent(r.discourseCoherence), 'Connexió lògica entre les idees exposades.'),
      ('Riquesa lèxica', percent(r.lexicalRichness), 'Varietat del vocabulari de la resposta.'),
      ('Qualitat de la resposta', percent(r.answerQualityScore), 'Com de bé la resposta aborda la pregunta.'),
      ('Alineació amb la pregunta', percent(r.questionAlignment), 'Com de relacionada està la resposta amb la pregunta.'),
      ('Densitat informativa', percent(r.informationDensity), 'Paraules amb contingut rellevant respecte al total.'),
      ('Índex d’especificitat', percent(r.specificityIndex), 'Grau de concreció, sense generalitats.'),
    ];
    return [
      for (final (i, (name, value, description)) in rows.indexed) ...[
        if (i > 0) const SizedBox(height: 18),
        MetricRow(name, value, description: description),
      ],
    ];
  }

  List<Widget> _buildExpression(InterviewResult r) {
    const names = {'positive': 'Positiva', 'neutral': 'Neutral', 'tense': 'Tensa'};
    return [
      MetricRow('Estabilitat emocional', r.expressionScore, description: 'Consistència de les expressions facials.'),
      const SizedBox(height: 18),
      Text('Emoció predominant: ${names[r.dominantEmotion] ?? 'Sense dades'}'),
    ];
  }
}

/// A heading with lines of even length, as the design balances them: the narrowest width that takes no more lines
/// than the whole one.
class _Balanced extends StatelessWidget {
  final String text;
  final TextStyle style;

  const _Balanced(this.text, this.style);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          );
          int lines(double width) {
            painter.layout(maxWidth: width);
            return painter.computeLineMetrics().length;
          }

          final whole = lines(constraints.maxWidth);
          var low = 0.0, high = constraints.maxWidth;
          while (high - low > 1) {
            final half = (low + high) / 2;
            lines(half) > whole ? low = half : high = half;
          }
          painter.dispose();
          return SizedBox(width: high, child: Text(text, style: style));
        },
      );
}
