import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Single source of truth for the app's light/dark/system preference.
///
/// [PdsColors] (ad hoc colors used outside ThemeData, e.g. in feature
/// widgets) reads [isDark] directly since it has no BuildContext; [App]
/// reads [mode] for MaterialApp's `themeMode`. Both must resolve identically,
/// so `isDark` mirrors Flutter's own system-brightness resolution exactly.
class PdsThemeController extends ChangeNotifier {
  PdsThemeController._();

  static final PdsThemeController instance = PdsThemeController._();

  static const _prefsKey = 'pds_theme_mode';

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  bool get isDark => switch (_mode) {
        ThemeMode.dark => true,
        ThemeMode.light => false,
        ThemeMode.system =>
          PlatformDispatcher.instance.platformBrightness == Brightness.dark,
      };

  /// Loads the saved preference and starts listening for OS theme changes
  /// (only matters while `mode == system`). Call once at startup, after
  /// `WidgetsFlutterBinding.ensureInitialized()`.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKey);
    _mode = ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.system,
    );

    // Chain rather than overwrite: WidgetsBinding already installs its own
    // handler here (drives MediaQuery) and clobbering it would break that.
    final existing = PlatformDispatcher.instance.onPlatformBrightnessChanged;
    PlatformDispatcher.instance.onPlatformBrightnessChanged = () {
      existing?.call();
      if (_mode == ThemeMode.system) {
        notifyListeners();
        _refreshColorReads();
      }
    };
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    _refreshColorReads();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, mode.name);
  }

  /// PdsColors reads [isDark] via a bare static getter (no BuildContext), so
  /// ordinary widget rebuilds don't reliably refresh it: a GoRouter page,
  /// once mounted, isn't rebuilt just because an ancestor (this controller's
  /// ListenableBuilder around MaterialApp) rebuilds — Navigator/Page caching
  /// means the cascade never reaches the active screen's content, const or
  /// not. reassembleApplication forces every mounted Element to rebuild —
  /// the same mechanism hot reload uses — which bypasses that caching
  /// (and any const-identity shortcuts) without losing State.
  void _refreshColorReads() {
    WidgetsBinding.instance.reassembleApplication();
  }
}
