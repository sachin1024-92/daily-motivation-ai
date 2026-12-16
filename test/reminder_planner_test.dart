import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/models/habit.dart';
import 'package:momentum/models/quote.dart';
import 'package:momentum/models/reminder_settings.dart';
import 'package:momentum/services/reminder_planner.dart';

void main() {
  // Saturday 28 Nov 2026.
  final early = DateTime(2026, 11, 28, 7, 30);
  final noon = DateTime(2026, 11, 28, 12);
  final lateNight = DateTime(2026, 11, 28, 22);
  const quoteOn = ReminderSettings(quoteEnabled: true);
  const habitOn = ReminderSettings(habitEnabled: true);
  const bothOn = ReminderSettings(quoteEnabled: true, habitEnabled: true);

  const today = '2026-11-28';
  const yesterday = '2026-11-27';

  Habit doneToday(String id, int streak) => Habit(
      id: id,
      title: 'Done $id',
      description: '',
      streak: streak,
      completedToday: true,
      lastCompleted: today);

  Habit openToday(String id, int streak) => Habit(
      id: id,
      title: 'Open $id',
      description: '',
      streak: streak,
      lastCompleted: streak > 0 ? yesterday : null);

  List<PlannedReminder> plan(
    ReminderSettings settings, {
    DateTime? now,
    List<Habit> habits = const [],
    List<Quote>? quotes,
    int days = 14,
  }) =>
      planReminders(
        settings: settings,
        now: now ?? early,
        habits: habits,
        quotes: quotes ?? defaultQuotes,
        days: days,
      );

  List<PlannedReminder> ofKind(List<PlannedReminder> all, ReminderKind kind) =>
      all.where((r) => r.kind == kind).toList();

  group('window', () {
    test('nothing is planned while both reminders are off', () {
      expect(
          plan(const ReminderSettings(), habits: [openToday('1', 3)]), isEmpty);
    });

    test('daily quote covers today and the next 13 days at 08:00', () {
      final quotes = plan(quoteOn);
      expect(quotes, hasLength(14));
      for (var i = 0; i < 14; i++) {
        expect(quotes[i].kind, ReminderKind.quote);
        expect(quotes[i].title, quoteReminderTitle);
        expect(quotes[i].when, DateTime(2026, 11, 28 + i, 8));
      }
    });

    test("today's slot is skipped once its time has passed", () {
      final quotes = plan(quoteOn, now: noon);
      expect(quotes, hasLength(13));
      expect(quotes.first.when, DateTime(2026, 11, 29, 8));
      expect(quotes.last.when, DateTime(2026, 12, 11, 8));
    });

    test("today's slot is skipped at exactly its time", () {
      final quotes = plan(quoteOn, now: DateTime(2026, 11, 28, 8));
      expect(quotes.first.when, DateTime(2026, 11, 29, 8));
    });

    test('uses the chosen times and number of days', () {
      const settings = ReminderSettings(
        quoteEnabled: true,
        quoteHour: 6,
        quoteMinute: 45,
        habitEnabled: true,
        habitHour: 21,
        habitMinute: 15,
      );
      final reminders = plan(settings, habits: [openToday('1', 0)], days: 3);
      // 06:45 today has passed at 07:30, so 2 quotes and 3 check-ins.
      expect(ofKind(reminders, ReminderKind.quote).map((r) => r.when), [
        DateTime(2026, 11, 29, 6, 45),
        DateTime(2026, 11, 30, 6, 45),
      ]);
      expect(ofKind(reminders, ReminderKind.habit).map((r) => r.when), [
        DateTime(2026, 11, 28, 21, 15),
        DateTime(2026, 11, 29, 21, 15),
        DateTime(2026, 11, 30, 21, 15),
      ]);
    });

    test('zero days plans nothing', () {
      expect(plan(bothOn, habits: [openToday('1', 1)], days: 0), isEmpty);
    });

    test('crosses month and year ends day by day', () {
      final quotes = plan(quoteOn, now: DateTime(2026, 12, 25, 7));
      expect(quotes, hasLength(14));
      expect(quotes.first.when, DateTime(2026, 12, 25, 8));
      expect(quotes[7].when, DateTime(2027, 1, 1, 8));
      expect(quotes.last.when, DateTime(2027, 1, 7, 8));
    });

    test('is sorted by time, quote before check-in each day', () {
      final reminders = plan(bothOn, habits: [openToday('1', 1)], days: 3);
      expect(reminders.map((r) => r.kind), [
        ReminderKind.quote,
        ReminderKind.habit,
        ReminderKind.quote,
        ReminderKind.habit,
        ReminderKind.quote,
        ReminderKind.habit,
      ]);
      for (var i = 1; i < reminders.length; i++) {
        expect(reminders[i].when.isAfter(reminders[i - 1].when), isTrue);
      }
    });

    test('the same input always gives the same plan', () {
      final habits = [openToday('1', 2), doneToday('2', 4)];
      expect(plan(bothOn, habits: habits), plan(bothOn, habits: habits));
    });
  });

  group('daily quote', () {
    test('body is the quote of that day with its author', () {
      final first = plan(quoteOn).first;
      final quote = quoteForDay(defaultQuotes, DateTime(2026, 11, 28));
      expect(first.body, '“${quote.text}” — ${quote.author}');
    });

    test('each day differs from the day before', () {
      final bodies = plan(quoteOn).map((r) => r.body).toList();
      for (var i = 1; i < bodies.length; i++) {
        expect(bodies[i], isNot(bodies[i - 1]));
      }
    });

    test('goes through every quote before repeating', () {
      final bodies =
          plan(quoteOn, days: defaultQuotes.length).map((r) => r.body);
      expect(bodies.toSet(), hasLength(defaultQuotes.length));
    });

    test('the same day keeps the same quote whenever it is planned', () {
      final atSeven = plan(quoteOn, now: DateTime(2026, 11, 28, 7));
      final atNoon = plan(quoteOn, now: noon);
      expect(atNoon.first, atSeven[1]);
    });

    test('quoteForDay ignores the time of day', () {
      expect(quoteForDay(defaultQuotes, DateTime(2026, 11, 28, 0, 1)),
          same(quoteForDay(defaultQuotes, DateTime(2026, 11, 28, 23, 59))));
    });

    test('no quotes means no quote reminders', () {
      final reminders =
          plan(bothOn, habits: [openToday('1', 0)], quotes: const []);
      expect(ofKind(reminders, ReminderKind.quote), isEmpty);
      expect(ofKind(reminders, ReminderKind.habit), hasLength(14));
    });
  });

  group('habit check-in', () {
    test('no habits means no check-in', () {
      expect(plan(habitOn), isEmpty);
    });

    test('defaults to 20:00', () {
      final first = plan(habitOn, habits: [openToday('1', 0)]).first;
      expect(first.when, DateTime(2026, 11, 28, 20));
      expect(first.title, habitReminderTitle);
    });

    test("today's check-in counts open habits and the streak at risk", () {
      final reminders = plan(habitOn, habits: [
        openToday('1', 5),
        openToday('2', 2),
        doneToday('3', 9), // ticked, so not at risk
      ]);
      expect(reminders.first.when, DateTime(2026, 11, 28, 20));
      expect(reminders.first.body,
          '2 habits left today — keep your 5-day streak going');
    });

    test('one open habit without a streak', () {
      final reminders =
          plan(habitOn, habits: [openToday('1', 0), doneToday('2', 3)]);
      expect(reminders.first.body,
          '1 habit left today — tonight is a good night to start a streak');
    });

    test("today's check-in is skipped when every habit is ticked", () {
      final reminders =
          plan(habitOn, habits: [doneToday('1', 3), doneToday('2', 1)]);
      expect(reminders, hasLength(13));
      expect(reminders.first.when, DateTime(2026, 11, 29, 20));
    });

    test("today's check-in is skipped after its time", () {
      final reminders =
          plan(habitOn, now: lateNight, habits: [openToday('1', 2)]);
      expect(reminders.first.when, DateTime(2026, 11, 29, 20));
    });

    test('tomorrow counts every habit and streaks kept alive today', () {
      final reminders = plan(habitOn, habits: [
        openToday('1', 5), // breaks tonight unless ticked
        doneToday('2', 3),
        doneToday('3', 1),
      ]);
      expect(reminders[1].when, DateTime(2026, 11, 29, 20));
      expect(reminders[1].body,
          '3 habits left today — keep your 3-day streak going');
    });

    test('later days assume streaks have lapsed', () {
      final reminders =
          plan(habitOn, habits: [doneToday('1', 8), openToday('2', 4)]);
      for (final later in reminders.skip(2)) {
        expect(later.body,
            '2 habits left today — tonight is a good night to start a streak');
      }
    });

    test('stale ticks from yesterday count as open today', () {
      // Saved yesterday and not rolled over yet.
      const stale = Habit(
        id: '1',
        title: 'Walk',
        description: '',
        streak: 6,
        completedToday: true,
        lastCompleted: yesterday,
      );
      final reminders = plan(habitOn, habits: [stale]);
      expect(reminders.first.when, DateTime(2026, 11, 28, 20));
      expect(reminders.first.body,
          '1 habit left today — keep your 6-day streak going');
    });

    test('a streak broken days ago is not at risk', () {
      const lapsed = Habit(
        id: '1',
        title: 'Walk',
        description: '',
        streak: 4,
        lastCompleted: '2026-11-24',
      );
      expect(plan(habitOn, habits: [lapsed]).first.body,
          '1 habit left today — tonight is a good night to start a streak');
    });

    test('habitReminderBody wording', () {
      expect(habitReminderBody(2, 5),
          '2 habits left today — keep your 5-day streak going');
      expect(habitReminderBody(1, 1),
          '1 habit left today — keep your 1-day streak going');
      expect(habitReminderBody(3, 0),
          '3 habits left today — tonight is a good night to start a streak');
    });
  });

  group('how long a reminder holds', () {
    test("a quote, until the next day's quote is due", () {
      const settings =
          ReminderSettings(quoteEnabled: true, quoteHour: 6, quoteMinute: 45);
      final quotes = plan(settings, now: DateTime(2026, 12, 30, 5));
      expect(quotes.first.when, DateTime(2026, 12, 30, 6, 45));
      expect(quotes.first.expires, DateTime(2026, 12, 31, 6, 45));
      // Over the end of the year too.
      expect(quotes[1].expires, DateTime(2027, 1, 1, 6, 45));
      for (var i = 0; i + 1 < quotes.length; i++) {
        expect(quotes[i].expires, quotes[i + 1].when);
      }
    });

    test('a check-in, until its day is over', () {
      final checkIns = plan(habitOn, habits: [openToday('1', 2)]);
      expect(checkIns.first.when, DateTime(2026, 11, 28, 20));
      expect(checkIns.first.expires, DateTime(2026, 11, 29));
      // The last day of the month.
      expect(checkIns[2].when, DateTime(2026, 11, 30, 20));
      expect(checkIns[2].expires, DateTime(2026, 12, 1));
    });

    test("today's check-in has nothing left to say once every habit is ticked",
        () {
      final id = reminderId(ReminderKind.habit, lateNight);
      expect(
          finishedCheckIn([doneToday('1', 3), doneToday('2', 1)], lateNight),
          id);
      expect(finishedCheckIn([doneToday('1', 3), openToday('2', 1)], lateNight),
          isNull);
      // Nothing to check in on at all.
      expect(finishedCheckIn(const [], lateNight), id);
    });

    test('a tick from yesterday does not finish today', () {
      const staleTick = Habit(
          id: '1',
          title: 'Read',
          description: '',
          streak: 4,
          completedToday: true,
          lastCompleted: yesterday);
      expect(finishedCheckIn([staleTick], early), isNull);
    });
  });

  group('ids and payloads', () {
    test('ids are unique within a plan', () {
      final reminders = plan(bothOn, habits: [openToday('1', 1)]);
      expect(reminders, hasLength(28));
      expect(reminders.map((r) => r.id).toSet(), hasLength(28));
    });

    test('ids depend only on kind and calendar day', () {
      final morning = plan(bothOn, habits: [openToday('1', 1)]);
      final later = plan(bothOn, now: noon, habits: [doneToday('1', 2)]);
      final morningIds = {
        for (final r in morning) '${r.kind.name} ${dayKey(r.when)}': r.id
      };
      for (final r in later) {
        expect(r.id, morningIds['${r.kind.name} ${dayKey(r.when)}']);
      }
      expect(reminderId(ReminderKind.quote, DateTime(2026, 11, 28, 0, 1)),
          reminderId(ReminderKind.quote, DateTime(2026, 11, 28, 23, 59)));
      expect(reminderId(ReminderKind.quote, DateTime(2026, 11, 28)),
          isNot(reminderId(ReminderKind.habit, DateTime(2026, 11, 28))));
      expect(reminderId(ReminderKind.habit, DateTime(2026, 11, 28)),
          isNot(reminderId(ReminderKind.habit, DateTime(2026, 11, 29))));
    });

    test('ids fit a 32-bit notification id for a long time', () {
      expect(reminderId(ReminderKind.habit, DateTime(2200, 12, 31)),
          lessThan(0x7fffffff));
      expect(
          reminderId(ReminderKind.quote, DateTime(2026, 1, 1)), greaterThan(0));
    });

    test('payloads mark reminders as ours', () {
      final reminders = plan(bothOn, habits: [openToday('1', 1)], days: 1);
      expect(reminders.map((r) => r.payload),
          ['reminder:quote', 'reminder:habit']);
      expect(reminders.every((r) => isReminderPayload(r.payload)), isTrue);
      expect(isReminderPayload(null), isFalse);
      expect(isReminderPayload(''), isFalse);
      expect(isReminderPayload('something-else'), isFalse);
    });

    test('epochDay counts calendar days since 1970', () {
      expect(epochDay(DateTime(1970, 1, 1)), 0);
      expect(epochDay(DateTime(1970, 1, 2, 23, 59)), 1);
      expect(
          epochDay(DateTime(2026, 11, 29)) - epochDay(DateTime(2026, 11, 28)),
          1);
      expect(
          epochDay(DateTime(2027, 1, 1)) - epochDay(DateTime(2026, 12, 31)), 1);
    });
  });
}
