import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_service.dart';
import '../services/nav.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import '../widgets/account_menu.dart';
import '../widgets/app_button.dart';
import '../widgets/app_icons.dart';
import '../widgets/app_pressable.dart';
import '../widgets/app_shell.dart';
import '../widgets/screen_title.dart';

const _issuesUrl = 'https://github.com/Entrevista-t/Front/issues/';

const _faqs = [
  (
    'Què és Entrevista’t i com funciona?',
    'Entrevista’t és una plataforma per practicar entrevistes de feina simulades amb intel·ligència artificial. '
        'Tries una categoria professional, respons una pregunta davant la càmera i reps un informe amb puntuacions '
        'i recomanacions.',
  ),
  (
    'Quines categories hi ha?',
    'N’hi ha de diferents sectors professionals, com ara Enginyeria de Software i Disseny UX/UI, i una de General. '
        'El catàleg es va ampliant amb noves especialitats.',
  ),
  (
    'Necessito una càmera?',
    'Sí, cal una càmera web o la del mòbil, i un micròfon. L’expressió facial és una de les tres lectures de '
        'l’informe. El navegador et demanarà permís abans de començar. A la demo no cal.',
  ),
  (
    'Com s’avaluen les meves respostes?',
    'L’anàlisi mira la rellevància de la resposta, la coherència, la riquesa lèxica, el ritme, la seguretat de la '
        'veu i l’expressió facial. Cada mètrica té una puntuació de 0 a 100. La puntuació global és la mediana de '
        'les set mètriques principals.',
  ),
  (
    'Què inclou l’informe PDF?',
    'Les puntuacions de cada mètrica, gràfics de rendiment, la transcripció de la resposta, l’anàlisi de '
        'l’expressió i consells per a la propera entrevista.',
  ),
  (
    'Què passa amb les meves gravacions?',
    'Es processen per fer l’anàlisi i no s’emmagatzemen de forma permanent. Els detalls són a la ',
  ),
  (
    'Puc repetir una entrevista?',
    'Sí. Pots tornar a triar la mateixa categoria tantes vegades com vulguis. La pregunta surt a l’atzar, cada '
        'sessió genera un informe nou i al perfil veus com evoluciona la puntuació.',
  ),
];

/// Frequently asked questions page, adapting header and footer to signed-out, demo and signed-in modes.
class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  late final bool _demo;
  bool _signedIn = false;
  int? _open = 0;

  @override
  void initState() {
    super.initState();
    _demo = ApiService.demo;
    if (!_demo) _checkAuth();
  }

  Future<void> _checkAuth() async {
    final loggedIn = await ApiService.isLoggedIn();
    if (mounted && loggedIn != _signedIn) setState(() => _signedIn = loggedIn);
  }

  String? _validFrom(BuildContext context) {
    final from = GoRouter.maybeOf(context) == null ? null : GoRouterState.of(context).uri.queryParameters['from'];
    return from == 'evolucio' || from == 'informes' || from == 'preferencies' ? from : null;
  }

  String _privacyTarget(String? from) => from == null ? '/privacy' : '/privacy?from=$from';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phone = context.isPhone;
    final inApp = _demo || _signedIn;
    final from = _validFrom(context);
    final titleSize = phone ? 30.0 : 36.0;

    return AppShell(
      title: 'FAQ',
      topAligned: true,
      leading: _buildLeading(context, inApp, from),
      center: inApp ? null : const SizedBox.shrink(),
      trailing: inApp
          ? [const AccountMenu()]
          : [AppButton('Inicia sessió', kind: AppButtonKind.text, onPressed: () => context.go('/login'))],
      footer: inApp
          ? null
          : _FooterLink('Política de privacitat', onPressed: () => context.goApp(_privacyTarget(from))),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScreenTitle(
            'Preguntes freqüents',
            style: Theme.of(context)
                .textTheme
                .headlineLarge!
                .copyWith(fontSize: titleSize, letterSpacing: titleSize * -.015),
          ),
          SizedBox(height: phone ? 14 : 22),
          _buildCard(context, from),
          SizedBox(height: phone ? kS4 : 14),
          DefaultTextStyle.merge(
            style: appText(15, 500, color: c.textSecondary),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: kS24,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: kTapTarget),
                  child: const Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text('No hi trobes el que busques?'),
                  ),
                ),
                AppLink(
                  'Obre una incidència a GitHub',
                  onPressed: () => launchUrl(Uri.parse(_issuesUrl), mode: LaunchMode.externalApplication),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeading(BuildContext context, bool inApp, String? from) {
    if (!inApp) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconButton(
            AppIcons.back,
            label: 'Torna a la portada',
            onPressed: () => context.go('/landing'),
          ),
          const SizedBox(width: kS8),
          AppBrand(onPressed: () => context.go('/landing')),
        ],
      );
    }
    return AppIconButton(
      AppIcons.back,
      label: from != null ? 'Torna al perfil' : 'Torna a l’inici',
      onPressed: () => context.goApp(from != null ? '/profile?tab=$from' : '/home'),
    );
  }

  Widget _buildCard(BuildContext context, String? from) {
    final c = context.colors;
    final phone = context.isPhone;
    final pad = phone
        ? const EdgeInsets.symmetric(horizontal: 18, vertical: 2)
        : const EdgeInsets.symmetric(horizontal: 26, vertical: kS6);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: SizedBox(
        width: double.infinity,
        child: DecoratedBox(
          decoration: c.cardShadow(),
          child: Container(
            padding: pad,
            decoration: BoxDecoration(
              color: c.glassBg,
              borderRadius: BorderRadius.circular(kRadiusGlass),
              border: Border.all(color: c.glassBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, (question, answer)) in _faqs.indexed) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: c.borderSubtle),
                  _FaqRow(
                    question: question,
                    open: _open == i,
                    onToggle: () => setState(() => _open = _open == i ? null : i),
                    answer: i == 5
                        ? _buildPrivacyAnswer(context, from)
                        : Text(
                            answer,
                            textAlign: TextAlign.start,
                            style: _answerStyle(context),
                          ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  TextStyle _answerStyle(BuildContext context) => appText(
        15.5,
        500,
        height: context.isPhone ? 1.5 : 1.55,
        color: context.colors.textSecondary,
      );

  Widget _buildPrivacyAnswer(BuildContext context, String? from) {
    final style = _answerStyle(context);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: _faqs[5].$2),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _InlineLink(
              'política de privacitat',
              style: style,
              onPressed: () => context.goApp(_privacyTarget(from)),
            ),
          ),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: TextAlign.start,
    );
  }
}

class _FaqRow extends StatefulWidget {
  final String question;
  final Widget answer;
  final bool open;
  final VoidCallback onToggle;

  const _FaqRow({
    required this.question,
    required this.answer,
    required this.open,
    required this.onToggle,
  });

  @override
  State<_FaqRow> createState() => _FaqRowState();
}

class _FaqRowState extends State<_FaqRow> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final CurvedAnimation _curved;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: widget.open ? 1.0 : 0.0,
    );
    _curved = CurvedAnimation(parent: _ctrl, curve: Curves.ease);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.value = widget.open ? 1.0 : 0.0;
    }
  }

  @override
  void didUpdateWidget(_FaqRow old) {
    super.didUpdateWidget(old);
    if (widget.open == old.open) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.value = widget.open ? 1.0 : 0.0;
    } else {
      widget.open ? _ctrl.forward() : _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phone = context.isPhone;
    final still = MediaQuery.disableAnimationsOf(context);
    final answerPad = phone ? const EdgeInsets.only(bottom: kS12) : const EdgeInsets.fromLTRB(0, 0, kS32, 18);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPressable(
          onPressed: widget.onToggle,
          pressedScale: 1,
          radius: BorderRadius.circular(kRadiusSm),
          builder: (context, _) => Semantics(
            expanded: widget.open,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: phone ? 46 : 54),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: kS4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.question,
                        textAlign: TextAlign.start,
                        style: appText(16, 600, height: 1.55, color: c.textPrimary),
                      ),
                    ),
                    const SizedBox(width: kS8),
                    AnimatedRotation(
                      turns: widget.open ? 0.5 : 0.0,
                      duration: still ? Duration.zero : const Duration(milliseconds: 250),
                      curve: const Cubic(.33, 1, .68, 1),
                      child: AppIcon(AppIcons.down, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _ctrl,
          builder: (_, child) {
            if (_ctrl.isDismissed) return const SizedBox.shrink();
            return ClipRect(
              child: Align(
                alignment: Alignment.topLeft,
                heightFactor: _curved.value,
                child: Opacity(opacity: _curved.value, child: child),
              ),
            );
          },
          child: Padding(padding: answerPad, child: widget.answer),
        ),
      ],
    );
  }
}

class _InlineLink extends StatelessWidget {
  final String label;
  final TextStyle style;
  final VoidCallback onPressed;

  const _InlineLink(this.label, {required this.style, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final accent = context.colors.accent;
    return AppPressable(
      onPressed: onPressed,
      link: true,
      pressedScale: 1,
      radius: BorderRadius.circular(kRadiusSm),
      builder: (context, _) => Text(
        label,
        style: style.copyWith(
          color: accent,
          decoration: TextDecoration.underline,
          decorationColor: accent,
        ),
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _FooterLink(this.label, {required this.onPressed});

  @override
  Widget build(BuildContext context) => AppPressable(
        onPressed: onPressed,
        link: true,
        pressedScale: 1,
        radius: BorderRadius.circular(kRadiusSm),
        builder: (context, states) => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kTapTarget, minWidth: kTapTarget),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: states.contains(WidgetState.hovered)
                  ? TextStyle(color: context.colors.textPrimary, decoration: TextDecoration.underline)
                  : null,
            ),
          ),
        ),
      );
}
