import 'dart:io';

import 'package:app/main.dart';
import 'package:app/theme/app_colors.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/theme/motion.dart';
import 'package:app/widgets/account_menu.dart';
import 'package:app/widgets/app_button.dart';
import 'package:app/widgets/app_icons.dart';
import 'package:app/widgets/app_pressable.dart';
import 'package:app/widgets/app_shell.dart';
import 'package:app/widgets/message_view.dart';
import 'package:app/widgets/screen_title.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sizes = [Size(1440, 900), Size(1366, 650), Size(768, 1024), Size(390, 844), Size(360, 740), Size(844, 390)];

bool _phone(Size size) => size.width <= 700;
bool _side(Size size) => size.height <= 500 && size.width >= 480;
double _header(Size size) => _side(size) ? 48 : (_phone(size) ? 56 : 60);

Widget _page({bool demo = true, Widget? body}) => AppShell(
      title: 'Informe',
      leading: AppIconButton(AppIcons.back, label: 'Torna al perfil', onPressed: () {}),
      trailing: [AccountMenu(demo: demo)],
      footer: demo ? const DemoFooter() : null,
      body: body ??
          MessageView(
            icon: AppIcons.warn,
            alert: true,
            title: 'No s’han pogut carregar els resultats',
            body: 'S’ha esgotat el temps d’espera i l’anàlisi encara s’està processant.',
            actions: [
              AppButton('Torna-ho a provar', onPressed: () {}),
              AppButton('Torna al perfil', kind: AppButtonKind.text, onPressed: () {}),
            ],
          ),
    );

late GoRouter _router;

String get _address => _router.routerDelegate.currentConfiguration.uri.toString();

Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(1440, 900),
  String at = '/results/1',
  Widget Function()? page,
  Brightness brightness = Brightness.light,
  bool still = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _router = GoRouter(
    initialLocation: at,
    routes: [
      for (final path in ['/results/1', '/home', '/landing', '/profile', '/profile/edit', '/faq'])
        GoRoute(path: path, builder: (_, __) => page?.call() ?? _page()),
    ],
  );
  await tester.pumpWidget(ListenableBuilder(
    listenable: EntrevistatApp.themeNotifier,
    builder: (_, __) => MaterialApp.router(
      theme: brightness == Brightness.light ? AppTheme.light() : AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: EntrevistatApp.themeNotifier.mode,
      routerConfig: _router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still),
        child: MotionScope(notifier: EntrevistatApp.motionNotifier, child: child!),
      ),
    ),
  ));
  await tester.pump();
}

/// The background loops, so pumpAndSettle would not return.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Finder _named(String label) => find.byWidgetPredicate((w) => w is AppIconButton && w.label == label);

Finder _entry(String label) => find.widgetWithText(MenuItemButton, label);

Material _entryBox(WidgetTester tester, String label) =>
    tester.widget<Material>(find.descendant(of: _entry(label), matching: find.byType(Material)).first);

double _shown(WidgetTester tester) =>
    tester.widget<Opacity>(find.ancestor(of: _entry('Perfil'), matching: find.byType(Opacity)).first).opacity;

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(_named('El teu compte'));
  await _settle(tester);
}

void main() {
  // The test font is one em wide per character, which would overflow where the real fonts fit.
  setUpAll(() async {
    for (final (family, file) in [
      ('Satoshi', 'Satoshi/Satoshi-Variable.ttf'),
      ('Gambetta', 'Gambetta/Gambetta-Variable.ttf'),
    ]) {
      final bytes = File('assets/fonts/$file').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
  });
  tearDown(() {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
    EntrevistatApp.themeNotifier.setMode(ThemeMode.light);
    EntrevistatApp.motionNotifier.paused = false;
  });

  for (final size in _sizes) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('$name: the frame fits, and the menu opens with Enter and closes with Escape', (tester) async {
      await _open(tester, size: size);
      expect(tester.takeException(), isNull);
      expect(tester.getTopLeft(find.byType(Scrollbar)).dy, _header(size));
      expect(size.height - tester.getBottomLeft(find.byType(Scrollbar)).dy, greaterThanOrEqualTo(_side(size) ? 44 : 56));

      // Bottom right on wide screens, in the header on phones.
      final theme = tester.getRect(_named('Canvia entre tema clar i fosc'));
      if (_phone(size)) {
        expect(theme.center.dy, _header(size) / 2);
      } else {
        expect(theme.bottomRight, Offset(size.width - 16, size.height - (_side(size) ? 0 : 6)));
      }

      Focus.of(tester.element(find.descendant(of: _named('El teu compte'), matching: find.byType(AppIcon))))
          .requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _settle(tester);
      expect(_entry('Perfil'), findsOneWidget);
      final menu = tester.getRect(find.ancestor(of: _entry('Perfil'), matching: find.byType(Material)).first);
      expect(menu.top, 58);
      expect(menu.right, size.width - 16);
      expect(menu.width, 216);
      expect(tester.getSize(_entry('Perfil')).height, 44);
      expect(tester.takeException(), isNull);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(tester);
      expect(_entry('Perfil'), findsNothing);
      // The focus is back on the button, so Enter opens the menu again.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _settle(tester);
      expect(_entry('Perfil'), findsOneWidget);
    }, variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.linux}));
  }

  for (final (name, entries, shift, next) in [
    ('Tab on the button', 0, false, 'Torna-ho a provar'),
    ('Tab on an entry', 1, false, 'Torna-ho a provar'),
    ('Shift+Tab on an entry', 2, true, 'Entrevista’t, inici'),
  ]) {
    testWidgets('$name closes the menu and goes on from the button', (tester) async {
      await _open(tester);
      Focus.of(tester.element(find.descendant(of: _named('El teu compte'), matching: find.byType(AppIcon))))
          .requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _settle(tester);
      for (var i = 0; i < entries; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await _settle(tester);
      }
      if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await _settle(tester);
      expect(_entry('Perfil'), findsNothing);
      expect(primaryFocus!.context!.findAncestorWidgetOfExactType<AppPressable>()!.label ??
          primaryFocus!.context!.findAncestorWidgetOfExactType<AppButton>()!.label, next);
    });
  }

  testWidgets('only the body scrolls', (tester) async {
    await _open(tester, page: () => _page(body: const SizedBox(height: 2000, width: 100, child: Placeholder())));
    final brand = tester.getTopLeft(find.byType(AppBrand));
    final notice = tester.getTopLeft(find.byType(DemoFooter));
    await tester.dragFrom(const Offset(720, 500), const Offset(0, -500));
    await _settle(tester);
    expect(tester.getTopLeft(find.byType(Placeholder)).dy, lessThan(0));
    expect(tester.getTopLeft(find.byType(AppBrand)), brand);
    expect(tester.getTopLeft(find.byType(DemoFooter)), notice);
  });

  testWidgets('a top-aligned page starts at a fixed height', (tester) async {
    Widget page() => const AppShell(title: 'FAQ', topAligned: true, body: SizedBox(key: Key('b'), height: 10));
    await _open(tester, page: page);
    expect(tester.getTopLeft(find.byKey(const Key('b'))).dy, 60 + (900 - 116) * .09);
    await _open(tester, size: const Size(844, 390), page: page);
    expect(tester.getTopLeft(find.byKey(const Key('b'))).dy, 48 + 4);
  });

  testWidgets('without a leading widget the phone’s theme button stands on the left', (tester) async {
    await _open(tester, size: const Size(390, 844), page: () => const AppShell(title: 'Inici', trailing: [AccountMenu()], body: Text('x')));
    expect(tester.getTopLeft(_named('Canvia entre tema clar i fosc')).dx, 10);
  });

  testWidgets('a click on the empty background changes nothing', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    const empty = [Offset(100, 500), Offset(720, 830)];
    // On the web a tap action that merged into a page-wide node answers clicks there, past the pointer events.
    for (final node in find.semantics.byAction(SemanticsAction.tap).evaluate()) {
      var rect = node.rect;
      for (SemanticsNode? at = node; at != null; at = at.parent) {
        if (at.transform != null) rect = MatrixUtils.transformRect(at.transform!, rect);
      }
      for (final point in empty) {
        expect(rect.contains(point), isFalse, reason: '$node');
      }
    }
    for (final point in empty) {
      await tester.tapAt(point);
    }
    await _settle(tester);
    expect(EntrevistatApp.themeNotifier.mode, ThemeMode.light);
    expect(_entry('Perfil'), findsNothing);
    expect(_address, '/results/1');
    semantics.dispose();
  });

  testWidgets('the theme button changes the theme', (tester) async {
    await _open(tester);
    await tester.tap(_named('Canvia entre tema clar i fosc'));
    expect(EntrevistatApp.themeNotifier.mode, ThemeMode.dark);
  });

  for (final brightness in Brightness.values) {
    final colors = brightness == Brightness.light ? AppColors.light : AppColors.dark;

    testWidgets('${brightness.name}: a menu entry has weight 500, a fill under the mouse, a line from the keyboard',
        (tester) async {
      EntrevistatApp.themeNotifier.setMode(brightness == Brightness.light ? ThemeMode.light : ThemeMode.dark);
      await _open(tester, brightness: brightness);
      await _openMenu(tester);

      final style = DefaultTextStyle.of(tester.element(find.text('Perfil'))).style;
      expect(style.fontWeight, FontWeight.w500);
      expect(style.fontVariations, contains(const FontVariation('wght', 500)));
      expect(_entryBox(tester, 'Perfil').color, Colors.transparent);
      final overlay = Theme.of(tester.element(find.text('Perfil'))).menuButtonTheme.style!.overlayColor!;
      for (final state in [WidgetState.focused, WidgetState.hovered, WidgetState.pressed]) {
        expect(overlay.resolve({state}), Colors.transparent);
      }

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(_entry('Perfil')));
      await _settle(tester);
      expect(_entryBox(tester, 'Perfil').color, colors.bgSurface);
      expect((_entryBox(tester, 'Perfil').shape! as RoundedRectangleBorder).side, BorderSide.none);

      await mouse.moveTo(Offset.zero);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await _settle(tester);
      final side = (_entryBox(tester, 'Perfil').shape! as RoundedRectangleBorder).side;
      expect((side.color, side.width), (colors.accent, 2.0));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await _settle(tester);
      expect((_entryBox(tester, 'Edita el perfil').shape! as RoundedRectangleBorder).side.color, colors.accent);
    });
  }

  testWidgets('the menu fades in', (tester) async {
    await _open(tester);
    await tester.tap(_named('El teu compte'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    expect(_shown(tester), inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_shown(tester), 1);
  });

  testWidgets('with reduced motion the menu is there at once', (tester) async {
    await _open(tester, still: true);
    await tester.tap(_named('El teu compte'));
    await tester.pump();
    expect(_shown(tester), 1);
  });

  for (final (label, address) in [('Perfil', '/profile'), ('Edita el perfil', '/profile/edit')]) {
    testWidgets('the menu goes to $address', (tester) async {
      await _open(tester);
      await _openMenu(tester);
      await tester.tap(_entry(label));
      await _settle(tester);
      expect(_address, address);
    });
  }

  for (final (from, to) in [
    ('/results/1', '/faq'),
    ('/profile/edit', '/faq'),
    ('/profile', '/faq?from=evolucio'),
    ('/profile?tab=informes', '/faq?from=informes'),
    ('/profile?tab=preferencies', '/faq?from=preferencies'),
    ('/profile?tab=res', '/faq?from=evolucio'),
  ]) {
    testWidgets('the FAQ entry from $from leads to $to', (tester) async {
      await _open(tester, at: from);
      await _openMenu(tester);
      await tester.tap(_entry('Preguntes freqüents'));
      await _settle(tester);
      expect(_address, to);
    });
  }

  for (final demo in [true, false]) {
    final label = demo ? 'Surt de la demo' : 'Tanca la sessió';

    testWidgets('$label leads to the landing page${demo ? ' and keeps the session' : ''}', (tester) async {
      SharedPreferences.setMockInitialValues({'auth_token': 'x'});
      await _open(tester, page: () => _page(demo: demo));
      await _openMenu(tester);
      await tester.tap(_entry(label));
      await _settle(tester);
      expect(_address, '/landing');
      expect((await SharedPreferences.getInstance()).getString('auth_token'), demo ? 'x' : null);
    });
  }

  testWidgets('the demo notice has its way out', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    expect(find.text('Mode demo: dades de mostra, no es crida cap servei extern.'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Surt de la demo'));
    await _settle(tester);
    expect(_address, '/landing');
    semantics.dispose();
  });

  testWidgets('the name leads home, and the tab is named after the screen', (tester) async {
    final titles = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setApplicationSwitcherDescription') {
        titles.add((call.arguments as Map)['label'] as String);
      }
      return null;
    });
    await _open(tester);
    expect(titles.last, 'Informe | Entrevista’t');
    await tester.tap(find.byType(AppBrand));
    await _settle(tester);
    expect(_address, '/home');
  });

  testWidgets('a new screen has the focus on its title, and Tab goes on from there', (tester) async {
    bool onTitle() => primaryFocus!.context!.findAncestorWidgetOfExactType<ScreenTitle>() != null;
    await _open(tester);
    expect(onTitle(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump(const Duration(milliseconds: 500));
    expect(primaryFocus!.context!.findAncestorWidgetOfExactType<AppButton>()?.label, 'Torna-ho a provar');
    _router.go('/home');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(onTitle(), isTrue);
  });

  testWidgets('a message page stacks its buttons on a phone and reads its title out', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, size: const Size(390, 844));
    final buttons = find.byType(AppButton);
    expect(tester.getSize(buttons.first).width, 350);
    expect(tester.getTopLeft(buttons.last).dy, greaterThan(tester.getBottomLeft(buttons.first).dy));
    expect(
      tester.getSemantics(find.text('No s’han pogut carregar els resultats')),
      matchesSemantics(label: 'No s’han pogut carregar els resultats', isHeader: true, isLiveRegion: true, isFocusable: true, isFocused: true, hasFocusAction: true),
    );
    expect(tester.widget<AppIcon>(find.byWidgetPredicate((w) => w is AppIcon && w.icon == AppIcons.warn)).color,
        AppColors.light.low);

    await _open(tester);
    expect(tester.getTopLeft(buttons.first).dy, lessThan(tester.getBottomLeft(buttons.last).dy));
    expect(tester.getTopLeft(buttons.last).dx, greaterThan(tester.getTopRight(buttons.first).dx));
    semantics.dispose();
  });

  testWidgets('the first page has no header, and a button that stops the movement', (tester) async {
    Widget page() => const AppShell(title: 'Portada', landing: true, body: Text('x'));
    await _open(tester, page: page);
    expect(find.byType(AppBrand), findsNothing);
    await tester.tap(_named('Atura el moviment'));
    expect(EntrevistatApp.motionNotifier.paused, isTrue);

    await _open(tester, size: const Size(390, 844), page: page);
    expect(tester.getTopRight(_named('Canvia entre tema clar i fosc')), const Offset(378, 8));

    await _open(tester, page: page, still: true);
    expect(_named('Atura el moviment'), findsNothing);
  });
}
