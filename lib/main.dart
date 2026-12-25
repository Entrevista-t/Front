import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Before the first frame, so that nothing flashes.
  await Future.wait([_themeNotifier.load(), _motionNotifier.load()]);
  runApp(const EntrevistatApp());
}

// Set the literal to true to skip login (debug builds only; no API needed for UI review)
const bool kDevBypassLogin = kDebugMode && false;

/// Global theme notifier — accessible via [EntrevistatApp.themeNotifier].
final _themeNotifier = ThemeNotifier();
final _motionNotifier = MotionNotifier();

CustomTransitionPage<void> _fadePage(BuildContext context, GoRouterState state, Widget child) {
  final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 300);
  return CustomTransitionPage<void>(
    // The path without the query: a tab change keeps the screen, another report is a new one.
    key: ValueKey(state.uri.path),
    child: child,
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

final _router = GoRouter(
  initialLocation: '/landing',
  debugLogDiagnostics: true,
  refreshListenable: ApiService.authNotifier,
  redirect: (context, state) async {
    final path = state.uri.path;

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
      return '/home';
    }

    // Root path without login
    if (path == '/' && !loggedIn) return '/landing';

    return null;
  },
  routes: [
    GoRoute(path: '/landing', pageBuilder: (context, state) => _fadePage(context, state, const LandingScreen())),
    GoRoute(path: '/faq', pageBuilder: (context, state) => _fadePage(context, state, const FaqScreen())),
    GoRoute(path: '/privacy', pageBuilder: (context, state) => _fadePage(context, state, const PrivacyPolicyScreen())),
    GoRoute(
      path: '/login',
      pageBuilder: (context, state) {
        final mode = state.uri.queryParameters['mode'];
        return _fadePage(context, state, LoginScreen(initialSignUp: mode == 'register'));
      },
    ),
    GoRoute(path: '/home', pageBuilder: (context, state) => _fadePage(context, state, const HomeScreen())),
    GoRoute(
      path: '/interview/:categoryId',
      pageBuilder: (context, state) => _fadePage(context, state, InterviewScreen(
        categoryId: state.pathParameters['categoryId']!,
        categoryName: state.uri.queryParameters['name'],
      )),
    ),
    GoRoute(
      path: '/results/:sessionId',
      pageBuilder: (context, state) => _fadePage(context, state, ResultsScreen(sessionId: state.pathParameters['sessionId']!)),
    ),
    GoRoute(
      path: '/report-sent/:sessionId',
      pageBuilder: (context, state) => _fadePage(context, state, ReportSentScreen(sessionId: state.pathParameters['sessionId']!)),
    ),
    GoRoute(path: '/profile', pageBuilder: (context, state) => _fadePage(context, state, const ProfileScreen())),
    GoRoute(path: '/profile/edit', pageBuilder: (context, state) => _fadePage(context, state, const EditProfileScreen())),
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
          title: "Entrevista't",
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _themeNotifier.mode,
          scrollBehavior: _SmoothScrollBehavior(),
          routerConfig: _router,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            final isNarrow = media.size.width < 600;
            return MediaQuery(
              // Flutter for the web does not read the system's reduced-motion setting by itself.
              data: media.copyWith(disableAnimations: media.disableAnimations || prefersReducedMotion),
              child: MotionScope(
                notifier: _motionNotifier,
                child: Stack(
                  children: [
                    child!,
                    if (!isNarrow)
                      Positioned(
                        right: 16,
                        bottom: 16,
                        child: _ThemeToggleBubble(),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Floating bubble for toggling between light and dark mode.
class _ThemeToggleBubble extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _themeNotifier.toggle(),
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Theme.of(context).colorScheme.surface,
            border: Border.all(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            size: 18,
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}
