import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/interview_models.dart';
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
import '../widgets/home_tutorial_overlay.dart';
import '../widgets/message_view.dart';
import '../widgets/screen_title.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  /// The demo stores nothing: whether its tutorial was seen lasts as long as the page.
  static bool _demoTutorialSeen = false;
  final bool _demo = ApiService.demo;

  List<InterviewCategory> _categories = [];
  List<InterviewSession> _sessions = [];
  bool _loading = true;
  bool _failed = false;
  bool _tutorialActive = false;
  final _searchController = TextEditingController();

  // Tutorial spotlight keys
  final _welcomeKey = GlobalKey();
  final _searchKey = GlobalKey();
  final _gridKey = GlobalKey();
  final _profileKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkOnboarding() async {
    final prefs = _demo ? null : await SharedPreferences.getInstance();
    final shown = prefs == null ? _demoTutorialSeen : prefs.getBool('home_onboarding_shown') ?? false;
    if (!shown && mounted) {
      // Wait for entrance animation to finish so targets are laid out
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      await _showTutorial();
      _demoTutorialSeen = _demo;
      await prefs?.setBool('home_onboarding_shown', true);
    }
  }

  Future<void> _showTutorial() async {
    if (_tutorialActive) return;
    _tutorialActive = true;
    final steps = [
      TutorialStep(
        title: 'Benvingut/da!',
        description:
            'Aquesta és la teva pàgina principal. Des d\'aquí pots accedir '
            'a totes les funcionalitats d\'Entrevista\'t.',
        targetKey: _welcomeKey,
        icon: Icons.waving_hand_rounded,
        accentColor: const Color(0xFF3B82F6),
      ),
      TutorialStep(
        title: 'Cerca categories',
        description:
            'Utilitza el cercador per trobar ràpidament la categoria '
            'professional que necessites.',
        targetKey: _searchKey,
        icon: Icons.search_rounded,
        accentColor: const Color(0xFF14B8A6),
      ),
      TutorialStep(
        title: 'Escull una categoria',
        description:
            'Selecciona una categoria per començar una entrevista simulada. '
            'La IA et farà una pregunta aleatòria del sector escollit.',
        targetKey: _gridKey,
        icon: Icons.category_rounded,
        accentColor: const Color(0xFFF59E0B),
      ),
      TutorialStep(
        title: 'El teu perfil',
        description:
            'Accedeix al teu perfil per veure l\'historial d\'entrevistes, '
            'els resultats i gestionar el teu compte.',
        targetKey: _profileKey,
        icon: Icons.person_rounded,
        accentColor: const Color(0xFF8B5CF6),
      ),
    ];
    await startHomeTutorial(context, steps);
    _tutorialActive = false;
  }

  @override
  Widget build(BuildContext context) {
    final found = _found;
    return AppShell(
      title: 'Inici',
      trailing: [
        // The tutorial points at the categories: not offered while there are none to point at.
        if (!_loading && !_failed && found.isNotEmpty)
          AppIconButton(AppIcons.help, label: 'Com funciona?', onPressed: _showTutorial),
        KeyedSubtree(key: _profileKey, child: AccountMenu(demo: _demo)),
      ],
      body: _failed ? _buildError() : _buildContent(context, found),
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final home = await ApiService.getHome();
      if (!mounted) return;
      setState(() {
        _categories = home.categories;
        _sessions = home.sessions;
        _loading = false;
      });
      _checkOnboarding();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  /// The categories whose name holds what was typed.
  List<InterviewCategory> get _found {
    final query = plainText(_searchController.text).trim();
    return [
      for (final category in _categories)
        if (plainText(category.name).contains(query)) category,
    ];
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Bon dia' : (hour < 20 ? 'Bona tarda' : 'Bona nit');
    // The demo has no visitor to name, even when one is signed in.
    final name = _demo ? '' : (ApiService.userName ?? '').trim().split(' ').first;
    return name.isEmpty ? greeting : '$greeting, $name';
  }

  Widget _buildError() => MessageView(
        icon: AppIcons.warn,
        alert: true,
        title: 'No s’han pogut carregar les categories',
        body: 'Comprova la connexió. Les sessions anteriors no s’han perdut.',
        actions: [AppButton('Torna-ho a provar', onPressed: _load)],
      );

  Widget _buildContent(BuildContext context, List<InterviewCategory> found) {
    final phone = context.isPhone;
    if (context.isSide) {
      // A phone on its side: title and search left of the categories. Two equal parts above and below keep search
      // and figures in the middle, with the title over them.
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 5,
              child: Column(
                children: [
                  Expanded(child: Align(alignment: Alignment.bottomCenter, child: _buildWelcome(context))),
                  const SizedBox(height: kS12),
                  _buildSearch(context),
                  const SizedBox(height: 2),
                  _buildFigures(context),
                  const Expanded(child: SizedBox()),
                ],
              ),
            ),
            const SizedBox(width: 28),
            Expanded(flex: 8, child: Center(child: _buildCategories(context, found))),
          ],
        ),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 780),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildWelcome(context),
          SizedBox(height: context.isTiny ? 10 : (phone ? 14 : kS20)),
          _buildSearch(context),
          SizedBox(height: phone ? kS4 : kS8),
          _buildFigures(context),
          SizedBox(height: phone ? kS4 : 18),
          _buildCategories(context, found),
        ],
      ),
    );
  }

  Widget _buildWelcome(BuildContext context) {
    final side = context.isSide;
    final size = side || context.isPhone ? 28.0 : 34.0;
    return Column(
      key: _welcomeKey,
      mainAxisSize: MainAxisSize.min,
      children: [
        ScreenTitle(
          _greeting,
          style: Theme.of(context).textTheme.headlineLarge!.copyWith(fontSize: size, letterSpacing: size * -.015),
        ),
        SizedBox(height: side ? 2 : kS6),
        Text(
          'Tria una categoria per començar una entrevista.',
          textAlign: TextAlign.center,
          style: appText(side || context.isTiny ? 15 : 16, 500, height: 1.55, color: context.colors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildSearch(BuildContext context) => ConstrainedBox(
        key: _searchKey,
        constraints: BoxConstraints(maxWidth: context.isSide ? double.infinity : 420),
        child: _SearchField(
          controller: _searchController,
          enabled: !_loading,
          onChanged: (_) => setState(() {}),
        ),
      );

  /// One line about the sessions so far. It keeps its height when there is nothing to say.
  Widget _buildFigures(BuildContext context) {
    final c = context.colors;
    final small = context.isPhone || context.isSide;
    final mean = meanScore(_sessions);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kTapTarget),
      child: DefaultTextStyle.merge(
        style: appText(small ? 14 : 15, 500, color: c.textSecondary),
        child: Wrap(
          alignment: WrapAlignment.center,
          runAlignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: context.isPhone ? kS12 : 18,
          children: [
            if (_loading)
              Semantics(liveRegion: true, child: const Text('Carregant les categories…'))
            else if (_sessions.isNotEmpty) ...[
              if (mean != null)
                Text.rich(TextSpan(text: 'Puntuació mitjana ', children: [
                  TextSpan(
                    text: '$mean',
                    style: appText(small ? 14 : 15, 600, color: c.textPrimary)
                        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ])),
              AppLink('Mostra l’historial', onPressed: () => context.goApp('/profile?tab=informes')),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCategories(BuildContext context, List<InterviewCategory> found) {
    final columns = context.isSide ? 2 : (context.isPhone ? 1 : 3);
    final gap = context.isSide ? kS8 : (context.isPhone ? kS6 : kS16);
    if (_loading) {
      return KeyedSubtree(
        key: _gridKey,
        child: ExcludeSemantics(
          child: _Pulse(child: _buildGrid(context, columns, gap, List.generate(6, (_) => const _Skeleton()))),
        ),
      );
    }
    if (found.isEmpty && _searchController.text.isNotEmpty) {
      return Padding(
        key: _gridKey,
        padding: const EdgeInsets.only(top: kS32),
        child: Text(
          'Cap categoria coincideix amb la cerca.',
          style: appText(15, 500, color: context.colors.textSecondary),
        ),
      );
    }
    return KeyedSubtree(
      key: _gridKey,
      child: _buildGrid(context, columns, gap, [
        for (final category in found)
          _CategoryCard(
            key: ValueKey(category.id),
            category: category,
            onPressed: () => context.goApp('/interview/${category.id}?name=${Uri.encodeComponent(category.name)}'),
          ),
      ]),
    );
  }

  /// Rows of equal columns. The cards of a row share its height; on its side all rows do.
  Widget _buildGrid(BuildContext context, int columns, double gap, List<Widget> cards) {
    final even = context.isSide;
    final grid = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var first = 0; first < cards.length; first += columns) ...[
          if (first > 0) SizedBox(height: gap),
          () {
            final row = Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = first; i < first + columns; i++) ...[
                  if (i > first) SizedBox(width: gap),
                  Expanded(child: i < cards.length ? cards[i] : const SizedBox()),
                ],
              ],
            );
            return even ? Expanded(child: row) : IntrinsicHeight(child: row);
          }(),
        ],
      ],
    );
    return even ? IntrinsicHeight(child: grid) : grid;
  }

}

// ── Search field ────────────────────────────────────────────────────────────

/// A field with an icon and no visible label, which `AppField` does not offer.
class _SearchField extends StatefulWidget {
  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const _SearchField({required this.controller, required this.enabled, required this.onChanged});

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  static const _label = 'Cerca una categoria';

  final _focus = FocusNode();
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(kRadiusMd);
    return CustomPaint(
      foregroundPainter: _focus.hasFocus ? FocusRing(c.accent, radius) : null,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
          curve: Curves.ease,
          constraints: const BoxConstraints(minHeight: kInputHeight),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.bgElevated, borderRadius: radius),
          foregroundDecoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: _hovered && widget.enabled ? c.textPrimary : c.borderStrong,
            ),
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Semantics(
                label: _label,
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  onChanged: widget.onChanged,
                  textInputAction: TextInputAction.search,
                  style: appText(16, 500, height: 1.5, color: c.textPrimary),
                  decoration: const InputDecoration(
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: EdgeInsets.fromLTRB(45, kS12, 15, kS12),
                  ),
                ),
              ),
              Positioned(
                left: 15,
                child: IgnorePointer(child: AppIcon(AppIcons.search, color: c.textSecondary)),
              ),
              // Not the field's hint, which a screen reader would read after the same words of its name.
              if (widget.controller.text.isEmpty)
                Positioned(
                  left: 45,
                  child: IgnorePointer(
                    child: ExcludeSemantics(child: Text(_label, style: appText(16, 500, color: c.textSecondary))),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Category card ───────────────────────────────────────────────────────────

/// The translucent card: a border, and around it a hairline and a soft shadow.
class _Glass extends CustomPainter {
  final AppColors colors;
  final BorderRadius radius;

  const _Glass(this.colors, this.radius);

  static BoxDecoration fill(AppColors c, BorderRadius radius, {Color? color, Color? border}) => BoxDecoration(
        color: color ?? c.glassBg,
        border: Border.all(color: border ?? c.glassBorder),
        borderRadius: radius,
      );

  /// Painted outside the card only: a BoxShadow would also show through the translucent fill.
  @override
  void paint(Canvas canvas, Size size) {
    final card = radius.toRRect(Offset.zero & size);
    canvas
      ..save()
      ..clipPath(Path()
        ..fillType = PathFillType.evenOdd
        ..addRect((Offset.zero & size).inflate(64))
        ..addRRect(card))
      ..drawRRect(
        card.shift(const Offset(0, 8)),
        Paint()
          ..color = colors.shadow
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      )
      ..drawRRect(card.inflate(1), Paint()..color = colors.glassHairline)
      ..restore();
  }

  @override
  bool shouldRepaint(_Glass old) => old.colors != colors || old.radius != radius;
}

class _CategoryCard extends StatelessWidget {
  final InterviewCategory category;
  final VoidCallback onPressed;

  const _CategoryCard({super.key, required this.category, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phone = context.isPhone;
    final side = context.isSide;
    final row = phone || side;
    final radius = BorderRadius.circular(side ? kRadius18 : (phone ? kRadiusXl : kRadiusGlass));
    final tile = side ? 32.0 : (context.isTiny ? 36.0 : (phone ? 40.0 : 48.0));
    final name = Text(
      category.name,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      textAlign: row ? TextAlign.left : TextAlign.center,
      style: appText(side ? 14 : (phone ? 15 : 16), 600, height: side ? 1.25 : 1.3, color: c.textPrimary),
    );
    final description = category.description ?? '';
    final texts = [
      name,
      if (description.isNotEmpty) ...[
        if (!row) const SizedBox(height: kS4),
        Text(
          description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: row ? TextAlign.left : TextAlign.center,
          style: appText(
            side ? 12.5 : (phone ? 13 : 14),
            500,
            height: side ? 1.25 : (phone ? 1.3 : 1.35),
            color: c.textSecondary,
          ),
        ),
      ],
    ];
    final icon = Container(
      width: tile,
      height: tile,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.tint, borderRadius: BorderRadius.circular(kRadius14)),
      child: AppIcon(AppIcons.forCategory(category.name), size: 24, stroke: 1.4, color: c.accent),
    );
    // A button, not a link: Flutter 3.27 for the web gives a link no role, and the cards would read as one text.
    return AppPressable(
      onPressed: onPressed,
      radius: radius,
      builder: (context, states) {
        final hover = states.contains(WidgetState.hovered);
        final card = AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250),
          curve: Curves.ease,
          constraints: BoxConstraints(minHeight: _cardHeight(context, skeleton: false)),
          padding: side
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: kS6)
              : phone
                  ? EdgeInsets.symmetric(horizontal: context.isTiny ? kS12 : 14, vertical: kS6)
                  : EdgeInsets.fromLTRB(kS16, context.isShort ? 14 : kS24, kS16, kS16),
          decoration: _Glass.fill(
            c,
            radius,
            color: hover ? c.bgElevated : null,
            border: hover ? c.mark.withValues(alpha: .45) : null,
          ),
          child: row
              ? Row(
                  children: [
                    icon,
                    SizedBox(width: side ? 10 : (context.isTiny ? kS12 : 14)),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: texts,
                      ),
                    ),
                  ],
                )
              : Column(children: [icon, const SizedBox(height: kS12), ...texts]),
        );
        return CustomPaint(painter: _Glass(c, radius), child: card);
      },
    );
  }
}

// ── Loading ─────────────────────────────────────────────────────────────────

double _cardHeight(BuildContext context, {required bool skeleton}) => context.isSide
    ? 72
    : context.isPhone
        ? 58
        : context.isShort
            ? 140
            : (skeleton ? 168 : 172);

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(kRadiusGlass);
    return CustomPaint(
      painter: _Glass(c, radius),
      child: Container(height: _cardHeight(context, skeleton: true), decoration: _Glass.fill(c, radius)),
    );
  }
}

/// Fades its child down to half and back. It stands still with reduced motion.
class _Pulse extends StatefulWidget {
  final Widget child;

  const _Pulse({required this.child});

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _beat = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _beat.reset();
    } else if (!_beat.isAnimating) {
      _beat.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _beat.drive(Tween(begin: 1.0, end: .5).chain(CurveTween(curve: Curves.easeInOut))),
        child: widget.child,
      );
}
