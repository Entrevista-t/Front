// The panels of the three readings, and what only they draw.
part of 'results_screen.dart';

/// Between these words per minute the rhythm counts as ideal.
const _idealLow = 120, _idealHigh = 170;

/// Where a rhythm stands on the range bar, as a part of its width: the bar runs from 80 to 200 words per minute, and
/// the marker stays on it.
double _onRange(num wpm) => ((wpm - 80) / 120).clamp(.01, .99).toDouble();

Widget _heading(BuildContext context, String text) => Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );

/// The measures in two columns, and in one on a phone held upright.
Widget _grid(BuildContext context, List<Widget> cells) {
  final columns = context.isPhone ? 1 : 2;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < cells.length; i += columns) ...[
        if (i > 0) const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var j = i; j < i + columns; j++) ...[
              if (j > i) const SizedBox(width: 40),
              Expanded(child: j < cells.length ? cells[j] : const SizedBox()),
            ],
          ],
        ),
      ],
    ],
  );
}

/// A bar cut into shares of a whole. A share of nothing has no piece.
Widget _partsBar(List<(int, Color)> parts, double height) {
  final drawn = parts.where((p) => p.$1 > 0).toList();
  return ExcludeSemantics(
    child: SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (share, color)) in drawn.indexed) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              flex: share,
              child: DecoratedBox(
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(kRadius6)),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

/// What the colours of a parts bar stand for, with their figures.
Widget _legend(BuildContext context, List<(String, Color)> entries) => Wrap(
      spacing: 18,
      runSpacing: kS4,
      children: [
        for (final (text, color) in entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 7),
              Text(text, style: appText(14, 500, height: 1.55, color: context.colors.textSecondary)),
            ],
          ),
      ],
    );

List<Widget> _voicePanel(BuildContext context, InterviewResult r) {
  final wpm = r.communicationRhythmWpm;
  final timed = (r.durationTotal ?? 0) > 0 && r.activeSpeechTime != null;
  final rhythm = _rhythm(context, wpm?.round());
  final speech = _speech(context, timed ? r.speechRatio.round() : null);
  return [
    _grid(context, [
      MetricRow(
        'Fluïdesa',
        wpm != null || timed ? r.fluencyScore : null,
        description: 'Combina el ritme de parla i la proporció de temps parlant.',
      ),
      MetricRow(
        'Seguretat',
        r.confidenceIndex != null ? r.confidenceScore : null,
        description: 'Índex de confiança basat en el to de veu i la fermesa.',
      ),
    ]),
    SizedBox(height: context.isPhone ? kS20 : 26),
    if (context.isPhone) ...[
      rhythm,
      const SizedBox(height: 18),
      speech,
    ] else
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Expanded(child: rhythm), const SizedBox(width: 40), Expanded(child: speech)],
      ),
  ];
}

/// A figure under its heading, said in a sentence, and the bar that draws it.
Widget _figure(BuildContext context, String title, String? figure, String rest, List<Widget> bar) {
  final quiet = appText(15, 500, height: 1.55, color: context.colors.textSecondary);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(context, title),
      const SizedBox(height: 2),
      if (figure == null)
        Text('Sense dades', style: quiet)
      else ...[
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: figure,
                style: appText(22, 600, color: context.colors.textPrimary)
                    .copyWith(fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()]),
              ),
              // A little more room than a plain space after the large figure.
              const TextSpan(text: ' ', style: TextStyle(letterSpacing: kS4)),
              TextSpan(text: rest),
            ],
          ),
          style: quiet,
        ),
        const SizedBox(height: kS12),
        ...bar,
      ],
    ],
  );
}

Widget _rhythm(BuildContext context, int? wpm) {
  final c = context.colors;
  final position = wpm == null
      ? ''
      : wpm < _idealLow
          ? 'per sota del'
          : wpm > _idealHigh
              ? 'per sobre del'
              : 'dins del';
  final from = _onRange(_idealLow), to = _onRange(_idealHigh);
  return _figure(context, 'Ritme', wpm?.toString(), 'paraules per minut, $position rang ideal', [
    if (wpm != null) ...[
      LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 6,
                decoration: BoxDecoration(color: c.track, borderRadius: BorderRadius.circular(kRadius6)),
              ),
              Positioned(
                left: width * from,
                width: width * (to - from),
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  key: const ValueKey('ideal'),
                  decoration: BoxDecoration(
                    color: c.mark.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(kRadius6),
                  ),
                ),
              ),
              Positioned(
                left: width * _onRange(wpm) - 8,
                top: -5,
                child: Container(
                  key: const ValueKey('marker'),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: c.textPrimary,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.bgElevated, width: 3),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      const SizedBox(height: kS8),
      // The sentence above says it all.
      ExcludeSemantics(
        child: SizedBox(
          height: 20,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              clipBehavior: Clip.none,
              children: [
                for (final (label, at) in [('$_idealLow', from), ('ideal', (from + to) / 2), ('$_idealHigh', to)])
                  Positioned(
                    left: constraints.maxWidth * at,
                    child: FractionalTranslation(
                      translation: const Offset(-.5, 0),
                      child: Text(
                        label,
                        style: appText(13, 500, height: 1.55, color: c.textSecondary)
                            .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ],
  ]);
}

Widget _speech(BuildContext context, int? share) {
  final c = context.colors;
  return _figure(context, 'Temps de parla', share == null ? null : '$share %', 'de la gravació', [
    if (share != null) ...[
      _partsBar([(share, c.mark), (100 - share, c.track)], 6),
      const SizedBox(height: 10),
      _legend(context, [('Parlant $share %', c.mark), ('Pauses ${100 - share} %', c.track)]),
    ],
  ]);
}

List<Widget> _languagePanel(
  BuildContext context,
  InterviewResult r, {
  required bool open,
  required VoidCallback onToggle,
  required FocusNode focusNode,
}) {
  double? percent(double? share) => share == null ? null : (share * 100).clamp(0, 100).toDouble();
  MetricRow row(String name, double? value, String description) => MetricRow(name, value, description: description);
  return [
    _grid(context, [
      row(
        'Contingut',
        (r.questionAlignment ?? r.informationDensity ?? r.specificityIndex) != null ? r.contentScore : null,
        'Mitjana d’alineació amb la pregunta, densitat informativa i especificitat.',
      ),
      row('Estructura', percent(r.discourseCoherence), 'Connexió lògica entre les idees exposades.'),
      row('Riquesa lèxica', percent(r.lexicalRichness), 'Varietat del vocabulari de la resposta.'),
      // The backend sends 0 when the text analysis failed: not a measure.
      row('Qualitat de la resposta', r.answerQualityPercent > 0 ? r.answerQualityPercent : null,
          'Com de bé la resposta aborda la pregunta.'),
    ]),
    const SizedBox(height: kS12),
    // One node, so that the button itself says whether it is open.
    MergeSemantics(
      child: Semantics(
        expanded: open,
        child: AppPressable(
          focusNode: focusNode,
          onPressed: onToggle,
          pressedScale: 1,
          radius: BorderRadius.circular(kRadiusSm),
          builder: (context, states) => ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kTapTarget),
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    'De què surt el contingut',
                    style: appText(16, 600, height: 1.55, color: context.colors.textPrimary),
                  ),
                ),
                const SizedBox(width: kS8),
                AnimatedRotation(
                  turns: open ? .5 : 0,
                  duration:
                      MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250),
                  curve: const Cubic(.33, 1, .68, 1),
                  child: AppIcon(AppIcons.down, color: context.colors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    if (open) ...[
      const SizedBox(height: kS8),
      _grid(context, [
        row('Alineació amb la pregunta', percent(r.questionAlignment), 'Com de relacionada està la resposta amb la pregunta.'),
        row('Densitat informativa', percent(r.informationDensity), 'Paraules amb contingut rellevant respecte al total.'),
        row('Índex d’especificitat', percent(r.specificityIndex), 'Grau de concreció, sense generalitats.'),
      ]),
    ],
  ];
}

/// The shares of the three expressions, in percent; null when no face was read.
List<({String name, int share, Color color})>? _expressions(BuildContext context, InterviewResult r) {
  final shares = r.emotionDistribution;
  if (shares == null || shares.values.every((v) => v == 0)) return null;
  final c = context.colors;
  return [
    for (final (key, name, color) in [
      ('positive', 'Positiva', c.mark),
      ('neutral', 'Neutral', c.neutral),
      ('tense', 'Tensa', c.tense),
    ])
      (name: name, share: (shares[key] ?? 0).round(), color: color),
  ];
}

List<Widget> _expressionPanel(BuildContext context, InterviewResult r) {
  final shares = _expressions(context, r);
  return [
    if (shares == null) ...[
      Text(
        'No s’ha pogut llegir l’expressió en aquesta gravació.',
        style: appText(16, 500, height: 1.55, color: context.colors.textSecondary),
      ),
      const SizedBox(height: 18),
    ] else ...[
      _partsBar([for (final s in shares) (s.share, s.color)], 12),
      const SizedBox(height: kS12),
      _legend(context, [for (final s in shares) ('${s.name} ${s.share} %', s.color)]),
      const SizedBox(height: 26),
    ],
    MetricRow('Estabilitat emocional', r.expressionScore, description: 'Consistència de les expressions facials.'),
  ];
}
