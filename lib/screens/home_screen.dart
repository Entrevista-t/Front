import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
  const HomeScreen({super.key, this.waitForTutorial = false});

  /// Adds time for the entrance when Home follows another app page.
  final bool waitForTutorial;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  /// The demo stores nothing: whether its tutorial was seen lasts as long as the page.
  static bool _demoTutorialSeen = false;
  final bool _demo = ApiService.demo;

  List<InterviewCategory> _categories = [];
  List<InterviewSession> _sessions = [];
  Map<String, String> _samples = {};
  String? _sampleCategoryId;
  bool _loading = true;
  bool _failed = false;
  bool _tutorialActive = false;
  bool _tutorialOpened = false;
  late final bool _waitForTutorial;
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();

  // Tutorial spotlight keys
  final _welcomeKey = GlobalKey();
  final _searchKey = GlobalKey();
  final _gridKey = GlobalKey();
  final _profileKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _waitForTutorial = widget.waitForTutorial;
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _checkOnboarding() async {
    if (_categories.isEmpty) return;
    final seen = _demo
        ? _demoTutorialSeen
        : (await SharedPreferences.getInstance()).getBool('home_onboarding_shown') ?? false;
    if (seen || !mounted) return;

    if (_waitForTutorial && !MediaQuery.disableAnimationsOf(context)) {
      await Future.delayed(const Duration(milliseconds: 600));
    } else {
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted || ModalRoute.isCurrentOf(context) != true || _found.isEmpty || _tutorialOpened) return;
    await _showTutorial();
  }

  Future<void> _showTutorial() async {
    if (_tutorialActive) return;
    _tutorialActive = true;
    _tutorialOpened = true;
    final steps = [
      TutorialStep(
        title: 'Et donem la benvinguda',
        description: 'Aquesta és la teva pàgina principal. Des d’aquí arribes a tot.',
        targetKey: _welcomeKey,
        icon: AppIcons.talk,
      ),
      TutorialStep(
        title: 'Cerca categories',
        description: 'Escriu al cercador per trobar la categoria professional que necessites.',
        targetKey: _searchKey,
        icon: AppIcons.search,
      ),
      TutorialStep(
        title: 'Tria una categoria',
        description: 'Quan en triïs una comença l’entrevista, amb una pregunta a l’atzar d’aquell sector.',
        targetKey: _gridKey,
        icon: AppIcons.work,
      ),
      TutorialStep(
        title: 'El teu perfil',
        description: 'Hi trobes l’historial d’entrevistes, els resultats i la gestió del compte.',
        targetKey: _profileKey,
        icon: AppIcons.user,
        circular: true,
      ),
    ];
    try {
      await startHomeTutorial(context, steps);
      if (_demo) {
        _demoTutorialSeen = true;
      } else {
        final prefs = await SharedPreferences.getInstance();
        if (prefs.getBool('home_onboarding_shown') != true) {
          await prefs.setBool('home_onboarding_shown', true);
        }
      }
    } finally {
      _tutorialActive = false;
    }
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
        _samples = home.samples;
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
                  Expanded(child: Align(alignment: Alignment.topCenter, child: _buildSample(context, found))),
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
          _buildSample(context, found),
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
          focusNode: _searchFocus,
          enabled: !_loading,
          onChanged: (_) => setState(() => _sampleCategoryId = null),
        ),
      );

  /// One line about the sessions so far. It keeps its height when there is nothing to say.
  Widget _buildFigures(BuildContext context) {
    final c = context.colors;
    final phone = context.isPhone;
    final small = phone || context.isSide;
    final analysed = _sessions.where((s) => s.overallScore != null).length;
    final mean = meanScore(_sessions);
    final inProgress = _sessions.any((s) => s.isProcessing || s.isPending);
    final numberStyle = appText(small ? 14 : 15, 600, color: c.textPrimary)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures(), FontFeature.liningFigures()]);
    final history = AppLink('Mostra l’historial', onPressed: () => context.goApp('/profile?tab=informes'));
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kTapTarget),
      child: DefaultTextStyle.merge(
        style: appText(small ? 14 : 15, 500, color: c.textSecondary),
        child: Wrap(
          alignment: WrapAlignment.center,
          runAlignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: phone ? kS12 : 18,
          children: [
            if (_loading)
              Semantics(liveRegion: true, child: const Text('Carregant les categories…'))
            else if (_sessions.isEmpty)
              const Text('Encara no has fet cap entrevista. És una sola pregunta.')
            else if (analysed > 0 && mean != null) ...[
              Text.rich(TextSpan(text: 'Puntuació mitjana ', children: [TextSpan(text: '$mean', style: numberStyle)])),
              if (!small)
                Text.rich(TextSpan(children: [
                  TextSpan(text: '$analysed', style: numberStyle),
                  TextSpan(text: analysed == 1 ? ' sessió amb informe' : ' sessions amb informe'),
                ])),
              history,
            ] else if (inProgress) ...[
              const Text('La primera resposta s’està analitzant.'),
              history,
            ] else
              history,
          ],
        ),
      ),
    );
  }

  Widget _buildSample(BuildContext context, List<InterviewCategory> found) {
    if (_loading || found.isEmpty) return const SizedBox.shrink();
    InterviewCategory? picked;
    InterviewCategory? general;
    InterviewCategory? first;
    for (final category in found) {
      if (!_samples.containsKey(category.id)) continue;
      first ??= category;
      if (category.name.endsWith('General')) general ??= category;
      if (category.id == _sampleCategoryId) picked = category;
    }
    picked ??= general ?? first;
    if (picked == null) return const SizedBox.shrink();
    final side = context.isSide;
    final phone = context.isPhone;
    final size = side ? 13.0 : 14.0;
    return Padding(
      padding: EdgeInsets.only(top: side ? kS4 : (phone ? 10 : 14)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 780,
          // Keep the line's height on narrow and sideways screens so hovering cards does not shift content.
          minHeight: side ? size * 4.35 : (phone ? size * 2.9 : 0),
        ),
        child: _Balanced(
          '${picked.name}, per exemple: «${_samples[picked.id]}»',
          textAlign: TextAlign.center,
          style: appText(size, 500, height: 1.45, color: context.colors.textSecondary),
        ),
      ),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    _sampleCategoryId = null;
    setState(() {});
    _searchFocus.requestFocus();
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
      final c = context.colors;
      return Padding(
        key: _gridKey,
        padding: EdgeInsets.only(top: context.isSide ? 0 : 40),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Cap categoria coincideix amb «${_searchController.text.trim()}»',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: kS6),
              Text(
                'Prova una paraula més curta o esborra la cerca.',
                textAlign: TextAlign.center,
                style: appText(16, 500, height: 1.55, color: c.textSecondary),
              ),
              const SizedBox(height: kS20),
              AppButton('Esborra la cerca', kind: AppButtonKind.outline, onPressed: _clearSearch),
            ],
          ),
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
            best: bestScore(_sessions, category.name),
            onSample: () {
              if (_sampleCategoryId != category.id) setState(() => _sampleCategoryId = category.id);
            },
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
  final FocusNode focusNode;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.onChanged,
  });

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  static const _label = 'Cerca una categoria';

  bool _hovered = false;

  void _onFocus() => setState(() {});

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(_SearchField old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      old.focusNode.removeListener(_onFocus);
      widget.focusNode.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(kRadiusMd);
    return CustomPaint(
      foregroundPainter: widget.focusNode.hasFocus ? FocusRing(c.accent, radius) : null,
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
                  focusNode: widget.focusNode,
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
  final int? best;
  final VoidCallback onSample;
  final VoidCallback onPressed;

  const _CategoryCard({
    super.key,
    required this.category,
    this.best,
    required this.onSample,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phone = context.isPhone;
    final side = context.isSide;
    final row = phone || side;
    final radius = BorderRadius.circular(side ? kRadius18 : (phone ? kRadiusXl : kRadiusGlass));
    final tile = side ? 32.0 : (context.isTiny ? 36.0 : (phone ? 40.0 : 48.0));
    final name = _Balanced(
      category.name,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      textAlign: row ? TextAlign.left : TextAlign.center,
      style: appText(side ? 14 : (phone ? 15 : 16), 600, height: side ? 1.25 : 1.3, color: c.textPrimary),
    );
    final description = category.description ?? '';
    final subSize = side ? 12.5 : (phone ? 13.0 : 14.0);
    final subHeight = side ? 1.25 : (phone ? 1.3 : 1.35);
    final texts = [
      name,
      if (description.isNotEmpty) ...[
        if (!row) const SizedBox(height: kS4),
        _Balanced(
          description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: row ? TextAlign.left : TextAlign.center,
          style: appText(subSize, 500, height: subHeight, color: c.textSecondary),
        ),
      ],
      if (best != null) ...[
        if (!row) const SizedBox(height: kS4),
        Text.rich(
          TextSpan(
            text: 'Millor puntuació: ',
            children: [
              TextSpan(
                text: '$best',
                style: const TextStyle(fontFeatures: [FontFeature.tabularFigures(), FontFeature.liningFigures()]),
              ),
            ],
          ),
          textAlign: row ? TextAlign.left : TextAlign.center,
          style: appText(subSize, 500, height: subHeight, color: c.textPrimary),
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
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focused) {
        if (focused) onSample();
      },
      child: MouseRegion(
        opaque: false,
        onEnter: (_) => onSample(),
        child: AppPressable(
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
        ),
      ),
    );
  }
}

/// Keeps line lengths balanced when [text] wraps onto two or more lines.
class _Balanced extends SingleChildRenderObjectWidget {
  final String text;
  final TextStyle style;
  final TextAlign textAlign;
  final int? maxLines;

  const _Balanced._({
    required this.text,
    required this.style,
    required this.textAlign,
    this.maxLines,
    required Widget child,
  }) : super(child: child);

  factory _Balanced(
    String text, {
    required TextStyle style,
    TextAlign textAlign = TextAlign.center,
    int? maxLines,
    TextOverflow? overflow,
  }) =>
      _Balanced._(
        text: text,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        child: Text(text, textAlign: textAlign, maxLines: maxLines, overflow: overflow, style: style),
      );

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBalanced(
        text: text,
        style: style,
        textAlign: textAlign,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: maxLines,
      );

  @override
  void updateRenderObject(BuildContext context, _RenderBalanced renderObject) {
    renderObject
      ..text = text
      ..style = style
      ..textAlign = textAlign
      ..textDirection = Directionality.of(context)
      ..textScaler = MediaQuery.textScalerOf(context)
      ..maxLines = maxLines;
  }
}

class _RenderBalanced extends RenderShiftedBox {
  _RenderBalanced({
    required String text,
    required TextStyle style,
    required TextAlign textAlign,
    required TextDirection textDirection,
    required TextScaler textScaler,
    int? maxLines,
  })  : _text = text,
        _style = style,
        _textAlign = textAlign,
        _textDirection = textDirection,
        _textScaler = textScaler,
        _maxLines = maxLines,
        super(null);

  String _text;
  set text(String value) {
    if (_text == value) return;
    _text = value;
    markNeedsLayout();
  }

  TextStyle _style;
  set style(TextStyle value) {
    if (_style == value) return;
    _style = value;
    markNeedsLayout();
  }

  TextAlign _textAlign;
  set textAlign(TextAlign value) {
    if (_textAlign == value) return;
    _textAlign = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (_textDirection == value) return;
    _textDirection = value;
    markNeedsLayout();
  }

  TextScaler _textScaler;
  set textScaler(TextScaler value) {
    if (_textScaler == value) return;
    _textScaler = value;
    markNeedsLayout();
  }

  int? _maxLines;
  set maxLines(int? value) {
    if (_maxLines == value) return;
    _maxLines = value;
    markNeedsLayout();
  }

  double _balancedWidth(double maxWidth) {
    if (!maxWidth.isFinite || maxWidth <= 0) return maxWidth;
    TextPainter paintAt(double w) => TextPainter(
          text: TextSpan(text: _text, style: _style),
          textAlign: _textAlign,
          textDirection: _textDirection,
          textScaler: _textScaler,
          maxLines: _maxLines,
        )..layout(maxWidth: w);
    final full = paintAt(maxWidth);
    final lines = full.computeLineMetrics().length;
    var lo = full.minIntrinsicWidth.clamp(0.0, maxWidth);
    if (lines <= 1 || full.didExceedMaxLines || lo >= maxWidth) return maxWidth;
    var hi = maxWidth;
    for (var i = 0; i < 12; i++) {
      final mid = (lo + hi) / 2;
      final probe = paintAt(mid);
      if (!probe.didExceedMaxLines && probe.computeLineMetrics().length <= lines) {
        hi = mid;
      } else {
        lo = mid;
      }
    }
    return (hi + 0.5).clamp(0.0, maxWidth);
  }

  BoxConstraints _childConstraints(BoxConstraints constraints) {
    final w = _balancedWidth(constraints.maxWidth);
    return BoxConstraints(
      maxWidth: w,
      minHeight: constraints.minHeight,
      maxHeight: constraints.maxHeight,
    );
  }

  @override
  double computeMinIntrinsicHeight(double width) => super.computeMinIntrinsicHeight(_balancedWidth(width));

  @override
  double computeMaxIntrinsicHeight(double width) => super.computeMaxIntrinsicHeight(_balancedWidth(width));

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(child!.getDryLayout(_childConstraints(constraints)));

  @override
  void performLayout() {
    child!.layout(_childConstraints(constraints), parentUsesSize: true);
    size = constraints.constrain(child!.size);
    final dx = _textAlign == TextAlign.left ? 0.0 : (size.width - child!.size.width) / 2;
    (child!.parentData as BoxParentData).offset = Offset(dx, 0);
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
