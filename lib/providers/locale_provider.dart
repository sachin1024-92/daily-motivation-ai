import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Languages the app is translated into.
const supportedLanguageCodes = ['en', 'hi'];

const appLanguageKey = 'appLanguage';

/// The language the app shows for [setting]: the chosen one, or the first
/// of the phone's languages that the app is translated into, or English.
///
/// Chosen the way the screens choose theirs, so that reminders, the home
/// screen widget and the starter habits are in the language of the screens.
/// A phone set to Marathi, then Hindi, shows the app in Hindi.
/// [phoneLanguages] is the phone's list, in the person's order.
String languageFor(Locale? setting, {List<Locale>? phoneLanguages}) {
  final wanted = setting == null
      ? phoneLanguages ?? PlatformDispatcher.instance.locales
      : [setting];
  return basicLocaleListResolution(
          wanted, [for (final code in supportedLanguageCodes) Locale(code)])
      .languageCode;
}

/// The saved language choice, or null for "follow the phone".
Locale? languageSettingFrom(SharedPreferences prefs) {
  final saved = prefs.get(appLanguageKey);
  return saved is String && supportedLanguageCodes.contains(saved)
      ? Locale(saved)
      : null;
}

/// The language chosen in Settings; null follows the phone's language.
final localeProvider = StateNotifierProvider<LocaleNotifier, Locale?>((ref) {
  return LocaleNotifier();
});

class LocaleNotifier extends StateNotifier<Locale?> {
  LocaleNotifier() : super(null) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) state = languageSettingFrom(prefs);
    } catch (_) {
      // Keep following the phone's language.
    }
  }

  /// Chooses a language; null goes back to following the phone.
  Future<void> setLanguage(String? languageCode) async {
    state = languageCode == null ? null : Locale(languageCode);
    final prefs = await SharedPreferences.getInstance();
    if (languageCode == null) {
      await prefs.remove(appLanguageKey);
    } else {
      await prefs.setString(appLanguageKey, languageCode);
    }
  }
}
