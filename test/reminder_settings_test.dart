import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daily_motivation_ai/models/reminder_settings.dart';
import 'package:daily_motivation_ai/providers/reminder_settings_provider.dart';

void main() {
  test('defaults: both reminders off, quote at 08:00, check-in at 20:00', () {
    const settings = ReminderSettings();
    expect(settings.quoteEnabled, isFalse);
    expect(settings.habitEnabled, isFalse);
    expect(settings.anyEnabled, isFalse);
    expect([settings.quoteHour, settings.quoteMinute], [8, 0]);
    expect([settings.habitHour, settings.habitMinute], [20, 0]);
  });

  test('copyWith changes only what is given; equality is by value', () {
    const settings = ReminderSettings();
    final changed = settings.copyWith(habitEnabled: true, habitMinute: 30);
    expect(changed.habitEnabled, isTrue);
    expect(changed.habitMinute, 30);
    expect(changed.habitHour, 20);
    expect(changed.quoteEnabled, isFalse);
    expect(changed.anyEnabled, isTrue);
    expect(
        changed, const ReminderSettings(habitEnabled: true, habitMinute: 30));
    expect(changed.hashCode,
        const ReminderSettings(habitEnabled: true, habitMinute: 30).hashCode);
    expect(changed, isNot(settings));
  });

  group('SharedPreferences', () {
    test('nothing saved reads as the defaults', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      expect(readReminderSettings(prefs), const ReminderSettings());
    });

    test('write then read round-trips every field', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      const settings = ReminderSettings(
        quoteEnabled: true,
        quoteHour: 6,
        quoteMinute: 15,
        habitEnabled: true,
        habitHour: 21,
        habitMinute: 45,
      );
      await writeReminderSettings(prefs, settings);
      expect(readReminderSettings(prefs), settings);
    });

    test('bad saved values fall back to the defaults', () async {
      SharedPreferences.setMockInitialValues({
        'reminderQuoteEnabled': 'yes',
        'reminderQuoteHour': 24,
        'reminderQuoteMinute': -1,
        'reminderHabitEnabled': 1,
        'reminderHabitHour': '20',
        'reminderHabitMinute': 60,
      });
      final prefs = await SharedPreferences.getInstance();
      expect(readReminderSettings(prefs), const ReminderSettings());
    });

    test('notifier loads what was saved', () async {
      SharedPreferences.setMockInitialValues({
        'reminderQuoteEnabled': true,
        'reminderQuoteHour': 7,
        'reminderQuoteMinute': 5,
        'reminderHabitHour': 19,
      });
      final notifier = ReminderSettingsNotifier();
      expect(notifier.state, const ReminderSettings());
      await notifier.ready;
      expect(
        notifier.state,
        const ReminderSettings(
            quoteEnabled: true, quoteHour: 7, quoteMinute: 5, habitHour: 19),
      );
      notifier.dispose();
    });

    test('every change is saved and survives a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final notifier = ReminderSettingsNotifier();
      await notifier.setQuoteEnabled(true);
      await notifier.setQuoteTime(6, 30);
      await notifier.setHabitEnabled(true);
      await notifier.setHabitTime(21, 10);
      const expected = ReminderSettings(
        quoteEnabled: true,
        quoteHour: 6,
        quoteMinute: 30,
        habitEnabled: true,
        habitHour: 21,
        habitMinute: 10,
      );
      expect(notifier.state, expected);
      notifier.dispose();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('reminderQuoteEnabled'), isTrue);
      expect(prefs.getInt('reminderHabitHour'), 21);

      final restarted = ReminderSettingsNotifier();
      await restarted.ready;
      expect(restarted.state, expected);
      restarted.dispose();
    });

    test('turning a reminder off is saved too', () async {
      SharedPreferences.setMockInitialValues({'reminderHabitEnabled': true});
      final notifier = ReminderSettingsNotifier();
      await notifier.setHabitEnabled(false);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('reminderHabitEnabled'), isFalse);
      notifier.dispose();
    });

    test('a change made while loading is not lost to the load', () async {
      SharedPreferences.setMockInitialValues({'reminderQuoteHour': 6});
      final notifier = ReminderSettingsNotifier();
      // Not awaiting ready first.
      await notifier.setHabitEnabled(true);
      expect(notifier.state.quoteHour, 6);
      expect(notifier.state.habitEnabled, isTrue);
      notifier.dispose();
    });
  });
}
