import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import 'app_button.dart';
import 'app_icons.dart';
import 'step_dialog.dart';

const _stages = [
  ('Tries una categoria', 'Enginyeria de software, disseny UX/UI o preguntes generals, per exemple.'),
  (
    'Respons davant la càmera',
    'Et surt una pregunta a l’atzar. Parles al voltant d’un minut i atures la gravació quan acabes.'
  ),
  ('S’analitza la resposta', 'El vídeo s’envia al servidor, que en mesura l’àudio, el text i la imatge.'),
  (
    'Llegeixes l’informe',
    'En pocs minuts hi trobes les puntuacions, la transcripció i un comentari escrit. També t’arriba en PDF per correu.'
  ),
];

const _readings = [
  (AppIcons.mic, 'Veu', 'El ritme en paraules per minut, el temps que parles de debò i la seguretat del to.'),
  (
    AppIcons.text,
    'Llenguatge',
    'La transcripció: si respons la pregunta, si les idees lliguen, si concretes i si varies el vocabulari.'
  ),
  (AppIcons.frame, 'Expressió', 'Quina part de l’estona se’t veu en positiu, neutral o tens, i si és estable.'),
];

/// What the demo does differently: the aspect, in the demo, with an account.
const _differences = [
  ('Càmera', 'No s’activa', 'La teva, amb permís previ'),
  ('Resultats', 'Preparats, sempre els mateixos', 'Els de la teva resposta'),
  ('Informe PDF', 'No s’envia', 'T’arriba per correu'),
];

const _stack = [
  ('Aplicació', 'Flutter 3.27 per a web i mòbil, amb GoRouter'),
  ('Gràfics', 'fl_chart'),
  ('Servidor', 'FastAPI i PostgreSQL'),
  ('Desplegament', 'Docker, Nginx i GitHub Actions'),
];

/// The four cards that explain the product. The last one leads into the demo.
Future<void> showHowItWorks(BuildContext context) => StepDialog(
      wide: true,
      closeOnBackdrop: true,
      labels: const StepLabels(skip: 'Tanca', done: 'Entra a la demo'),
      onDone: () => context.go('/demo/home'),
      steps: const [
        StepCard(title: 'Com funciona', body: _Stages()),
        StepCard(title: 'Una resposta, tres lectures', body: _Readings()),
        StepCard(title: 'Què canvia a la demo?', body: _Differences()),
        StepCard(title: 'Com està fet?', body: _Making()),
      ],
    ).show(context);

/// A numbered or pictured list: one column, two on a phone on its side.
class _Points extends StatelessWidget {
  final List<(Widget, String, String)> points;

  const _Points(this.points);

  @override
  Widget build(BuildContext context) {
    final side = context.isSide;
    final columns = side ? 2 : 1;
    final gap = side || context.isTiny ? 10.0 : 14.0;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          for (var i = 0; i < points.length; i += columns)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : gap),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var j = i; j < i + columns; j++) ...[
                    if (j > i) const SizedBox(width: kS24),
                    Expanded(child: j < points.length ? _buildPoint(context, points[j]) : const SizedBox()),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPoint(BuildContext context, (Widget, String, String) point) {
    final (mark, title, text) = point;
    final side = context.isSide;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 32, child: Align(alignment: Alignment.centerLeft, child: mark)),
        const SizedBox(width: kS12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, textAlign: TextAlign.start, style: appText(16, 600, height: 1.4, color: context.colors.textPrimary)),
              Text(
                text,
                textAlign: TextAlign.start,
                style: appText(side ? 14 : 15, 500, height: side ? 1.4 : 1.45, color: context.colors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stages extends StatelessWidget {
  const _Stages();

  @override
  Widget build(BuildContext context) => _Points([
        for (final (i, (title, text)) in _stages.indexed) (_buildNumber(context, i + 1), title, text),
      ]);

  // The order of the list already tells a screen reader the number.
  Widget _buildNumber(BuildContext context, int number) => ExcludeSemantics(
        child: Container(
          margin: const EdgeInsets.only(top: 2),
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: context.colors.tint),
          child: Text('$number', style: appText(14, 600, color: context.colors.accent)),
        ),
      );
}

class _Readings extends StatelessWidget {
  const _Readings();

  @override
  Widget build(BuildContext context) => Column(
        children: [
          _Points([
            for (final (icon, title, text) in _readings)
              (
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: AppIcon(icon, color: context.colors.accent),
                ),
                title,
                text,
              ),
          ]),
          const SizedBox(height: kS16),
          const Text('Són estimacions automàtiques per practicar. No diuen si ets apte per a una feina.'),
        ],
      );
}

class _Differences extends StatelessWidget {
  const _Differences();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Table(
        // The shares a browser gives these texts: with room to spare by the length of each column's longest one,
        // on a phone, where all of them wrap, by what is left after their longest words.
        columnWidths: context.isPhone
            ? const {0: FlexColumnWidth(77), 1: FlexColumnWidth(110), 2: FlexColumnWidth(93)}
            : const {
                0: IntrinsicColumnWidth(flex: 82),
                1: IntrinsicColumnWidth(flex: 185),
                2: IntrinsicColumnWidth(flex: 155),
              },
        border: TableBorder(
          horizontalInside: BorderSide(color: c.borderSubtle),
          bottom: BorderSide(color: c.borderSubtle),
        ),
        children: [
          TableRow(children: [
            // The empty corner still names its column.
            Semantics(container: true, header: true, label: 'Aspecte', child: const SizedBox(height: 43)),
            _buildCell(context, 'Demo', header: true),
            _buildCell(context, 'Amb compte', header: true),
          ]),
          for (final (aspect, demo, account) in _differences)
            TableRow(children: [
              _buildCell(context, aspect, header: true),
              _buildCell(context, demo),
              _buildCell(context, account),
            ]),
        ],
      ),
    );
  }

  Widget _buildCell(BuildContext context, String text, {bool header = false}) => Semantics(
        container: true,
        header: header,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 10, 10, 10),
          child: Text(
            text,
            textAlign: TextAlign.start,
            style: header ? appText(15, 600, height: 1.55, color: context.colors.textPrimary) : null,
          ),
        ),
      );
}

class _Making extends StatelessWidget {
  const _Making();

  @override
  Widget build(BuildContext context) => Column(
        children: [
          const Text('És un projecte universitari de codi obert, amb llicència AGPL-3.0.'),
          Padding(
            padding: EdgeInsets.only(top: context.isSide ? kS12 : kS16, bottom: kS8),
            child: _buildStack(context),
          ),
          AppLink(
            'Mira el codi a GitHub',
            onPressed: () =>
                launchUrl(Uri.parse('https://github.com/Entrevista-t/'), mode: LaunchMode.externalApplication),
          ),
        ],
      );

  Widget _buildStack(BuildContext context) {
    final gap = context.isSide ? kS4 : kS8;
    return Column(
      children: [
        for (final (i, (name, what)) in _stack.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : gap),
            child: MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: context.isTiny ? 90 : 110, child: Text(name, textAlign: TextAlign.start)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(what, textAlign: TextAlign.start, style: TextStyle(color: context.colors.textPrimary)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
