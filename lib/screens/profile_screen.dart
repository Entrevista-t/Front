import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart' show EntrevistatApp;
import '../models/interview_models.dart';
import '../services/api_service.dart';
import '../services/nav.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import '../widgets/account_menu.dart';
import '../widgets/app_button.dart';
import '../widgets/app_dialog.dart';
import '../widgets/app_icons.dart';
import '../widgets/app_pressable.dart';
import '../widgets/app_shell.dart';
import '../widgets/app_tabs.dart';
import '../widgets/app_toast.dart';
import '../widgets/balanced_text.dart';
import '../widgets/message_view.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/score_chart.dart';
import '../widgets/screen_title.dart';
import '../widgets/segmented.dart';
import '../widgets/tab_panel.dart';

const _tabIds = ['evolucio', 'informes', 'preferencies'];
const _tabLabels = ['Evolució', 'Informes', 'Preferències'];

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final bool _demo;
  List<InterviewSession>? _sessions;
  String _name = 'Usuari';
  String _email = '';
  String? _photoUrl;
  bool _confirmingDelete = false;
  bool _deleting = false;
  bool _historyFailed = false;

  @override
  void initState() {
    super.initState();
    _demo = ApiService.demo;
    _load();
  }

  @override
  Widget build(BuildContext context) => AppShell(
        title: 'Perfil',
        leading: AppIconButton(
          AppIcons.back,
          label: 'Torna a l’inici',
          onPressed: () => context.goApp('/home'),
        ),
        trailing: const [AccountMenu()],
        topAligned: _sessions != null,
        padding: _sessions != null && context.isPhone && !context.isSide
            ? const EdgeInsets.fromLTRB(kS20, 2, kS20, kS6)
            : null,
        body: _sessions == null ? const AppSpinner() : _buildProfile(context),
      );

  Future<void> _load() async {
    try {
      final profile = await ApiService.getUserProfile();
      if (!mounted) return;
      _name = profile['nom'] as String? ?? 'Usuari';
      _email = profile['email'] as String? ?? '';
      _photoUrl = profile['url_foto'] as String?;
    } catch (_) {
      if (!_demo) {
        final prefs = await SharedPreferences.getInstance();
        if (!mounted) return;
        _name = prefs.getString('user_name') ?? 'Usuari';
        _email = prefs.getString('user_email') ?? '';
      }
    }

    var sessions = <InterviewSession>[];
    if (!mounted) return;
    try {
      sessions = await ApiService.getRecentSessions();
    } catch (_) {
      _historyFailed = true;
    }
    if (!mounted) return;
    setState(() => _sessions = sessions);
  }

  void _retry() {
    setState(() {
      _sessions = null;
      _historyFailed = false;
    });
    _load();
  }

  /// In the card, so that the rest of the profile stays at hand.
  Widget _buildFailed() => Padding(
        padding: const EdgeInsets.symmetric(vertical: kS16),
        child: MessageView(
          icon: AppIcons.warn,
          alert: true,
          title: 'No s’ha pogut carregar l’historial',
          body: 'Comprova la connexió i torna-ho a provar.',
          actions: [AppButton('Torna-ho a provar', onPressed: _retry)],
        ),
      );

  Widget _buildProfile(BuildContext context) {
    final query = GoRouterState.of(context).uri.queryParameters['tab'];
    final tab = _tabIds.contains(query) ? query! : _tabIds.first;
    final summary = _buildSummary(context);
    final tabs = AppTabs(
        label: 'Perfil',
        ids: _tabIds,
        labels: _tabLabels,
        current: tab,
        onChange: _openTab);
    final panel = _buildPanel(context, tab);
    final side = context.isSide;
    final gap = SizedBox(
        height: side
            ? kS8
            : (context.isPhone ? kS12 : (context.isShort ? 14 : kS20)));
    return SizedBox(
      width: 820,
      child: side
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 230,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [summary, gap, tabs]),
                ),
                const SizedBox(width: kS24),
                Expanded(child: panel),
              ],
            )
          : Column(children: [summary, gap, tabs, gap, panel]),
    );
  }

  void _openTab(String tab) {
    final location = tab == _tabIds.first ? '/profile' : '/profile?tab=$tab';
    Router.neglect(context, () => context.goApp(location));
  }

  Widget _buildSummary(BuildContext context) {
    final side = context.isSide;
    final phone = context.isPhone;
    final size = side ? 22.0 : (phone ? 25.0 : 32.0);
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProfileAvatar(name: _name, photoUrl: _photoUrl, demo: _demo, small: side),
        const SizedBox(width: kS20),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScreenTitle(
                _name,
                textAlign: TextAlign.start,
                style: Theme.of(context)
                    .textTheme
                    .headlineLarge!
                    .copyWith(fontSize: size, letterSpacing: size * -.015),
              ),
              if (_email.isNotEmpty)
                Text(
                  _email,
                  textAlign: TextAlign.start,
                  style: appText(side ? 14 : 16, 500,
                      height: side ? 1.4 : (phone ? 1.45 : 1.55), color: c.textSecondary),
                ),
              AppPressable(
                onPressed: () => context.goApp('/profile/edit'),
                link: true,
                pressedScale: 1,
                radius: BorderRadius.circular(kRadiusSm),
                builder: (_, __) => ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: kTapTarget),
                  child: Center(
                    widthFactor: 1,
                    child: Text('Edita el perfil', style: appText(14, 600, color: c.accent)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPanel(BuildContext context, String tab) => TabPanel(
        tab: tab,
        child: switch (tab) {
          'informes' => _buildReports(context),
          'preferencies' => _buildPreferences(context),
          _ => _buildEvolution(context),
        },
      );

  Widget _buildPreferences(BuildContext context) {
    final theme = EntrevistatApp.themeNotifier;
    final motion = EntrevistatApp.motionNotifier;
    final rows = [
      _SettingRow(
        'Tema',
        ListenableBuilder(
          listenable: theme,
          builder: (_, __) => Segmented<ThemeMode>(
            label: 'Tema',
            options: const {ThemeMode.light: 'Clar', ThemeMode.dark: 'Fosc'},
            selected: theme.mode,
            onChanged: theme.setMode,
          ),
        ),
      ),
      _SettingRow(
        'Moviment',
        MediaQuery.disableAnimationsOf(context)
            ? Text('Aturat pel dispositiu',
                style: appText(14, 500, color: context.colors.textSecondary))
            : ListenableBuilder(
                listenable: motion,
                builder: (_, __) => Segmented<bool>(
                  label: 'Moviment',
                  options: const {false: 'Actiu', true: 'Aturat'},
                  selected: motion.paused,
                  onChanged: (paused) => motion.paused = paused,
                ),
              ),
      ),
      _SettingRow(
        'Privacitat',
        AppButton(
          'Política de privacitat',
          kind: AppButtonKind.text,
          compact: true,
          inset: 0,
          onPressed: () => context.goApp('/privacy?from=preferencies'),
        ),
      ),
      _SettingRow(
        'Sessió',
        AppButton(
          _demo ? 'Surt de la demo' : 'Tanca la sessió',
          kind: AppButtonKind.text,
          compact: true,
          inset: 0,
          onPressed: _deleting ? null : _leave,
        ),
      ),
      _SettingRow(
        'Compte',
        AppButton(
          'Elimina el compte',
          kind: AppButtonKind.text,
          danger: true,
          compact: true,
          inset: 0,
          onPressed: _deleting ? null : _deleteAccount,
        ),
      ),
    ];
    // As in the design, the line between two rows is part of the lower one's height.
    return Column(
      children: [
        for (final (index, row) in rows.indexed)
          Container(
            decoration: index == 0
                ? null
                : BoxDecoration(border: Border(top: BorderSide(color: context.colors.borderSubtle))),
            constraints: const BoxConstraints(minHeight: 64),
            child: row,
          ),
      ],
    );
  }

  Future<void> _leave() async {
    final router = GoRouter.of(context);
    if (!_demo) await ApiService.logout();
    router.go('/landing');
  }

  Future<void> _deleteAccount() async {
    if (_confirmingDelete || _deleting) return;
    _confirmingDelete = true;
    final confirmed = await confirmDialog(
      context,
      title: 'Vols eliminar el compte?',
      body: 'S’esborraran el perfil i tots els informes. No es pot desfer.',
      keep: 'Conserva el compte',
      confirm: 'Elimina el compte',
    );
    _confirmingDelete = false;
    if (!mounted || !confirmed) return;
    if (_demo) {
      // The new document reads the confirmation from the address.
      context.go('/landing?demoDeleted=1');
      return;
    }

    setState(() => _deleting = true);
    try {
      await ApiService.deleteAccount();
      if (!mounted) return;
      showToast(context, 'S’ha eliminat el compte');
      context.go('/landing');
    } catch (_) {
      if (mounted) {
        showToast(
            context, 'No s’ha pogut eliminar el compte. Torna-ho a provar.');
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Widget _buildEvolution(BuildContext context) {
    if (_historyFailed) return _buildFailed();
    final sessions = _sessions!;
    final analysed = [
      for (final session in sessions.reversed)
        if (session.overallScore case final double score)
          (session: session, score: score),
    ];

    if (analysed.isEmpty) {
      final title = sessions.isEmpty
          ? 'Encara no has fet cap entrevista'
          : sessions.any((s) => s.isProcessing || s.isPending)
              ? 'El primer informe s’està analitzant'
              : 'Encara no hi ha cap informe';
      return _buildEmpty(title,
          'Quan tinguis el primer informe, aquí veuràs com evoluciona la puntuació.');
    }

    final narrow = context.isPhone;
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          // A phone spreads them over the card.
          mainAxisAlignment: narrow ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start,
          children: [
            Flexible(child: _Figure(analysed.length, 'sessions amb informe')),
            SizedBox(width: narrow ? 22 : 44),
            Flexible(child: _Figure(meanScore(sessions)!, 'puntuació mitjana')),
          ],
        ),
        const SizedBox(height: kS12),
        ScoreChart(points: analysed, height: narrow ? 220 : 270),
      ],
    );
  }

  Widget _buildReports(BuildContext context) {
    if (_historyFailed) return _buildFailed();
    final sessions = _sessions!;
    if (sessions.isEmpty) {
      return _buildEmpty(
          'Encara no has fet cap entrevista', 'L’informe apareixerà aquí.');
    }
    return Column(
      children: [
        for (final (index, session) in sessions.indexed) ...[
          if (index != 0)
            Divider(color: context.colors.borderSubtle, height: 1),
          _ReportRow(session, onRepeat: () => _repeat(session)),
        ],
      ],
    );
  }

  Widget _buildEmpty(String title, String body) => Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          children: [
            Semantics(
                header: true,
                child: BalancedText(title,
                    style: Theme.of(context).textTheme.headlineSmall!)),
            const SizedBox(height: kS6),
            Text(body,
                style: appText(16, 500,
                    height: 1.5, color: context.colors.textSecondary)),
            if (_sessions!.isEmpty) ...[
              const SizedBox(height: kS20),
              AppButton('Fes la primera entrevista',
                  onPressed: () => context.goApp('/home')),
            ],
          ],
        ),
      );

  Future<void> _repeat(InterviewSession session) async {
    var location = '/home';
    try {
      final categories = await ApiService.getCategories();
      final category = categories
          .where((category) => category.name == session.categoryName)
          .firstOrNull;
      if (category != null) {
        location =
            '/interview/${category.id}?name=${Uri.encodeQueryComponent(category.name)}';
      }
    } catch (_) {}
    if (mounted) context.goApp(location);
  }
}

class _SettingRow extends StatelessWidget {
  final String label;
  final Widget action;

  const _SettingRow(this.label, this.action);

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text(label, style: appText(16, 600)),
          const SizedBox(width: kS12),
          Expanded(child: Align(alignment: Alignment.centerRight, child: action)),
        ],
      );
}

class _Figure extends StatelessWidget {
  final int value;
  final String label;

  const _Figure(this.value, this.label);

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text('$value',
              style: appText(context.isPhone ? 32 : 38, 400, serif: true, height: 1)
                  .copyWith(fontFeatures: const [FontFeature.liningFigures()])),
          const SizedBox(width: 10),
          Flexible(
              child: Text(label,
                  textAlign: TextAlign.start,
                  style:
                      appText(14, 500, color: context.colors.textSecondary))),
        ],
      );
}

class _ReportRow extends StatelessWidget {
  final InterviewSession session;
  final VoidCallback onRepeat;

  const _ReportRow(this.session, {required this.onRepeat});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final category = session.categoryName ?? 'Entrevista';
    final date = shortDate(session.date);
    final detail = session.isCompleted
        ? '$date de ${session.date.year}'
        : session.isError
            ? '$date No analitzada'
            : date;
    final score = session.overallScore?.round();
    final icon = session.isCompleted
        ? AppIcons.check
        : (session.isError ? AppIcons.warn : AppIcons.clock);
    final end = session.isCompleted
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (score != null)
                Text('$score', style: appText(17, 600, color: c.textPrimary)),
              const SizedBox(width: kS8),
              AppIcon(AppIcons.next, color: c.textSecondary),
            ],
          )
        : session.isError
            ? AppButton('Repeteix',
                onPressed: onRepeat,
                kind: AppButtonKind.text,
                compact: true,
                inset: 0)
            : Text('Analitzant…',
                style: appText(14, 500, color: c.textSecondary));

    Widget row({bool hover = false}) => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Row(
            children: [
              AppIcon(icon, color: session.isError ? c.low : c.accent),
              const SizedBox(width: 14),
              Expanded(
                child: Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      category,
                      textAlign: TextAlign.start,
                      style:
                          appText(15, 600, height: 1.35, color: c.textPrimary)
                              .copyWith(
                                  decoration:
                                      hover ? TextDecoration.underline : null),
                    ),
                    Text(detail,
                        textAlign: TextAlign.start,
                        style: appText(14, 500,
                            height: 1.35, color: c.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(width: kS8),
              end,
            ],
          ),
        );

    if (!session.isCompleted) return row();
    return AppPressable(
      label: '$category, $detail${score == null ? '' : ', $score'}',
      link: true,
      radius: BorderRadius.circular(kRadiusSm),
      onPressed: () => context.goApp('/results/${session.id}'),
      builder: (_, states) => row(hover: states.contains(WidgetState.hovered)),
    );
  }
}
