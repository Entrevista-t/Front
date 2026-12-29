import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Whether the screen is in the demo. There is no demo yet: this is the one place that will answer it.
bool get inDemo => false;

extension AppNavigation on BuildContext {
  /// Goes to a screen of the app. In the demo this will be the demo's screen of the same name.
  void goApp(String location) => go(location);
}
