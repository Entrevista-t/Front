import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/breakpoints.dart';
import 'app_icons.dart';
import 'step_dialog.dart';

const _cards = [
  (
    AppIcons.talk,
    'Et donem la benvinguda',
    'Estàs a punt de fer una entrevista simulada. Et sortirà una pregunta, gravaràs la resposta en vídeo i rebràs un '
        'informe amb puntuacions i consells per millorar.',
  ),
  (
    AppIcons.cam,
    'Prepara’t',
    'Comprova que la càmera i el micròfon funcionen. Posa’t en un lloc ben il·luminat i centra’t al marc. El navegador '
        'et demanarà permís: accepta’l per continuar.',
  ),
  (
    AppIcons.mic,
    'Durant l’entrevista',
    'Prem el botó per començar a gravar i parla amb naturalitat durant aproximadament un minut, sense sortir del marc. '
        'Quan acabis, atura la gravació i s’enviarà.',
  ),
  (
    AppIcons.bars,
    'Resultats i comentaris',
    'L’anàlisi mira la rellevància, la coherència, la riquesa lèxica, la veu i l’expressió facial. Rebràs l’informe '
        'complet en PDF per correu.',
  ),
];

/// The four cards that explain the interview. Returns when the visitor closes them.
Future<void> showOnboardingDialog(BuildContext context) => StepDialog(
      steps: [
        for (final (i, (icon, title, text)) in _cards.indexed)
          StepCard(title: title, body: Text(text), picture: _Picture(i, icon)),
      ],
    ).show(context);

/// The icon of a card on its own pair of colours.
class _Picture extends StatelessWidget {
  final int step;
  final AppIcons icon;

  const _Picture(this.step, this.icon);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: context.isPhone ? 112 : 148,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(kRadius14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: c.tutorialGradients[step],
        ),
      ),
      child: AppIcon(icon, size: 46, stroke: 1.1, color: c.tutorialIcon),
    );
  }
}
