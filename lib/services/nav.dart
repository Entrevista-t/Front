import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'api_service.dart';

/// Whether the screen is in the demo.
bool get inDemo => ApiService.demo;

extension AppNavigation on BuildContext {
  /// Goes to a screen of the app: in the demo, to the demo's screen of the same name.
  void goApp(String location) => go(inDemo ? '/demo$location' : location);
}
