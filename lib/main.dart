import 'dart:async';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:go_router/go_router.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/interview_screen.dart';
import 'screens/results_screen.dart';
import 'screens/landing_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/faq_screen.dart';
import 'screens/privacy_policy_screen.dart';
import 'screens/report_sent_screen.dart';
import 'services/api_service.dart';
import 'services/web_bridge.dart';
import 'theme/app_theme.dart';
import 'theme/motion.dart';
import 'theme/theme_notifier.dart';
import 'widgets/app_toast.dart';

Future<void> main() async {
  watchInput(); // before Flutter's own listeners, so that a Tab counts before it moves the focus
  WidgetsFlutterBinding.ensureInitialized();
  // The web engine builds the accessibility tree only when asked.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  // Before anything asks the API.
  ApiService.demo = _isDemo(Uri.tryParse(Uri.base.fragment)?.path ?? '');
  // Before the first frame, so that nothing flashes.
  await Future.wait([_themeNotifier.load(), _motionNotifier.load()]);
  runApp(const EntrevistatApp());
}

// Set the literal to true to skip login (debug builds only; no API needed for UI review)
const bool kDevBypassLogin = kDebugMode && false;

/// Global theme notifier — accessible via [EntrevistatApp.themeNotifier].
final _themeNotifier = ThemeNotifier();
final _motionNotifier = MotionNotifier();
bool _hasBuiltPage = false;

const _demoDeletedKey = 'demoDeleted';

bool _hasDemoExitNotice(Uri uri) => uri.queryParameters[_demoDeletedKey] == '1';

CustomTransitionPage<void> _fadePage(BuildContext context, GoRouterState state, Widget child) {
  _hasBuiltPage = true;
  final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 300);
  final canShowExitNotice = state.uri.path == '/landing' || state.uri.path == '/home';
  return CustomTransitionPage<void>(
    // The path without the query: a tab change keeps the screen, another report is a new one.
    key: ValueKey(state.uri.path),
    child: canShowExitNotice ? _DemoExitNotice(pending: _hasDemoExitNotice(state.uri), child: child) : child,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.ease),
        child: child,
      );
    },
  );
}

/// A fixed notice that survives the move out of the demo without storing anything in the browser.
class _DemoExitNotice extends StatefulWidget {
  const _DemoExitNotice({required this.pending, required this.child});

  final bool pending;
  final Widget child;

  @override
  State<_DemoExitNotice> createState() => _DemoExitNoticeState();
}

class _DemoExitNoticeState extends State<_DemoExitNotice> {
  @override
  void initState() {
    super.initState();
    if (widget.pending) _showAfterBuild();
  }

  @override
  void didUpdateWidget(_DemoExitNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pending && !oldWidget.pending) _showAfterBuild();
  }

  void _showAfterBuild() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.pending || ModalRoute.of(context)?.isCurrent != true) return;
      final uri = GoRouterState.of(context).uri;
      final query = Map.of(uri.queryParametersAll)..remove(_demoDeletedKey);
      final clean = Uri(path: uri.path, queryParameters: query.isEmpty ? null : query);
      showToast(context, 'Demo: no hi havia cap compte per eliminar');
      Router.neglect(context, () => context.go(clean.toString()));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<bool>? _question;

/// Asks once, also when the back button is pressed again while the question is open.
Future<bool> _mayLeaveInterview() => _question ??=
    (InterviewScreen.confirmExit?.call() ?? Future.value(true)).whenComplete(() => _question = null);

/// The screens that exist twice, for accounts and for the demo.
List<GoRoute> _appRoutes(String prefix) => [
  GoRoute(path: '$prefix/faq', pageBuilder: (context, state) => _fadePage(context, state, const FaqScreen())),
  GoRoute(path: '$prefix/privacy', pageBuilder: (context, state) => _fadePage(context, state, const PrivacyPolicyScreen())),
  GoRoute(
    path: '$prefix/home',
    pageBuilder: (context, state) => _fadePage(context, state, HomeScreen(waitForTutorial: _hasBuiltPage)),
  ),
  GoRoute(
    path: '$prefix/interview/:categoryId',
    onExit: (_, __) => _mayLeaveInterview(),
    pageBuilder: (context, state) => _fadePage(context, state, InterviewScreen(
      categoryId: state.pathParameters['categoryId']!,
      categoryName: state.uri.queryParameters['name'],
    )),
  ),
  GoRoute(
    path: '$prefix/results/:sessionId',
    pageBuilder: (context, state) => _fadePage(context, state, ResultsScreen(sessionId: state.pathParameters['sessionId']!)),
  ),
  GoRoute(
    path: '$prefix/report-sent/:sessionId',
    pageBuilder: (context, state) => _fadePage(context, state, ReportSentScreen(sessionId: state.pathParameters['sessionId']!)),
  ),
  GoRoute(path: '$prefix/profile', pageBuilder: (context, state) => _fadePage(context, state, const ProfileScreen())),
  GoRoute(path: '$prefix/profile/edit', pageBuilder: (context, state) => _fadePage(context, state, const EditProfileScreen())),
];

bool _isDemo(String path) => path == '/demo' || path.startsWith('/demo/');

/// The document is about to go; nothing may be opened in it any more.
bool _reloading = false;

/// The demo and the real app never share a page: whatever still runs, waits or is cached ends with the document.
Future<String?> _cross(String address) async {
  // The current address as an answer: the page stays, and the browser's address bar goes back to it.
  if (!await _mayLeaveInterview()) return _router.routerDelegate.currentConfiguration.uri.toString();
  _reloading = true;
  reloadAt(address);
  return Completer<String?>().future; // never: the old page stays as it is until the new one replaces it
}

final _router = GoRouter(
  initialLocation: '/landing',
  debugLogDiagnostics: kDebugMode,
  // An unknown address stays in its mode, so that "back" does not lead to it again and again.
  onException: (_, __, router) => router.go(ApiService.demo ? '/demo/home' : '/landing'),
  refreshListenable: ApiService.authNotifier,
  redirect: (context, state) async {
    final path = state.uri.path;

    if (_reloading) {
      reloadAt(state.uri.removeFragment().toString()); // a second "back" has cancelled the first reload
      return Completer<String?>().future;
    }
    // Without the fragment: `/demo#x` would reload for ever.
    if (_isDemo(path) != ApiService.demo) return _cross(state.uri.removeFragment().toString());
    if (ApiService.demo) return path == '/demo' ? '/demo/home' : null;

    if (kDevBypassLogin) {
      if (path == '/') return '/landing';
      return null;
    }

    const publicPaths = {'/landing', '/login', '/faq', '/privacy'};
    final isPublic = publicPaths.contains(path);
    final loggedIn = await ApiService.isLoggedIn();

    // Not logged in trying to access a protected route → redirect to landing
    if (!loggedIn && !isPublic) return '/landing';

    // Logged in visiting login/landing → redirect to home
    if (loggedIn && (path == '/login' || path == '/landing' || path == '/')) {
      if (path == '/landing' && _hasDemoExitNotice(state.uri)) return '/home?$_demoDeletedKey=1';
      return '/home';
    }

    // Root path without login
    if (path == '/' && !loggedIn) return '/landing';

    return null;
  },
  routes: [
    GoRoute(path: '/landing', pageBuilder: (context, state) => _fadePage(context, state, const LandingScreen())),
    GoRoute(
      path: '/login',
      pageBuilder: (context, state) {
        final mode = state.uri.queryParameters['mode'];
        return _fadePage(context, state, LoginScreen(initialSignUp: mode == 'register'));
      },
    ),
    ..._appRoutes(''),
    ..._appRoutes('/demo'),
  ],
);

/// Smooth scrolling on all platforms (no clamping edge effect).
class _SmoothScrollBehavior extends ScrollBehavior {
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}

class EntrevistatApp extends StatelessWidget {
  const EntrevistatApp({super.key});

  /// Provides access to the global theme notifier.
  static ThemeNotifier get themeNotifier => _themeNotifier;

  /// The "stop the movement" switch.
  static MotionNotifier get motionNotifier => _motionNotifier;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_themeNotifier, _motionNotifier]),
      builder: (context, _) {
        return MaterialApp.router(
          title: 'Entrevista’t',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _themeNotifier.mode,
          scrollBehavior: _SmoothScrollBehavior(),
          routerConfig: _router,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              // Flutter for the web does not read the system's reduced-motion setting by itself.
              data: media.copyWith(disableAnimations: media.disableAnimations || prefersReducedMotion),
              child: MotionScope(notifier: _motionNotifier, child: child!),
            );
          },
        );
      },
    );
  }
}
