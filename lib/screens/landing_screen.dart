import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import '../theme/motion.dart';
import '../widgets/app_button.dart';
import '../widgets/app_icons.dart';
import '../widgets/app_pressable.dart';
import '../widgets/app_shell.dart';
import '../widgets/floating_glass_card.dart';
import '../widgets/how_it_works.dart';
import '../widgets/screen_title.dart';

/// What a report measures.
const _chips = [
  (AppIcons.target, 'Rellevància de resposta'),
  (AppIcons.link, 'Coherència del discurs'),
  (AppIcons.bars, 'Densitat d’informació'),
  (AppIcons.zoom, 'Índex d’especificitat'),
  (AppIcons.book, 'Riquesa lèxica'),
  (AppIcons.shield, 'Índex de confiança'),
  (AppIcons.wave, 'Ritme comunicatiu'),
  (AppIcons.split, 'Distribució emocional'),
  (AppIcons.peak, 'Emoció dominant'),
  (AppIcons.bal, 'Estabilitat emocional'),
];

const _question = 'Pregunta d’exemple';
const _comment = 'Comentari d’exemple';

/// The floating cards: what each says and how wide it is, then its distance from the left (or else the right) and
/// from the top (or else the bottom), as shares of the page. Samples, nobody is quoted.
const _cards = <(String, String, double, double?, double?, double?, double?)>[
  (_question, 'Quines són les teves principals fortaleses?', 264, .025, null, .13, null),
  (_comment, 'Expliques un cas real i dones xifres, i això fa creïble la resposta.', 272, null, .04, .08, null),
  (_question, 'Com sabries si una campanya ha funcionat?', 250, .015, null, .47, null),
  (_comment, 'Tria un objectiu, digues una sola mesura i explica com la seguiries.', 272, null, .025, .44, null),
  (_comment, 'Hi falta un exemple concret: explica una vegada que vas decidir esperar i què va passar.', 270, .05, null,
      null, .03),
  (_question, 'Explica’m un repte que hagis resolt recentment.', 256, null, .055, null, .05),
];

/// The footer is this high where the floating cards show, which is what they are laid out above.
const _footerHeight = 56.0;

/// How long the whole entrance takes: the last card starts at 0.6 s + 5 × 0.35 s and fades for 1.6 s.
const _entrance = Duration(milliseconds: 3950);

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> with SingleTickerProviderStateMixin {
  late final _enter = AnimationController(vsync: this, duration: _entrance);
  final _howLink = FocusNode();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The pause stops loops only, so the entrance asks the system's setting alone.
    if (MediaQuery.disableAnimationsOf(context)) {
      _enter.value = 1;
    } else if (!_enter.isCompleted && !_enter.isAnimating) {
      _enter.forward();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _howLink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppShell(
        title: 'Portada',
        landing: true,
        padding: _pagePadding(context),
        body: context.showsDecoration ? _buildDecorated(context) : _buildHero(context),
        footer: _buildFooter(context),
      );

  /// Null leaves the frame's own space around the page.
  EdgeInsets? _pagePadding(BuildContext context) {
    // The cards reach the edges of the page.
    if (context.showsDecoration) return EdgeInsets.zero;
    // A phone held upright has less above the text than below it.
    if (context.isPhone && !context.isSide) return EdgeInsets.fromLTRB(kS20, context.isTiny ? 52 : kS12, kS20, kS20);
    return null;
  }

  Widget _buildDecorated(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: screen.width, minHeight: screen.height - _footerHeight),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: IgnorePointer(child: LayoutBuilder(builder: _buildDecoration))),
          Padding(padding: const EdgeInsets.all(kS24), child: _buildHero(context)),
        ],
      ),
    );
  }

  Widget _buildDecoration(BuildContext context, BoxConstraints page) {
    final (width, height) = (page.maxWidth, page.maxHeight);
    final ghost = appText(128, 500, serif: true, height: 1, spacing: -1.28, color: context.colors.ghost);
    final text = appText(14, 500, height: 1.45, color: context.colors.textSecondary);
    double? share(double? part, double of) => part == null ? null : part * of;
    return Stack(
      children: [
        Positioned(left: -40, top: height * .1, child: ExcludeSemantics(child: Text('Entrevista', style: ghost))),
        Positioned(right: -30, bottom: height * .06, child: ExcludeSemantics(child: Text('Feedback', style: ghost))),
        for (final (n, (kind, words, cardWidth, left, right, top, bottom)) in _cards.indexed)
          Positioned(
            left: share(left, width),
            right: share(right, width),
            top: share(top, height),
            bottom: share(bottom, height),
            child: FadeTransition(
              opacity: _part(600 + n * 350, 1600, Curves.ease),
              alwaysIncludeSemantics: true,
              child: FloatingGlassCard(
                width: cardWidth,
                period: Duration(seconds: 22 + 2 * n),
                delay: Duration(seconds: 5 * n),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(kind, textAlign: TextAlign.start, style: text.copyWith(fontSize: 13)),
                    const SizedBox(height: kS4),
                    Text(words, textAlign: TextAlign.start, style: text),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHero(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final (phone, tiny, side) = (context.isPhone, context.isTiny, context.isSide);
    final still = MediaQuery.disableAnimationsOf(context);
    // The list that does not move is tall: on a phone it goes below the buttons, so that they stay in view.
    final chipsLast = still && (phone || screen.height <= 500);
    final muted = context.colors.textSecondary;

    final titleSize =
        side ? 46.0 : (phone ? (screen.width * .174).clamp(50.0, 72.0) : (screen.width * .062).clamp(56.0, 88.0));
    final leadSize = side ? 15.0 : (phone ? 17.0 : 18.0);
    final chips = _rise(
      1,
      Padding(
        padding: EdgeInsets.only(top: chipsLast ? 22 : (side ? kS12 : (tiny ? 18 : 26))),
        child: const _Chips(),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _rise(
          0,
          ScreenTitle(
            'Entrevista’t',
            style: appText(titleSize, 300,
                serif: true, height: 1.05, spacing: titleSize * -.025, color: context.colors.textPrimary),
          ),
        ),
        _rise(
          1,
          Padding(
            padding: EdgeInsets.only(top: side ? kS6 : 18),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: leadSize * (side ? 38 : 30)),
              child: Text(
                'Practica entrevistes simulades amb intel·ligència artificial. '
                'Anàlisi de veu, expressió facial i informes PDF detallats.',
                textAlign: TextAlign.center,
                style: appText(leadSize, 500, height: side ? 1.4 : (phone ? 1.5 : 1.6), color: muted),
              ),
            ),
          ),
        ),
        if (!chipsLast) chips,
        _rise(
          2,
          Padding(
            padding: EdgeInsets.only(top: side ? 14 : (phone ? 26 : kS32)),
            child: _buildActions(context),
          ),
        ),
        _rise(
          2,
          Padding(
            padding: EdgeInsets.only(top: side ? 0 : 10),
            child: DefaultTextStyle.merge(
              style: appText(14, 500, color: muted),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: kS4,
                children: [
                  const Text('Ja tens compte?'),
                  AppLink('Inicia sessió', onPressed: () => context.go('/login')),
                ],
              ),
            ),
          ),
        ),
        _rise(
          3,
          Text(
            'La demo no demana compte i no grava ni puja res.',
            textAlign: TextAlign.center,
            style: appText(14, 500, height: 1.55, color: muted),
          ),
        ),
        if (chipsLast) chips,
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    final buttons = [
      AppButton('Comença ara', icon: AppIcons.play, onPressed: () => context.go('/login?mode=register')),
      AppButton('Entra a la demo', kind: AppButtonKind.outline, onPressed: () => context.go('/demo/home')),
    ];
    return context.isTiny
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [buttons.first, const SizedBox(height: kS12), buttons.last],
          )
        : Wrap(alignment: WrapAlignment.center, spacing: kS12, runSpacing: kS12, children: buttons);
  }

  Widget _buildFooter(BuildContext context) {
    final (phone, tiny) = (context.isPhone, context.isTiny);
    return Padding(
      padding: EdgeInsets.only(bottom: phone ? kS4 : 0),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: tiny ? WrapAlignment.spaceBetween : WrapAlignment.center,
          spacing: tiny ? kS4 : (phone ? kS16 : 28),
          children: [
            _FooterLink('Com funciona', focusNode: _howLink, onPressed: _openHowItWorks),
            _FooterLink('FAQ', onPressed: () => context.go('/faq')),
            _FooterLink('Política de privacitat', onPressed: () => context.go('/privacy')),
            _FooterLink(
              'GitHub',
              onPressed: () => launchUrl(Uri.parse('https://github.com/Entrevista-t/'), mode: LaunchMode.externalApplication),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openHowItWorks() async {
    await showHowItWorks(context);
    // A click does not give its target the focus, so closing alone would not bring it here.
    if (mounted) _howLink.requestFocus();
  }

  /// Part of the entrance, in milliseconds from its start.
  Animation<double> _part(int from, int length, Curve curve) => CurvedAnimation(
        parent: _enter,
        curve: Interval(from / _entrance.inMilliseconds, (from + length) / _entrance.inMilliseconds, curve: curve),
      );

  /// Fades in and moves up, [step] × 0.18 s after the screen opens.
  Widget _rise(int step, Widget child) {
    final shown = _part(step * 180, 800, const Cubic(.33, 1, .68, 1));
    return AnimatedBuilder(
      animation: shown,
      builder: (_, child) => Transform.translate(offset: Offset(0, 10 * (1 - shown.value)), child: child),
      child: FadeTransition(opacity: shown, alwaysIncludeSemantics: true, child: child),
    );
  }
}

class _FooterLink extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final FocusNode? focusNode;

  const _FooterLink(this.label, {required this.onPressed, this.focusNode});

  @override
  Widget build(BuildContext context) => AppPressable(
        onPressed: onPressed,
        focusNode: focusNode,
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

/// The measures in a row that runs from right to left and stops under the pointer. With reduced motion it is a
/// plain list.
class _Chips extends StatefulWidget {
  const _Chips();

  @override
  State<_Chips> createState() => _ChipsState();
}

class _ChipsState extends State<_Chips> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(vsync: this, duration: const Duration(seconds: 64));
  bool _loops = false;
  bool _hovered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loops = MotionScope.loopsOf(context);
    _run.loop(_loops && !_hovered);
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        // One name for the whole group: chips outside the edges would drop out of the accessibility tree.
        label: 'Què mesura l’informe: ${_chips.map((chip) => chip.$2).join(', ')}',
        child: ExcludeSemantics(
          child: MediaQuery.disableAnimationsOf(context) ? _buildList(context) : _buildMarquee(context),
        ),
      );

  Widget _buildList(BuildContext context) {
    final gap = context.isTiny ? kS6 : kS8;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 700),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: gap,
        runSpacing: gap,
        children: [for (final chip in _chips) _buildChip(context, chip, small: context.isTiny)],
      ),
    );
  }

  Widget _buildMarquee(BuildContext context) {
    final ink = context.colors.textPrimary; // only its opacity counts, in the mask
    final clear = ink.withValues(alpha: 0);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 540),
      child: MouseRegion(
        onEnter: (_) => _hover(true),
        onExit: (_) => _hover(false),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => LinearGradient(
            colors: [clear, ink, ink, clear],
            stops: const [0, .09, .91, 1],
          ).createShader(bounds),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            // The list twice, moved by half its width: the second takes the place of the first.
            child: AnimatedBuilder(
              animation: _run,
              builder: (_, child) => FractionalTranslation(translation: Offset(-_run.value / 2, 0), child: child),
              child: Row(
                children: [
                  for (final chip in [..._chips, ..._chips])
                    Padding(padding: const EdgeInsets.only(right: kS12), child: _buildChip(context, chip)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChip(BuildContext context, (AppIcons, String) chip, {bool small = false}) {
    final muted = context.colors.textSecondary;
    return Container(
      constraints: BoxConstraints(minHeight: small ? 28 : 34),
      padding: EdgeInsets.symmetric(horizontal: small ? 10 : 15),
      decoration: BoxDecoration(
        color: context.colors.borderSubtle.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(kRadiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!small) ...[AppIcon(chip.$1, size: 16, color: muted), const SizedBox(width: kS8)],
          Text(chip.$2, style: appText(small ? 12 : 13, 500, color: muted)),
        ],
      ),
    );
  }

  void _hover(bool on) {
    _hovered = on;
    _run.loop(_loops && !on);
  }
}
