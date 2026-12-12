import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Languages the app is translated into.
const supportedLanguageCodes = ['en', 'hi'];

const appLanguageKey = 'appLanguage';

/// The language the app shows for [setting]: the chosen one, or the phone's
/// language when it is supported, or English.
String languageFor(Locale? setting) {
  final code =
      (setting ?? PlatformDispatcher.instance.locale).languageCode;
  return supportedLanguageCodes.contains(code) ? code : 'en';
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
