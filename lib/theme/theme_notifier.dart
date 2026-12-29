import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';

/// Manages the current [ThemeMode] for the app.
///
/// Wrap the MaterialApp in a [ListenableBuilder] listening to this notifier
/// so that toggling the mode triggers a rebuild.
class ThemeNotifier extends ChangeNotifier {
  static const _key = 'theme_mode';

  ThemeMode _mode;

  ThemeNotifier([ThemeMode initial = ThemeMode.light]) : _mode = initial;

  ThemeMode get mode => _mode;

  bool get isDark => _mode == ThemeMode.dark;

  void toggle() => setMode(isDark ? ThemeMode.light : ThemeMode.dark);

  void setMode(ThemeMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    if (ApiService.demo) return; // a choice made in the demo ends with the page
    SharedPreferences.getInstance().then((prefs) => prefs.setString(_key, isDark ? 'dark' : 'light'));
  }

  /// Takes the saved choice; the light theme when there is none.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _mode = prefs.getString(_key) == 'dark' ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
}
