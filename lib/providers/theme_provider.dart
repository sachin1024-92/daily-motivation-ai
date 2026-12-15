import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeMode>((ref) {
  return ThemeNotifier();
});

/// Whether [mode] shows the dark theme on a phone whose own setting is
/// [phone].
bool showsDark(ThemeMode mode, Brightness phone) => switch (mode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => phone == Brightness.dark,
    };

/// Light or dark. Follows the phone's own setting until the user chooses.
class ThemeNotifier extends StateNotifier<ThemeMode> {
  ThemeNotifier() : super(ThemeMode.system) {
    _loadTheme();
  }

  static const _key = 'isDarkMode';
  bool _chosen = false;

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool(_key);
    // Nothing saved: keep following the phone. A choice made while this
    // was being read stands.
    if (isDark == null || !mounted || _chosen) return;
    state = isDark ? ThemeMode.dark : ThemeMode.light;
  }

  /// Switches to the dark or the light theme and remembers the choice.
  Future<void> setDarkMode(bool dark) async {
    _chosen = true;
    state = dark ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, dark);
  }
}
