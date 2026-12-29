import 'package:flutter/material.dart';

import '../services/nav.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import '../widgets/account_menu.dart';
import '../widgets/app_button.dart';
import '../widgets/app_icons.dart';
import '../widgets/app_shell.dart';
import '../widgets/score_ring.dart';
import '../widgets/screen_title.dart';

/// Confirms that the answer was sent. The demo says that nothing was, and offers an example report.
class ReportSentScreen extends StatelessWidget {
  /// In the demo, the id of the example report to open.
  final String sessionId;
  const ReportSentScreen({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context) => AppShell(
        title: 'Enviada',
        leading: AppIconButton(AppIcons.back, label: 'Torna a l’inici', onPressed: () => _home(context)),
        trailing: const [AccountMenu()],
        body: _buildBody(context),
      );

  void _home(BuildContext context) => context.goApp('/home');

  Widget _buildBody(BuildContext context) {
    final side = context.isSide;
    final size = side ? 28.0 : (context.isPhone ? 30.0 : 36.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const ScoreRing.done(),
        SizedBox(height: side ? kS6 : 28),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: size * 20),
          child: ScreenTitle(
            'Entrevista enviada',
            style: Theme.of(context).textTheme.headlineLarge!.copyWith(fontSize: size, letterSpacing: size * -.015),
          ),
        ),
        SizedBox(height: side ? kS6 : kS12),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: (side ? 44 : 34) * 16),
          child: Text(
            inDemo
                ? 'Aquest enviament és simulat: no s’ha gravat ni pujat res. En una sessió real, els resultats '
                    'estarien disponibles en pocs minuts i els rebries per correu electrònic.'
                : 'El teu vídeo s’ha enviat correctament. Els resultats estaran disponibles en pocs minuts i els '
                    'rebràs per correu electrònic.',
            textAlign: TextAlign.center,
            style: appText(16, 500, height: 1.55, color: context.colors.textSecondary),
          ),
        ),
        SizedBox(height: side ? kS16 : kS32),
        _buildActions(context),
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    final actions = inDemo
        ? [
            AppButton('Obre un informe d’exemple', onPressed: () => context.goApp('/results/$sessionId')),
            AppButton('Torna a l’inici', kind: AppButtonKind.text, onPressed: () => _home(context)),
          ]
        : [
            AppButton('Torna a l’inici', onPressed: () => _home(context)),
            AppButton(
              'Mostra els informes',
              kind: AppButtonKind.text,
              onPressed: () => context.goApp('/profile?tab=informes'),
            ),
          ];
    // On a phone each button takes the whole width.
    if (context.isPhone) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [actions[0], const SizedBox(height: kS12), actions[1]],
      );
    }
    return Wrap(alignment: WrapAlignment.center, spacing: kS12, runSpacing: kS12, children: actions);
  }
}
