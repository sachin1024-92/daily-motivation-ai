import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/models/habit.dart';
import 'package:momentum/providers/habits_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One saved habit, ticked on [day] with a streak of three.
String savedHabit(String day) => jsonEncode([
      {
        'id': '1',
        'title': 'Read',
        'description': '',
        'streak': 3,
        'completedToday': true,
        'lastCompleted': day,
      }
    ]);

void main() {
  // AppLifecycleListener in habitsDaySyncProvider needs a binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  final mondayEvening = DateTime(2026, 12, 14, 23, 30);
  final tuesdayMorning = DateTime(2026, 12, 15, 7);
  late DateTime now;

  ProviderContainer containerAt(DateTime Function() clock) {
    final container = ProviderContainer(
        overrides: [habitsClockProvider.overrideWithValue(clock)]);
    addTearDown(container.dispose);
    return container;
  }

  Future<List<Habit>> saved() async {
    final prefs = await SharedPreferences.getInstance();
    final List decoded = jsonDecode(prefs.getString('habits')!);
    return [
      for (final entry in decoded)
        Habit.fromJson(Map<String, dynamic>.from(entry as Map)),
    ];
  }

  setUp(() {
    now = mondayEvening;
    SharedPreferences.setMockInitialValues(
        {'habits': savedHabit('2026-12-14')});
  });

  group('a new day while the app stays open', () {
    test('at midnight the tick is cleared and the streak is kept', () {
      fakeAsync((async) {
        final container = ProviderContainer(overrides: [
          habitsClockProvider
              .overrideWithValue(() => mondayEvening.add(async.elapsed)),
        ]);
        container.read(habitsDaySyncProvider);
        async.flushMicrotasks();
        expect(container.read(habitsProvider).single.completedToday, isTrue);

        async.elapse(const Duration(minutes: 29));
        expect(container.read(habitsProvider).single.completedToday, isTrue);

        async.elapse(const Duration(minutes: 1, seconds: 2));
        final habit = container.read(habitsProvider).single;
        expect(habit.completedToday, isFalse);
        expect(habit.streak, 3);

        // And again the night after, without the app being restarted: the
        // day was missed, so the streak ends.
        async.elapse(const Duration(days: 1));
        expect(container.read(habitsProvider).single.streak, 0);
        container.dispose();
      });
    });

    test('coming back to the app the next day starts the new day', () async {
      final container = containerAt(() => now);
      container.read(habitsDaySyncProvider);
      await container.read(habitsProvider.notifier).ready;
      expect(container.read(habitsProvider).single.completedToday, isTrue);

      now = tuesdayMorning;
      final binding = TestWidgetsFlutterBinding.instance;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpEventQueue();

      final habit = container.read(habitsProvider).single;
      expect(habit.completedToday, isFalse);
      expect(habit.streak, 3);
      // Saved, so a restart shows the same.
      expect((await saved()).single.completedToday, isFalse);
    });

    test('a tap after midnight ticks the habit for the new day', () async {
      final container = containerAt(() => now);
      final notifier = container.read(habitsProvider.notifier);
      await notifier.ready;

      // Yesterday's tick is still on screen when the habit is tapped.
      now = tuesdayMorning;
      await notifier.toggleHabit('1');

      final habit = container.read(habitsProvider).single;
      expect(habit.completedToday, isTrue);
      expect(habit.streak, 4);
      expect(habit.lastCompleted, '2026-12-15');
    });

    test('a streak ends when a day was missed', () async {
      final container = containerAt(() => now);
      final notifier = container.read(habitsProvider.notifier);
      await notifier.ready;

      now = DateTime(2026, 12, 16, 7);
      await notifier.rollover();

      final habit = container.read(habitsProvider).single;
      expect(habit.completedToday, isFalse);
      expect(habit.streak, 0);
    });

    test('nothing is announced or saved again while the day is the same',
        () async {
      final container = containerAt(() => now);
      final notifier = container.read(habitsProvider.notifier);
      await notifier.ready;
      var changes = 0;
      container.listen(habitsProvider, (_, _) => changes++);

      now = now.add(const Duration(minutes: 10));
      await notifier.rollover();
      await notifier.rollover();

      expect(changes, 0);
      expect(container.read(habitsProvider).single.completedToday, isTrue);
    });
  });

  group('saved habits that are damaged', () {
    test('one unreadable habit does not cost the others', () async {
      SharedPreferences.setMockInitialValues({
        'habits': '[{"id":"1","title":"Read","description":"","streak":3,'
            '"completedToday":true,"lastCompleted":"2026-12-14"},'
            '{"id":"2","streak":9},'
            '"not a habit",'
            '{"id":3,"title":"Walk","streak":2.0,"completedToday":"yes"}]',
      });
      final container = containerAt(() => now);
      await container.read(habitsProvider.notifier).ready;

      final habits = container.read(habitsProvider);
      expect(habits.map((h) => h.title), ['Read', 'Walk']);
      expect(habits.first.streak, 3);
      expect(habits.first.completedToday, isTrue);
      // What could be repaired was: a number as the id, a streak saved as
      // 2.0, and a tick that is not true or false.
      expect(habits.last.id, '3');
      expect(habits.last.completedToday, isFalse);
    });

    test('what could not be read is kept aside, not overwritten', () async {
      const damaged = '[{"id":"1","title":"Read"},{"id":"2","streak":9}]';
      SharedPreferences.setMockInitialValues({'habits': damaged});
      final container = containerAt(() => now);
      await container.read(habitsProvider.notifier).ready;

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('habitsUnreadable'), damaged);
      expect((await saved()).map((h) => h.title), ['Read']);
    });

    test('habits that cannot be read at all give the starter habits, '
        'and are kept aside', () async {
      for (final unreadable in ['{"not":"a list"}', 'not json', '[1,2]']) {
        SharedPreferences.setMockInitialValues({'habits': unreadable});
        final container = containerAt(() => now);
        await container.read(habitsProvider.notifier).ready;

        expect(container.read(habitsProvider), hasLength(3),
            reason: unreadable);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('habitsUnreadable'), unreadable);
      }
    });

    test('an emptied list stays empty and nothing is kept aside', () async {
      SharedPreferences.setMockInitialValues({'habits': '[]'});
      final container = containerAt(() => now);
      await container.read(habitsProvider.notifier).ready;

      expect(container.read(habitsProvider), isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('habitsUnreadable'), isFalse);
    });
  });

  group('changes', () {
    test('a habit added while saved habits are still loading is kept with them',
        () async {
      final container = containerAt(() => now);
      final notifier = container.read(habitsProvider.notifier);

      // Before the load has finished.
      await notifier.addHabit('Walk', '');

      expect(container.read(habitsProvider).map((h) => h.title),
          ['Read', 'Walk']);
      expect((await saved()).map((h) => h.title), ['Read', 'Walk']);
    });

    test('habits added in the same instant get different ids', () async {
      final container = containerAt(() => now);
      final notifier = container.read(habitsProvider.notifier);

      await notifier.addHabit('Walk', '');
      await notifier.addHabit('Stretch', '');

      final ids = container.read(habitsProvider).map((h) => h.id).toSet();
      expect(ids, hasLength(3));
    });

    test('a removed habit is put back where it was, with its streak',
        () async {
      final container = containerAt(() => now);
      final notifier = container.read(habitsProvider.notifier);
      await notifier.addHabit('Walk', '');
      await notifier.addHabit('Stretch', '');
      await notifier.addHabit('Write', '');
      final walk = container.read(habitsProvider)[1];
      await notifier.toggleHabit(walk.id);
      final ticked = container.read(habitsProvider)[1];
      expect(ticked.streak, 1);

      await notifier.removeHabit(ticked.id);
      expect(container.read(habitsProvider).map((h) => h.title),
          ['Read', 'Stretch', 'Write']);

      await notifier.restoreHabit(ticked, 1);
      expect(container.read(habitsProvider).map((h) => h.title),
          ['Read', 'Walk', 'Stretch', 'Write']);
      final back = (await saved())[1];
      expect(back.title, 'Walk');
      expect(back.streak, 1);
      expect(back.completedToday, isTrue);

      // Asked twice, it is still there once.
      await notifier.restoreHabit(ticked, 1);
      expect(container.read(habitsProvider), hasLength(4));
    });

    test('a habit put back after the others have gone goes to the end',
        () async {
      final container = containerAt(() => now);
      final notifier = container.read(habitsProvider.notifier);
      await notifier.addHabit('Walk', '');
      await notifier.addHabit('Stretch', '');
      final habits = container.read(habitsProvider);

      await notifier.removeHabit(habits[2].id);
      await notifier.removeHabit(habits[1].id);
      await notifier.restoreHabit(habits[2], 2);

      expect(container.read(habitsProvider).map((h) => h.title),
          ['Read', 'Stretch']);
    });

    test('a habit put back the next day starts that day unticked', () async {
      final container = containerAt(() => now);
      final notifier = container.read(habitsProvider.notifier);
      await notifier.ready;
      final read = container.read(habitsProvider).single;
      expect(read.completedToday, isTrue);

      await notifier.removeHabit(read.id);
      now = tuesdayMorning;
      await notifier.restoreHabit(read, 0);

      final back = container.read(habitsProvider).single;
      expect(back.completedToday, isFalse);
      expect(back.streak, 3);
    });

    test('a notifier closed while loading does not fail', () async {
      final notifier = HabitsNotifier(clock: () => now);
      notifier.dispose();
      await notifier.ready;
      await notifier.toggleHabit('1');
    });
  });
}
