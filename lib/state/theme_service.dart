import 'package:flutter/material.dart';

import '../services/local_prefs.dart';

/// Light or dark, chosen on this till and remembered. Light until the cashier
/// switches (dark suits dim counters).
class ThemeService extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode => _mode;

  void load() {
    _mode = LocalPrefs.darkTheme ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  /// The look the company opens in, used until the cashier switches it.
  void setCompanyDefault(ThemeMode? mode) {
    if (!LocalPrefs.darkThemeChosen && mode != null && mode != _mode) {
      _mode = mode;
      notifyListeners();
    }
  }

  void toggle() {
    _mode = _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    LocalPrefs.setDarkTheme(_mode == ThemeMode.dark);
    notifyListeners();
  }
}

final themeService = ThemeService();
