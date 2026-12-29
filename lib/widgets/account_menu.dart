import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../services/api_service.dart';
import '../services/nav.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/breakpoints.dart';
import 'app_button.dart';
import 'app_icons.dart';
import 'app_shell.dart' show headerInset;

/// The account button of the header and its menu.
class AccountMenu extends StatefulWidget {
  /// The demo has no session to end. Null asks where the app is.
  final bool? demo;

  const AccountMenu({super.key, this.demo});

  @override
  State<AccountMenu> createState() => _AccountMenuState();
}

class _AccountMenuState extends State<AccountMenu> with SingleTickerProviderStateMixin {
  static const _width = 216.0;

  final _menu = MenuController();
  final _button = FocusNode();
  late final _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));

  @override
  void dispose() {
    _button.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final headerHeight = context.isSide ? 48.0 : (context.isPhone ? 56.0 : 60.0);
    return AnimatedBuilder(
      animation: _fade,
      builder: (context, _) {
        final shown = Curves.ease.transform(_fade.value);
        return MenuAnchor(
          controller: _menu,
          childFocusNode: _button,
          // 58 from the top of the screen and 16 from its right edge.
          alignmentOffset: Offset(headerInset(context) - kS16 - _width, 58 - (headerHeight + kTapTarget) / 2),
          // Flutter opens a menu at once, so the fade is made here, for the panel and what is in it.
          style: MenuStyle(
            alignment: AlignmentDirectional.bottomEnd,
            // The desktop's compact density would narrow the padding.
            visualDensity: VisualDensity.standard,
            backgroundColor: WidgetStatePropertyAll(c.bgElevated.withValues(alpha: shown)),
            shadowColor: WidgetStatePropertyAll(c.shadowRaised.withValues(alpha: c.shadowRaised.a * shown)),
            shape: WidgetStatePropertyAll(RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadiusLg),
              side: BorderSide(color: c.borderSubtle.withValues(alpha: shown)),
            )),
          ),
          onOpen: () => _fade.forward(from: MediaQuery.disableAnimationsOf(this.context) ? 1 : 0),
          onClose: () => _fade.value = 0,
          menuChildren: [Opacity(opacity: shown, alwaysIncludeSemantics: true, child: _tabLeaves(_buildEntries(context)))],
          child: _tabLeaves(AppIconButton(
            AppIcons.user,
            label: 'El teu compte',
            tinted: true,
            focusNode: _button,
            onPressed: () => _menu.isOpen ? _menu.close() : _menu.open(),
          )),
        );
      },
    );
  }

  /// Tab closes the open menu and goes on from the button. Without this it reaches the page behind the menu, which
  /// stays open and no longer hears Escape.
  Widget _tabLeaves(Widget child) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: (_, event) {
          if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.tab || !_menu.isOpen) {
            return KeyEventResult.ignored;
          }
          _menu.close();
          _button.requestFocus();
          HardwareKeyboard.instance.isShiftPressed ? _button.previousFocus() : _button.nextFocus();
          return KeyEventResult.handled;
        },
        child: child,
      );

  Widget _buildEntries(BuildContext context) {
    final demo = widget.demo ?? inDemo;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'El teu compte',
      // The panel adds 6 on each side.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: _width - 2 * kS6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildEntry(AppIcons.user, 'Perfil', () => this.context.goApp('/profile')),
            _buildEntry(AppIcons.design, 'Edita el perfil', () => this.context.goApp('/profile/edit')),
            _buildEntry(AppIcons.help, 'Preguntes freqüents', _openFaq),
            const Divider(height: 13),
            _buildEntry(AppIcons.out, demo ? 'Surt de la demo' : 'Tanca la sessió', () => _leave(demo)),
          ],
        ),
      ),
    );
  }

  Widget _buildEntry(AppIcons icon, String label, VoidCallback onPressed) => MergeSemantics(
        // Flutter gives a menu entry no role on the web.
        child: Semantics(
          button: true,
          child: MenuItemButton(
            // Taking the focus under the mouse would draw the focus line.
            requestFocusOnHover: false,
            leadingIcon: AppIcon(icon, color: context.colors.textSecondary),
            onPressed: onPressed,
            child: Text(label),
          ),
        ),
      );

  /// From the profile the address says which tab to return to.
  void _openFaq() {
    final uri = GoRouterState.of(context).uri;
    if (!uri.path.endsWith('/profile')) return context.goApp('/faq');
    final tab = uri.queryParameters['tab'];
    context.goApp('/faq?from=${tab == 'informes' || tab == 'preferencies' ? tab : 'evolucio'}');
  }

  Future<void> _leave(bool demo) async {
    final router = GoRouter.of(context);
    if (!demo) await ApiService.logout();
    router.go('/landing');
  }
}
