import 'dart:math' show min;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/api_service.dart';
import '../services/nav.dart';
import '../services/web_bridge.dart';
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

/// Privacy policy page, shown one section at a time or all at once, adapting header and footer to the mode.
class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  static const _sections = [
    _Section(
      'Introducció',
      "Benvingut/da a la política de privacitat d’Entrevista’t. Ens comprometem "
          "a protegir la teva privacitat i a tractar les teves dades personals "
          "amb la màxima cura i transparència. Aquesta política descriu quines "
          "dades recopilem, com les utilitzem i quins drets tens com a usuari.",
    ),
    _Section(
      'Dades que recopilem',
      "Quan utilitzes la nostra plataforma, podem recopilar les següents dades:\n\n"
          "• Informació del compte: nom, adreça electrònica i contrasenya.\n"
          "• Dades d’ús: registres de sessions d’entrevista, puntuacions i mètriques de rendiment.\n"
          "• Dades tècniques: adreça IP, tipus de navegador, sistema operatiu i dispositiu.\n"
          "• Contingut de les sessions: àudio i vídeo capturats durant les entrevistes simulades, "
          "processats en temps real i no emmagatzemats permanentment.",
    ),
    _Section(
      'Com utilitzem les teves dades',
      "Les dades recollides s’utilitzen exclusivament per:\n\n"
          "• Proporcionar i millorar el servei d’entrevistes simulades.\n"
          "• Generar informes de rendiment personalitzats (PDF).\n"
          "• Analitzar mètriques de veu, expressió facial i contacte visual.\n"
          "• Enviar comunicacions relacionades amb el servei (si ho has autoritzat).\n"
          "• Garantir la seguretat i el funcionament correcte de la plataforma.",
    ),
    _Section(
      'Base legal del tractament',
      "El tractament de les teves dades es basa en:\n\n"
          "• El teu consentiment explícit en registrar-te i utilitzar la plataforma.\n"
          "• L’execució del contracte de servei entre tu i Entrevista’t.\n"
          "• El compliment d’obligacions legals aplicables.\n"
          "• L’interès legítim en millorar els nostres serveis, sempre respectant els teus drets.",
    ),
    _Section(
      'Conservació de les dades',
      "Conservem les teves dades personals únicament durant el temps necessari "
          "per complir les finalitats descrites en aquesta política. Les gravacions "
          "d’àudio i vídeo es processen en temps real i no s’emmagatzemen de "
          "forma permanent als nostres servidors. Les dades del compte i els "
          "informes es conserven mentre mantinguis el compte actiu.",
    ),
    _Section(
      'Compartició amb tercers',
      "No venem, lloguem ni compartim les teves dades personals amb tercers "
          "amb finalitats comercials. Podem compartir dades únicament amb:\n\n"
          "• Proveïdors de serveis tècnics necessaris per al funcionament de la plataforma.\n"
          "• Autoritats competents quan sigui requerit per llei.\n\n"
          "Tots els proveïdors estan subjectes a acords de confidencialitat i "
          "protecció de dades.",
    ),
    _Section(
      'Els teus drets',
      "D’acord amb el Reglament General de Protecció de Dades (RGPD), tens dret a:\n\n"
          "• Accedir a les teves dades personals.\n"
          "• Rectificar dades inexactes o incompletes.\n"
          "• Sol·licitar la supressió de les teves dades.\n"
          "• Oposar-te al tractament o sol·licitar-ne la limitació.\n"
          "• La portabilitat de les teves dades.\n"
          "• Retirar el consentiment en qualsevol moment.\n\n"
          "Per exercir qualsevol d’aquests drets, pots contactar-nos a través "
          "dels canals indicats a la secció de contacte.",
    ),
    _Section(
      'Seguretat',
      "Implementem mesures tècniques i organitzatives adequades per protegir "
          "les teves dades contra l’accés no autoritzat, la pèrdua, la destrucció "
          "o l’alteració. Això inclou xifratge de dades en trànsit, controls "
          "d’accés restringits i auditories periòdiques de seguretat.",
    ),
    _Section(
      'Canvis en aquesta política',
      "Ens reservem el dret de modificar aquesta política de privacitat en "
          "qualsevol moment. Qualsevol canvi significatiu serà comunicat a "
          "través de la plataforma o per correu electrònic. T’animem a revisar "
          "aquesta pàgina periòdicament.",
    ),
    _Section(
      'Contacte',
      "Si tens qualsevol pregunta o dubte sobre aquesta política de privacitat "
          "o sobre el tractament de les teves dades, pots contactar-nos a:\n\n"
          "• Correu electrònic: privacitat@entrevistat.kire.ovh\n"
          "• GitHub: github.com/Entrevista-t",
    ),
  ];

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> with SingleTickerProviderStateMixin {
  late final bool _demo;
  bool _signedIn = false;
  int _current = 0;
  bool _all = false;
  bool _selectFocused = false;

  final _selectFocus = FocusNode();
  final _sectionKeys = List.generate(PrivacyPolicyScreen._sections.length, (_) => GlobalKey());
  late final AnimationController _sectionFade;
  late final CurvedAnimation _sectionOpacity;

  @override
  void initState() {
    super.initState();
    _demo = ApiService.demo;
    if (!_demo) _checkAuth();
    _selectFocus.addListener(_onSelectFocus);
    FocusManager.instance.addHighlightModeListener(_onHighlightMode);
    _sectionFade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      value: 1.0,
    );
    _sectionOpacity = CurvedAnimation(parent: _sectionFade, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _selectFocus.removeListener(_onSelectFocus);
    FocusManager.instance.removeHighlightModeListener(_onHighlightMode);
    _selectFocus.dispose();
    _sectionOpacity.dispose();
    _sectionFade.dispose();
    super.dispose();
  }

  Future<void> _checkAuth() async {
    final loggedIn = await ApiService.isLoggedIn();
    if (mounted && loggedIn != _signedIn) setState(() => _signedIn = loggedIn);
  }

  void _onHighlightMode(FocusHighlightMode _) => _onSelectFocus();

  void _onSelectFocus() {
    final show = _selectFocus.hasFocus &&
        lastInputWasKey &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    if (_selectFocused != show) setState(() => _selectFocused = show);
  }

  String? _validFrom(BuildContext context) {
    final from = GoRouter.maybeOf(context) == null ? null : GoRouterState.of(context).uri.queryParameters['from'];
    return from == 'evolucio' || from == 'informes' || from == 'preferencies' ? from : null;
  }

  void _go(int index) {
    final next = index.clamp(0, PrivacyPolicyScreen._sections.length - 1);
    final still = MediaQuery.disableAnimationsOf(context);
    setState(() => _current = next);
    if (_all) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final target = _sectionKeys[next].currentContext;
        if (target != null) {
          Scrollable.ensureVisible(
            target,
            duration: still ? Duration.zero : const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    } else if (still) {
      _sectionFade.value = 1.0;
    } else {
      _sectionFade.forward(from: 0.0);
    }
  }

  void _toggleAll() {
    setState(() {
      _all = !_all;
      if (_all) _current = 0;
    });
    if (!_all) _sectionFade.value = 1.0;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phone = context.isPhone;
    final inApp = _demo || _signedIn;
    final from = _validFrom(context);
    final titleSize = phone ? 30.0 : 36.0;

    return AppShell(
      title: 'Privacitat',
      topAligned: true,
      leading: _buildLeading(context, inApp, from),
      center: inApp ? null : const SizedBox.shrink(),
      trailing: inApp
          ? [const AccountMenu()]
          : [AppButton('Inicia sessió', kind: AppButtonKind.text, onPressed: () => context.go('/login'))],
      footer: inApp
          ? null
          : _FooterLink(
              'Preguntes freqüents',
              onPressed: () => context.goApp(from == null ? '/faq' : '/faq?from=$from'),
            ),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScreenTitle(
            'Política de privacitat',
            style: Theme.of(context)
                .textTheme
                .headlineLarge!
                .copyWith(fontSize: titleSize, letterSpacing: titleSize * -.015),
          ),
          const SizedBox(height: kS12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 34 * 16),
            child: Text(
              'Com recopilem, utilitzem i protegim les teves dades personals. Última actualització: abril 2026.',
              textAlign: TextAlign.center,
              style: appText(16, 500, height: 1.55, color: c.textSecondary),
            ),
          ),
          const SizedBox(height: kS16),
          _buildPager(context),
          const SizedBox(height: kS20),
          _buildCard(context),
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

  Widget _buildPager(BuildContext context) {
    final sections = PrivacyPolicyScreen._sections;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: kS8,
      runSpacing: kS8,
      children: [
        Transform.flip(
          flipX: true,
          child: AppIconButton(
            AppIcons.next,
            label: 'Apartat anterior',
            outlined: true,
            onPressed: _current > 0 ? () => _go(_current - 1) : null,
          ),
        ),
        _buildSelect(context),
        AppIconButton(
          AppIcons.next,
          label: 'Apartat següent',
          outlined: true,
          onPressed: _current < sections.length - 1 ? () => _go(_current + 1) : null,
        ),
        MergeSemantics(
          child: Semantics(
            toggled: _all,
            child: AppButton(
              _all ? 'Mostra-ho per apartats' : 'Mostra-ho tot',
              kind: AppButtonKind.text,
              onPressed: _toggleAll,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSelect(BuildContext context) {
    final c = context.colors;
    final sections = PrivacyPolicyScreen._sections;
    final maxWidth = min(280.0, MediaQuery.sizeOf(context).width * 0.54);

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Semantics(
        label: 'Apartat',
        child: CustomPaint(
          foregroundPainter: _selectFocused ? FocusRing(c.accent, BorderRadius.circular(kRadiusFull)) : null,
          child: Container(
            height: kTapTarget,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: c.bgElevated,
              border: Border.all(color: c.borderStrong),
              borderRadius: BorderRadius.circular(kRadiusFull),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                focusNode: _selectFocus,
                value: _current,
                isExpanded: true,
                isDense: true,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                style: appText(15, 500, color: c.textPrimary),
                dropdownColor: c.bgElevated,
                focusColor: Colors.transparent,
                borderRadius: BorderRadius.circular(kRadiusMd),
                icon: AppIcon(AppIcons.down, size: 16, color: c.textSecondary),
                onChanged: (value) {
                  if (value != null) _go(value);
                },
                items: [
                  for (final (i, section) in sections.indexed)
                    DropdownMenuItem<int>(
                      value: i,
                      child: Text(
                        '${i + 1}. ${section.title}',
                        textAlign: TextAlign.start,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    final c = context.colors;
    final sections = PrivacyPolicyScreen._sections;
    final pad = context.isPhone
        ? const EdgeInsets.symmetric(horizontal: kS20, vertical: 22)
        : const EdgeInsets.symmetric(horizontal: 34, vertical: 28);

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
            child: _all
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < sections.length; i++) ...[
                        if (i > 0) const SizedBox(height: 36),
                        KeyedSubtree(key: _sectionKeys[i], child: _buildSection(context, sections[i])),
                      ],
                    ],
                  )
                : FadeTransition(
                    opacity: _sectionOpacity,
                    alwaysIncludeSemantics: true,
                    child: _buildSection(context, sections[_current]),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, _Section section) {
    final c = context.colors;
    final bodyStyle = appText(15.5, 500, height: 1.55, color: c.textSecondary);
    final blocks = section.body.split('\n\n');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            section.title,
            textAlign: TextAlign.start,
            style: appText(24, 400, serif: true, height: 1.15, spacing: 24 * -.015, color: c.textPrimary),
          ),
        ),
        const SizedBox(height: kS12),
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          if (blocks[i].startsWith('• '))
            _buildList(context, blocks[i].split('\n'), bodyStyle)
          else
            Text(blocks[i], textAlign: TextAlign.start, style: bodyStyle),
        ],
      ],
    );
  }

  Widget _buildList(BuildContext context, List<String> lines, TextStyle style) {
    final mark = context.colors.mark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < lines.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : kS6, left: kS4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 9),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: mark),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    lines[i].replaceFirst('• ', ''),
                    textAlign: TextAlign.start,
                    style: style,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Section {
  final String title;
  final String body;
  const _Section(this.title, this.body);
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
