import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../services/web_bridge.dart';

/// The visitor's "stop the movement" switch. It stops the loops only; reduced motion, asked of the system, is
/// `MediaQueryData.disableAnimations`. It also tells its listeners when the system's wish changes.
class MotionNotifier extends ChangeNotifier {
  static const _key = 'motion_paused';

  MotionNotifier() {
    onReducedMotionChange(notifyListeners);
  }

  bool _paused = false;

  bool get paused => _paused;

  set paused(bool on) {
    if (on == _paused) return;
    _paused = on;
    notifyListeners();
    if (ApiService.demo) return; // a choice made in the demo ends with the page
    SharedPreferences.getInstance().then((prefs) => prefs.setBool(_key, on));
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _paused = prefs.getBool(_key) ?? false;
    notifyListeners();
  }
}

/// Hands the switch down to the widgets that loop.
class MotionScope extends InheritedNotifier<MotionNotifier> {
  const MotionScope({super.key, required MotionNotifier super.notifier, required super.child});

  /// Whether a loop may move here.
  static bool loopsOf(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final paused = context.dependOnInheritedWidgetOfExactType<MotionScope>()?.notifier?.paused ?? false;
    return !still && !paused;
  }
}

extension Loop on AnimationController {
  /// Runs or freezes a loop; it goes on from where it stood. A hidden widget's ticker is muted by `TickerMode`.
  void loop(bool on) {
    if (!on) {
      stop();
    } else if (!isAnimating) {
      repeat();
    }
  }
}
