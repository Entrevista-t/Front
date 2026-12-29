import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/interview_models.dart';
import '../services/api_service.dart';
import '../services/nav.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_section_header.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/dot_grid_background.dart';
import '../widgets/session_tile.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with TickerProviderStateMixin {
  List<InterviewSession> _sessions = [];
  bool _loading = true;
  String _name = 'Usuari';
  String _email = 'usuari@entrevistat.com';
  String? _photoUrl;
  final bool _demo = ApiService.demo;

  late final AnimationController _statsCtrl;
  late final AnimationController _listCtrl;

  @override
  void initState() {
    super.initState();
    _statsCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _listCtrl = AnimationController(vsync: this);
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = await ApiService.getUserProfile();
      setState(() {
        _name = profile['nom'] as String? ?? 'Usuari';
        _email = profile['email'] as String? ?? '';
        _photoUrl = profile['url_foto'] as String?;
      });
    } catch (_) {
      // Fall back to cached values; in the demo they would be a real account's.
      if (!_demo) {
        final prefs = await SharedPreferences.getInstance();
        setState(() {
          _name = prefs.getString('user_name') ?? 'Usuari';
          _email = prefs.getString('user_email') ?? '';
        });
      }
    }
    try {
      final sessions = await ApiService.getRecentSessions();
      setState(() { _sessions = sessions; });
    } catch (_) {}
    setState(() { _loading = false; });
    _statsCtrl.forward();
    _listCtrl
      ..duration = Duration(milliseconds: 600 + 100 * _sessions.length)
      ..forward();
  }

  double get _avgScore {
    final completed = _sessions.where((s) => s.overallScore != null).toList();
    if (completed.isEmpty) return 0;
    return completed.map((s) => s.overallScore!).reduce((a, b) => a + b) / completed.length;
  }

  @override
  void dispose() {
    _statsCtrl.dispose();
    _listCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.bgBase,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.goApp('/home'),
        ),
        title: const Text('Perfil'),
        actions: [
          TextButton.icon(
            onPressed: () => context.goApp('/profile/edit'),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Editar'),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : DotGridBackground(
              showGlows: true,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: ListView(
                    padding: const EdgeInsets.all(kPagePadding),
                    children: [
                SizedBox(height: MediaQuery.of(context).padding.top + kToolbarHeight + kS16),
                _buildUserCard(),
                const SizedBox(height: kS32),
                AppSectionHeader(title: 'Informes passats'),
                const SizedBox(height: kS16),
                if (_sessions.isEmpty)
                  AppEmptyState(
                    icon: Icons.inbox_outlined,
                    message: 'Encara no has fet cap entrevista',
                    buttonLabel: 'Fer la primera entrevista',
                    onButtonTap: () => context.goApp('/home'),
                  )
                else
                  ..._sessions.asMap().entries.map((entry) {
                    final i = entry.key;
                    final s = entry.value;
                    final count = _sessions.length;
                    final begin = count > 0 ? (i / (count + 1)) : 0.0;
                    final end = count > 0 ? ((i + 1) / (count + 1)).clamp(0.0, 1.0) : 1.0;
                    final interval = CurvedAnimation(
                      parent: _listCtrl,
                      curve: Interval(begin, end, curve: kCurveEntrance),
                    );
                    return FadeTransition(
                      opacity: interval,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.15),
                          end: Offset.zero,
                        ).animate(interval),
                        child: SessionTile(
                          session: s,
                          onTap: () => context.goApp('/results/${s.id}'),
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: kS24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: context.colors.gradientCardBorder,
        borderRadius: BorderRadius.circular(kRadiusMd),
      ),
      child: Container(
        margin: const EdgeInsets.all(1),
        padding: const EdgeInsets.all(kS24),
        decoration: BoxDecoration(
          color: context.colors.bgElevated,
          borderRadius: BorderRadius.circular(kRadiusMd),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 500;
            final userInfo = Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: kAccent.withValues(alpha: 0.08),
                  backgroundImage: !_demo && _photoUrl != null
                      ? NetworkImage('${ApiService.baseUrl}$_photoUrl')
                      : null,
                  child: _demo || _photoUrl == null
                      ? const Icon(Icons.person, color: kAccent, size: 38)
                      : null,
                ),
                const SizedBox(width: kS16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_name, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: kS4),
                      Text(_email, style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: kS12),
                      const AppChip('Pla gratuït'),
                    ],
                  ),
                ),
              ],
            );

            final statBadges = IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _statBadge('${_sessions.length}', 'Sessions', Icons.videocam_outlined),
                  ),
                  const SizedBox(width: kS12),
                  Expanded(
                    child: _statBadge('${_avgScore.toInt()}%', 'Puntuació\nMitjana', Icons.bar_chart_rounded),
                  ),
                ],
              ),
            );

            if (isMobile) {
              return Column(
                children: [
                  userInfo,
                  const SizedBox(height: kS16),
                  statBadges,
                ],
              );
            }

            final badgeWidth = (constraints.maxWidth * 0.5 - kS16 - kS12) / 2;
            return Row(
              children: [
                Expanded(child: userInfo),
                const SizedBox(width: kS12),
                IntrinsicHeight(
                  child: Row(
                    children: [
                      SizedBox(width: badgeWidth, child: _statBadge('${_sessions.length}', 'Sessions', Icons.videocam_outlined)),
                      const SizedBox(width: kS12),
                      SizedBox(width: badgeWidth, child: _statBadge('${_avgScore.toInt()}%', 'Puntuació\nMitjana', Icons.bar_chart_rounded)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _statBadge(String value, String label, IconData icon) {
    final curved = CurvedAnimation(parent: _statsCtrl, curve: kCurveEntrance);
    final numericPart = RegExp(r'\d+').firstMatch(value);

    return AnimatedBuilder(
      animation: curved,
      builder: (context, _) {
        String display = value;
        if (numericPart != null) {
          final target = int.parse(numericPart.group(0)!);
          final current = (target * curved.value).round();
          display = value.replaceFirst(numericPart.group(0)!, '$current');
        }
        return Container(
          padding: const EdgeInsets.symmetric(vertical: kS12, horizontal: kS12),
          decoration: BoxDecoration(
            color: context.colors.bgSurface,
            borderRadius: BorderRadius.circular(kRadiusMd),
            border: Border.all(color: context.colors.borderSubtle),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: kAccent, size: 20),
              const SizedBox(height: kS6),
              Text(display,
                  style: Theme.of(context).textTheme.titleSmall,
                  textAlign: TextAlign.center),
              const SizedBox(height: kS4),
              Text(label,
                  style: Theme.of(context).textTheme.labelSmall,
                  textAlign: TextAlign.center),
            ],
          ),
        );
      },
    );
  }
}
