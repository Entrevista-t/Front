import 'dart:math' show max, min;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../main.dart';
import '../services/nav.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import 'app_button.dart';
import 'app_icons.dart';
import 'app_pressable.dart';
import 'balanced_text.dart';
import 'dot_grid_background.dart';

/// The frame of every screen: background, header, the body that alone scrolls, footer and the corner buttons.
class AppShell extends StatefulWidget {
  /// The screen's name, for the title of the tab.
  final String title;
  final Widget body;

  /// Left and right of the header. On a phone the shell adds the theme button itself.
  final Widget? leading;
  final List<Widget> trailing;

  /// Middle of the header; the name of the site, leading home, when null.
  final Widget? center;

  /// What stands in the footer. Null shows the demo's notice in the demo and no footer otherwise.
  final Widget? footer;

  /// Anchored at the top, so that nothing above moves when the content changes its height.
  final bool topAligned;

  /// Replaces the space around the body.
  final EdgeInsets? padding;

  /// The first page: no header, the "stop the movement" button, and both buttons at the top on a phone.
  final bool landing;

  const AppShell({
    super.key,
    required this.title,
    required this.body,
    this.leading,
    this.trailing = const [],
    this.center,
    this.footer,
    this.topAligned = false,
    this.padding,
    this.landing = false,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final footer = widget.footer ?? (inDemo ? const DemoFooter() : null);
    final phone = context.isPhone;
    return Scaffold(
      body: DotGridBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  if (!widget.landing) _buildHeader(context),
                  Expanded(child: _buildBody(context)),
                  if (footer != null) _buildFooter(context, footer),
                ],
              ),
              if (widget.landing && phone)
                Positioned(top: kS8, right: kS12, child: _buildCorner(context))
              else if (!phone)
                Positioned(right: kS16, bottom: context.isSide ? 0 : kS6, child: _buildCorner(context)),
              // A screen that is on its way out still rebuilds, and must not take the name of the tab back.
              if (ModalRoute.of(context)?.isCurrent ?? true)
                Title(
                  title: '${widget.title} | Entrevista’t',
                  color: Theme.of(context).colorScheme.primary,
                  child: const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final phone = context.isPhone;
    // On a phone the theme button is in the header: on the left where nothing else stands there.
    final themeLeft = phone && widget.leading == null && widget.trailing.isNotEmpty;
    return SizedBox(
      height: context.isSide ? 48 : (phone ? 56 : 60),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: headerInset(context)),
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: themeLeft ? const ThemeButton() : widget.leading,
              ),
            ),
            widget.center ?? const AppBrand(),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (final (i, item) in [if (phone && !themeLeft) const ThemeButton(), ...widget.trailing].indexed) ...[
                    if (i > 0) const SizedBox(width: kS4),
                    item,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final phone = context.isPhone;
    final side = context.isSide;
    final sides = phone ? kS20 : kS24;
    var (top, bottom) = side ? (kS4, 10.0) : (phone ? (kS12, kS20) : (kS16, kS24));
    if (widget.landing) {
      top = bottom = side ? kS6 : kS24;
      if (context.isTiny) top = 52;
    }
    if (widget.topAligned && !side) {
      top = phone ? min(kS24, screen.height * .026) : max(kS16, (screen.height - 116) * .09);
    }
    return ScrollConfiguration(
      // The thin bar below replaces the one the desktop adds.
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: Scrollbar(
        controller: _scroll,
        thickness: 6,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            controller: _scroll,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight, minWidth: constraints.maxWidth),
              child: Padding(
                padding: widget.padding ?? EdgeInsets.fromLTRB(sides, top, sides, bottom),
                child: DefaultTextStyle.merge(
                  textAlign: TextAlign.center,
                  child: Column(
                    mainAxisAlignment: widget.topAligned ? MainAxisAlignment.start : MainAxisAlignment.center,
                    children: [widget.body],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context, Widget footer) {
    final phone = context.isPhone;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: context.isSide ? 44 : 56),
      child: Padding(
        // The wide sides keep it clear of the corner buttons.
        padding: EdgeInsets.symmetric(horizontal: phone ? (widget.landing ? kS8 : 14) : 76),
        child: Center(
          heightFactor: 1,
          child: DefaultTextStyle.merge(
            style: appText(context.isTiny ? 12.5 : (phone ? (widget.landing ? 13.5 : 13) : 14), 500, color: context.colors.textSecondary),
            child: footer,
          ),
        ),
      ),
    );
  }

  Widget _buildCorner(BuildContext context) {
    final raised = !context.isPhone;
    final motion = EntrevistatApp.motionNotifier;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.landing && !MediaQuery.disableAnimationsOf(context)) ...[
          ListenableBuilder(
            listenable: motion,
            builder: (context, _) => AppIconButton(
              motion.paused ? AppIcons.play : AppIcons.pause,
              label: 'Atura el moviment',
              toggled: motion.paused,
              raised: raised,
              outlined: !raised,
              onPressed: () => motion.paused = !motion.paused,
            ),
          ),
          const SizedBox(width: kS8),
        ],
        ThemeButton(raised: raised, outlined: !raised),
      ],
    );
  }
}

/// The space at the sides of the header.
double headerInset(BuildContext context) => context.isTiny ? kS6 : (context.isPhone ? 10 : kS20);

/// Turns the dark theme on and off.
class ThemeButton extends StatelessWidget {
  final bool raised;
  final bool outlined;

  const ThemeButton({super.key, this.raised = false, this.outlined = false});

  @override
  Widget build(BuildContext context) => AppIconButton(
        Theme.of(context).brightness == Brightness.dark ? AppIcons.sun : AppIcons.theme,
        label: 'Canvia entre tema clar i fosc',
        raised: raised,
        outlined: outlined,
        onPressed: EntrevistatApp.themeNotifier.toggle,
      );
}

/// The name of the site, as a link.
class AppBrand extends StatelessWidget {
  /// Goes home when null.
  final VoidCallback? onPressed;

  const AppBrand({super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final size = context.isTiny ? 20.0 : 22.0;
    return AppPressable(
      onPressed: onPressed ?? () => context.goApp('/home'),
      label: 'Entrevista’t, inici',
      link: true,
      pressedScale: 1,
      radius: BorderRadius.circular(kRadiusMd),
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kTapTarget, minWidth: kTapTarget),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            'Entrevista’t',
            style: appText(size, 400, serif: true, height: 1, spacing: size * -.02, color: context.colors.textPrimary),
          ),
        ),
      ),
    );
  }
}

/// The footer of the demo: what it is, and the way out.
class DemoFooter extends StatelessWidget {
  const DemoFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = context.isTiny ? 12.5 : (context.isPhone ? 13.0 : 14.0);
    final gap = SizedBox(width: context.isPhone ? 10 : 14);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: c.mark)),
        gap,
        Flexible(
          child: BalancedText(
            'Mode demo: dades de mostra, no es crida cap servei extern.',
            textAlign: TextAlign.start,
            style: appText(size, 500, height: 1.3, color: c.textSecondary),
          ),
        ),
        gap,
        AppPressable(
          onPressed: () => context.go('/landing'),
          label: 'Surt de la demo',
          link: true,
          pressedScale: 1,
          radius: BorderRadius.circular(kRadiusSm),
          builder: (context, _) => ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kTapTarget, minWidth: kTapTarget),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                'Surt',
                style: appText(size, 600, color: c.textPrimary)
                    .copyWith(decoration: TextDecoration.underline, decorationColor: c.textPrimary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
