import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/api_service.dart';
import '../services/nav.dart';
import '../theme/app_spacing.dart';
import '../theme/breakpoints.dart';
import 'account_menu.dart';
import 'app_button.dart';
import 'app_icons.dart';
import 'app_shell.dart';
import 'footer_link.dart';
import 'screen_title.dart';

/// The profile tab the visitor came from, or null.
String? profileTabBefore(BuildContext context) {
  final from = GoRouter.maybeOf(context) == null ? null : GoRouterState.of(context).uri.queryParameters['from'];
  return from == 'evolucio' || from == 'informes' || from == 'preferencies' ? from : null;
}

/// The other help page, which keeps the way back to the profile.
void openHelp(BuildContext context, String path) {
  final from = profileTabBefore(context);
  context.goApp(from == null ? path : '$path?from=$from');
}

/// The frame of the FAQ and the privacy policy: signed out, in the demo and signed in.
class HelpShell extends StatefulWidget {
  final String title;
  final String heading;

  /// The other help page, in the footer of a visitor who is signed out.
  final String otherLabel;
  final String otherPath;
  final List<Widget> children;

  const HelpShell({
    super.key,
    required this.title,
    required this.heading,
    required this.otherLabel,
    required this.otherPath,
    required this.children,
  });

  @override
  State<HelpShell> createState() => _HelpShellState();
}

class _HelpShellState extends State<HelpShell> {
  bool _inApp = ApiService.demo;

  @override
  void initState() {
    super.initState();
    if (!_inApp) _checkAuth();
  }

  Future<void> _checkAuth() async {
    final signedIn = await ApiService.isLoggedIn();
    if (mounted && signedIn) setState(() => _inApp = true);
  }

  @override
  Widget build(BuildContext context) {
    final from = profileTabBefore(context);
    final titleSize = context.isPhone ? 30.0 : 36.0;
    return AppShell(
      title: widget.title,
      topAligned: true,
      leading: _inApp
          ? AppIconButton(
              AppIcons.back,
              label: from != null ? 'Torna al perfil' : 'Torna a l’inici',
              onPressed: () => context.goApp(from != null ? '/profile?tab=$from' : '/home'),
            )
          : Row(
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
            ),
      center: _inApp ? null : const SizedBox.shrink(),
      trailing: _inApp
          ? [const AccountMenu()]
          : [AppButton('Inicia sessió', kind: AppButtonKind.text, onPressed: () => context.go('/login'))],
      footer: _inApp ? null : FooterLink(widget.otherLabel, onPressed: () => openHelp(context, widget.otherPath)),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScreenTitle(
            widget.heading,
            style: Theme.of(context)
                .textTheme
                .headlineLarge!
                .copyWith(fontSize: titleSize, letterSpacing: titleSize * -.015),
          ),
          ...widget.children,
        ],
      ),
    );
  }
}
