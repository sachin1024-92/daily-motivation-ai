import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:momentum/models/habit.dart';
import 'package:momentum/models/reminder_settings.dart';
import 'package:momentum/providers/habits_provider.dart';
import 'package:momentum/providers/reminder_settings_provider.dart';
import 'package:momentum/providers/reminders_provider.dart';
import 'package:momentum/services/reminder_planner.dart';

import 'support/fake_reminder_scheduler.dart';

void main() {
  // AppLifecycleListener in reminderSyncProvider needs a binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  final morning = DateTime(2026, 11, 28, 7);
  const habit = Habit(id: '1', title: 'Read', description: '');

  group('ReminderSync', () {
    late FakeReminderScheduler scheduler;
    late ReminderSettings settings;
    late List<Habit> habits;
    late ReminderSync sync;

    setUp(() {
      scheduler = FakeReminderScheduler();
      settings = const ReminderSettings(quoteEnabled: true);
      habits = [habit];
      sync = ReminderSync(
        scheduler: scheduler,
        readSettings: () => settings,
        readHabits: () => habits,
        clock: () => morning,
      );
    });

    test('does nothing until started, then schedules the plan', () async {
      await sync.resync();
      expect(scheduler.reschedules, isEmpty);

      await sync.start();
      expect(scheduler.reschedules, hasLength(1));
      expect(
        scheduler.scheduled,
        planReminders(
          settings: settings,
          now: morning,
          habits: habits,
          quotes: sync.quotes,
        ),
      );
      expect(scheduler.scheduled, hasLength(14));
    });

    test('an unchanged plan is not sent again', () async {
      await sync.start();
      await sync.resync();
      await sync.resync();
      expect(scheduler.reschedules, hasLength(1));
    });

    test('turning everything off schedules an empty plan', () async {
      await sync.start();
      settings = const ReminderSettings();
      await sync.resync();
      expect(scheduler.reschedules, hasLength(2));
      expect(scheduler.scheduled, isEmpty);
    });

    test('requests during a pass fold into one pass with the latest state',
        () async {
      scheduler.gate = Completer<void>();
      final first = sync.start();

      settings = settings.copyWith(habitEnabled: true);
      final second = sync.resync();
      settings = settings.copyWith(quoteHour: 6);
      final third = sync.resync();

      scheduler.gate!.complete();
      await Future.wait([first, second, third]);

      expect(scheduler.reschedules, hasLength(2));
      final latest = scheduler.scheduled;
      expect(latest.where((r) => r.kind == ReminderKind.habit), isNotEmpty);
      expect(
        latest
            .where((r) => r.kind == ReminderKind.quote)
            .every((r) => r.when.hour == 6),
        isTrue,
      );
    });

    test('scheduler errors are swallowed and retried next time', () async {
      scheduler.failWith = StateError('plugin gone');
      await sync.start(); // must not throw
      expect(scheduler.reschedules, isEmpty);

      scheduler.failWith = null;
      await sync.resync(); // same state, but last attempt failed
      expect(scheduler.reschedules, hasLength(1));
    });

    test('nothing is scheduled after dispose', () async {
      await sync.start();
      sync.dispose();
      settings = const ReminderSettings();
      await sync.resync();
      expect(scheduler.reschedules, hasLength(1));
    });
  });

  group('a check-in that is already on show', () {
    // 21:00, an hour after the check-in said "2 habits left today".
    final evening = DateTime(2026, 11, 28, 21);
    final checkIn = reminderId(ReminderKind.habit, evening);
    const first = Habit(
        id: '1',
        title: 'Read',
        description: '',
        streak: 5,
        lastCompleted: '2026-11-27');
    const second = Habit(
        id: '2',
        title: 'Walk',
        description: '',
        streak: 9,
        lastCompleted: '2026-11-27');

    late FakeReminderScheduler scheduler;
    late List<Habit> habits;
    late DateTime now;
    late ReminderSync sync;

    setUp(() {
      scheduler = FakeReminderScheduler();
      habits = [first, second];
      now = evening;
      sync = ReminderSync(
        scheduler: scheduler,
        readSettings: () => const ReminderSettings(habitEnabled: true),
        readHabits: () => habits,
        clock: () => now,
      );
    });

    test('stays while a habit is still open', () async {
      await sync.start();
      habits = [toggleHabitFor(first, now), second];
      await sync.resync();
      expect(scheduler.dismissed, isEmpty);
    });

    test('is taken down when the last habit is ticked', () async {
      await sync.start();
      habits = [toggleHabitFor(first, now), second];
      await sync.resync();
      habits = [habits.first, toggleHabitFor(second, now)];
      await sync.resync();
      expect(scheduler.dismissed, [checkIn]);
    });

    test('is taken down even when ticking changes nothing in the plan',
        () async {
      // The longer streak is ticked first, so tomorrow's wording is settled
      // before the last habit is ticked.
      habits = [first, toggleHabitFor(second, now)];
      await sync.start();
      final plans = scheduler.reschedules.length;
      habits = [toggleHabitFor(first, now), habits.last];
      await sync.resync();
      expect(scheduler.reschedules, hasLength(plans));
      expect(scheduler.dismissed, [checkIn]);
    });

    test('is taken down once, not on every pass', () async {
      habits = [toggleHabitFor(first, now), toggleHabitFor(second, now)];
      await sync.start();
      await sync.resync();
      now = now.add(const Duration(minutes: 30));
      await sync.resync();
      expect(scheduler.dismissed, [checkIn]);
    });

    test('is asked for again after the scheduler failed', () async {
      habits = [toggleHabitFor(first, now), toggleHabitFor(second, now)];
      scheduler.failWith = StateError('plugin gone');
      await sync.start();
      expect(scheduler.dismissed, isEmpty);

      scheduler.failWith = null;
      await sync.resync();
      expect(scheduler.dismissed, [checkIn]);
    });

    test('a habit unticked and ticked again takes it down again', () async {
      habits = [toggleHabitFor(first, now), toggleHabitFor(second, now)];
      await sync.start();
      habits = [habits.first, toggleHabitFor(habits.last, now)];
      await sync.resync();
      habits = [habits.first, toggleHabitFor(habits.last, now)];
      await sync.resync();
      expect(scheduler.dismissed, [checkIn, checkIn]);
    });
  });

  group('reminderSyncProvider', () {
    late FakeReminderScheduler scheduler;
    late DateTime now;
    late ProviderContainer container;

    setUp(() {
      scheduler = FakeReminderScheduler();
      // Habit ticks use the real date, so plan against today at 07:00,
      // before both default reminder times.
      final today = DateTime.now();
      now = DateTime(today.year, today.month, today.day, 7);
      container = ProviderContainer(overrides: [
        reminderSchedulerProvider.overrideWithValue(scheduler),
        reminderClockProvider.overrideWithValue(() => now),
      ]);
    });

    tearDown(() => container.dispose());

    test('plans once saved settings load', () async {
      SharedPreferences.setMockInitialValues({'reminderQuoteEnabled': true});
      container.read(reminderSyncProvider);
      await pumpEventQueue();

      final quotes =
          scheduler.scheduled.where((r) => r.kind == ReminderKind.quote);
      expect(quotes, hasLength(14));
      expect(scheduler.scheduled.where((r) => r.kind == ReminderKind.habit),
          isEmpty);
    });

    test('waits for the saved habits before planning or taking anything down',
        () async {
      // 21:00: the check-in has been on show for an hour, and the one habit
      // is still open. A saved entry that cannot be read makes reading the
      // habits take longer than reading the settings.
      now = DateTime(now.year, now.month, now.day, 21);
      SharedPreferences.setMockInitialValues({
        'reminderHabitEnabled': true,
        'habits': jsonEncode([
          {
            'id': '1',
            'title': 'Read',
            'streak': 5,
            'lastCompleted': dayKey(now.subtract(const Duration(days: 1))),
          },
          'not a habit',
        ]),
      });
      container.read(reminderSyncProvider);
      await pumpEventQueue();

      expect(scheduler.dismissed, isEmpty);
      // One plan, made with the habit in it.
      expect(scheduler.reschedules, hasLength(1));
      expect(scheduler.scheduled.first.body,
          '1 habit left today — tonight is a good night to start a streak');
    });

    test('with reminders off nothing is scheduled', () async {
      SharedPreferences.setMockInitialValues({});
      container.read(reminderSyncProvider);
      await pumpEventQueue();
      expect(scheduler.scheduled, isEmpty);
      expect(scheduler.permissionRequests, 0);
    });

    test('re-plans when settings change', () async {
      SharedPreferences.setMockInitialValues({});
      container.read(reminderSyncProvider);
      await pumpEventQueue();

      await container
          .read(reminderSettingsProvider.notifier)
          .setHabitEnabled(true);
      await pumpEventQueue();

      final checkIns =
          scheduler.scheduled.where((r) => r.kind == ReminderKind.habit);
      expect(checkIns, hasLength(14));
      // The three starter habits, none ticked yet.
      expect(checkIns.first.body, startsWith('3 habits left today'));
    });

    test('re-plans when a habit is ticked', () async {
      SharedPreferences.setMockInitialValues({'reminderHabitEnabled': true});
      container.read(reminderSyncProvider);
      await pumpEventQueue();
      final before = scheduler.reschedules.length;

      await container.read(habitsProvider.notifier).toggleHabit('1');
      await pumpEventQueue();

      expect(scheduler.reschedules.length, greaterThan(before));
      final checkIns = scheduler.scheduled
          .where((r) => r.kind == ReminderKind.habit)
          .toList();
      expect(checkIns[0].body, startsWith('2 habits left today'));
      expect(checkIns[1].body,
          '3 habits left today — keep your 1-day streak going');
    });

    test('re-plans when the app comes back to the foreground', () async {
      SharedPreferences.setMockInitialValues({'reminderQuoteEnabled': true});
      container.read(reminderSyncProvider);
      await pumpEventQueue();
      final firstDay = scheduler.scheduled.first.when;

      // A day later the window has moved on.
      now = now.add(const Duration(days: 1));
      final binding = TestWidgetsFlutterBinding.instance;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpEventQueue();

      expect(scheduler.scheduled.first.when.isAfter(firstDay), isTrue);
      expect(scheduler.scheduled, hasLength(14));
    });
  });
}
