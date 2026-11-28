import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daily_motivation_ai/models/reminder_settings.dart';

const _quoteEnabledKey = 'reminderQuoteEnabled';
const _quoteHourKey = 'reminderQuoteHour';
const _quoteMinuteKey = 'reminderQuoteMinute';
const _habitEnabledKey = 'reminderHabitEnabled';
const _habitHourKey = 'reminderHabitHour';
const _habitMinuteKey = 'reminderHabitMinute';

final reminderSettingsProvider =
    StateNotifierProvider<ReminderSettingsNotifier, ReminderSettings>((ref) {
  return ReminderSettingsNotifier();
});

/// Reads saved reminder settings. Anything missing, of the wrong type or out
/// of range falls back to the default, so bad data never turns reminders on.
ReminderSettings readReminderSettings(SharedPreferences prefs) {
  const defaults = ReminderSettings();

  bool readBool(String key, bool fallback) {
    final value = prefs.get(key);
    return value is bool ? value : fallback;
  }

  int readInt(String key, int fallback, int max) {
    final value = prefs.get(key);
    return value is int && value >= 0 && value <= max ? value : fallback;
  }

  return ReminderSettings(
    quoteEnabled: readBool(_quoteEnabledKey, defaults.quoteEnabled),
    quoteHour: readInt(_quoteHourKey, defaults.quoteHour, 23),
    quoteMinute: readInt(_quoteMinuteKey, defaults.quoteMinute, 59),
    habitEnabled: readBool(_habitEnabledKey, defaults.habitEnabled),
    habitHour: readInt(_habitHourKey, defaults.habitHour, 23),
    habitMinute: readInt(_habitMinuteKey, defaults.habitMinute, 59),
  );
}

Future<void> writeReminderSettings(
    SharedPreferences prefs, ReminderSettings settings) async {
  await prefs.setBool(_quoteEnabledKey, settings.quoteEnabled);
  await prefs.setInt(_quoteHourKey, settings.quoteHour);
  await prefs.setInt(_quoteMinuteKey, settings.quoteMinute);
  await prefs.setBool(_habitEnabledKey, settings.habitEnabled);
  await prefs.setInt(_habitHourKey, settings.habitHour);
  await prefs.setInt(_habitMinuteKey, settings.habitMinute);
}

class ReminderSettingsNotifier extends StateNotifier<ReminderSettings> {
  ReminderSettingsNotifier() : super(const ReminderSettings()) {
    ready = _load();
  }

  /// Completes once saved settings have been loaded (or found missing).
  late final Future<void> ready;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = readReminderSettings(prefs);
      if (mounted) state = saved;
    } catch (_) {
      // Storage unavailable: keep the defaults, with reminders off.
    }
  }

  Future<void> setQuoteEnabled(bool enabled) =>
      _update((s) => s.copyWith(quoteEnabled: enabled));

  Future<void> setQuoteTime(int hour, int minute) =>
      _update((s) => s.copyWith(quoteHour: hour, quoteMinute: minute));

  Future<void> setHabitEnabled(bool enabled) =>
      _update((s) => s.copyWith(habitEnabled: enabled));

  Future<void> setHabitTime(int hour, int minute) =>
      _update((s) => s.copyWith(habitHour: hour, habitMinute: minute));

  Future<void> _update(
      ReminderSettings Function(ReminderSettings current) change) async {
    // A change made while loading must not be overwritten by the load.
    await ready;
    if (!mounted) return;
    state = change(state);
    try {
      final prefs = await SharedPreferences.getInstance();
      await writeReminderSettings(prefs, state);
    } catch (_) {
      // Not saved: the change still applies until the app restarts.
    }
  }
}
