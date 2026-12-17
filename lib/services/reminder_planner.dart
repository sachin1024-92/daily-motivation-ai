import 'dart:math';

import 'package:momentum/models/habit.dart';
import 'package:momentum/models/quote.dart';
import 'package:momentum/models/reminder_settings.dart';

enum ReminderKind { quote, habit }

/// Every notification the reminders feature schedules carries a payload with
/// this prefix, so the scheduler can tell its own pending notifications apart.
const reminderPayloadPrefix = 'reminder:';

const quoteReminderTitle = "Today's motivation";
const habitReminderTitle = 'Habit check-in';

bool isReminderPayload(String? payload) =>
    payload != null && payload.startsWith(reminderPayloadPrefix);

/// One notification to show once, at [when] (local wall-clock time).
class PlannedReminder {
  final int id;
  final ReminderKind kind;
  final DateTime when;

  /// When what it says is no longer so: the next day's quote is due, or the
  /// day of a check-in is over. If it is still on show then, it is taken
  /// down.
  final DateTime expires;
  final String title;
  final String body;

  const PlannedReminder({
    required this.id,
    required this.kind,
    required this.when,
    required this.expires,
    required this.title,
    required this.body,
  });

  String get payload => '$reminderPayloadPrefix${kind.name}';

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder &&
      other.id == id &&
      other.kind == kind &&
      other.when == when &&
      other.expires == expires &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(id, kind, when, expires, title, body);

  @override
  String toString() => 'PlannedReminder($id, ${kind.name}, $when, "$body")';
}

/// Days since 1970-01-01 for the calendar day of [day], ignoring time zones.
int epochDay(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

/// Notification id for [kind] on the calendar day of [day]. The same day and
/// kind always get the same id, so re-planning replaces instead of duplicating.
int reminderId(ReminderKind kind, DateTime day) =>
    epochDay(day) * 10 + kind.index + 1;

/// The quote for the calendar day of [day]: the same all day, different from
/// the day before and after (when there is more than one quote).
Quote quoteForDay(List<Quote> quotes, DateTime day) =>
    quotes[epochDay(day) % quotes.length];

/// Body of the evening check-in when [open] habits are still unticked and the
/// longest streak that breaks tonight is [streakAtRisk] days, in English.
String habitReminderBody(int open, int streakAtRisk) {
  final left = open == 1 ? '1 habit left today' : '$open habits left today';
  if (streakAtRisk > 0) {
    return '$left — keep your $streakAtRisk-day streak going';
  }
  return '$left — tonight is a good night to start a streak';
}

/// The wording of reminder notifications. English unless the app supplies
/// another language (see lib/l10n/l10n_text.dart).
class ReminderText {
  const ReminderText({
    this.quoteTitle = quoteReminderTitle,
    this.habitTitle = habitReminderTitle,
    this.habitBody = habitReminderBody,
    this.languageCode = 'en',
  });

  final String quoteTitle;
  final String habitTitle;
  final String Function(int open, int streakAtRisk) habitBody;

  /// Which wording of each quote to send.
  final String languageCode;
}

/// The id of today's check-in once it has nothing left to say at [now],
/// because no habit is waiting to be ticked; null while one is. A check-in
/// that is already on show is out of date from then on.
int? finishedCheckIn(List<Habit> habits, DateTime now) {
  final open = habits.any((h) => !rolloverHabit(h, now).completedToday);
  return open ? null : reminderId(ReminderKind.habit, now);
}

/// Plans one-off notifications for today and the next [days] - 1 days.
///
/// A slot is only planned while its time is still after [now]. The app
/// re-plans every time it opens and whenever habits change, so a notification
/// from this plan only fires if nothing was ticked after [now]. That is what
/// the habit text for later days assumes:
/// - today: the unticked habits, and the longest streak among them;
/// - tomorrow: every habit, and only streaks kept alive by ticking today;
/// - after that: every habit, with every streak already broken.
List<PlannedReminder> planReminders({
  required ReminderSettings settings,
  required DateTime now,
  required List<Habit> habits,
  required List<Quote> quotes,
  int days = 14,
  ReminderText text = const ReminderText(),
}) {
  // Stored habits may still carry yesterday's ticks.
  final current = [for (final habit in habits) rolloverHabit(habit, now)];
  final plan = <PlannedReminder>[];

  for (var offset = 0; offset < days; offset++) {
    final day = DateTime(now.year, now.month, now.day + offset);

    if (settings.quoteEnabled && quotes.isNotEmpty) {
      final when = DateTime(day.year, day.month, day.day, settings.quoteHour,
          settings.quoteMinute);
      if (when.isAfter(now)) {
        final quote = quoteForDay(quotes, day);
        plan.add(PlannedReminder(
          id: reminderId(ReminderKind.quote, day),
          kind: ReminderKind.quote,
          when: when,
          expires: DateTime(day.year, day.month, day.day + 1,
              settings.quoteHour, settings.quoteMinute),
          title: text.quoteTitle,
          body: '“${quote.textFor(text.languageCode)}” — '
              '${quote.authorFor(text.languageCode)}',
        ));
      }
    }

    if (settings.habitEnabled && current.isNotEmpty) {
      final when = DateTime(day.year, day.month, day.day, settings.habitHour,
          settings.habitMinute);
      final open = offset == 0
          ? current.where((h) => !h.completedToday).toList()
          : current;
      final streaks = switch (offset) {
        0 => open.map((h) => h.streak),
        1 => current.where((h) => h.completedToday).map((h) => h.streak),
        _ => const <int>[],
      };
      if (when.isAfter(now) && open.isNotEmpty) {
        plan.add(PlannedReminder(
          id: reminderId(ReminderKind.habit, day),
          kind: ReminderKind.habit,
          when: when,
          expires: DateTime(day.year, day.month, day.day + 1),
          title: text.habitTitle,
          body: text.habitBody(open.length, streaks.fold(0, max)),
        ));
      }
    }
  }

  plan.sort((a, b) {
    final byTime = a.when.compareTo(b.when);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  });
  return plan;
}
