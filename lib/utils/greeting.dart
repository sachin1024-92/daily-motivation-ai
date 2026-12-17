import 'package:momentum/l10n/app_localizations.dart';

enum DayPart { morning, afternoon, evening }

/// Morning before noon, afternoon before 17:00, evening after that.
DayPart dayPartFor(DateTime now) {
  if (now.hour < 12) return DayPart.morning;
  if (now.hour < 17) return DayPart.afternoon;
  return DayPart.evening;
}

/// When the part of the day after the one [now] is in begins: noon, 17:00
/// or midnight.
DateTime nextDayPartStart(DateTime now) => switch (dayPartFor(now)) {
      DayPart.morning => DateTime(now.year, now.month, now.day, 12),
      DayPart.afternoon => DateTime(now.year, now.month, now.day, 17),
      DayPart.evening => DateTime(now.year, now.month, now.day + 1),
    };

/// The Home screen greeting for the local time [now], in English.
String greetingFor(DateTime now) => switch (dayPartFor(now)) {
      DayPart.morning => 'Good morning',
      DayPart.afternoon => 'Good afternoon',
      DayPart.evening => 'Good evening',
    };

/// The Home screen greeting for the local time [now], in the app language.
String localizedGreeting(AppLocalizations l10n, DateTime now) =>
    switch (dayPartFor(now)) {
      DayPart.morning => l10n.greetingMorning,
      DayPart.afternoon => l10n.greetingAfternoon,
      DayPart.evening => l10n.greetingEvening,
    };
