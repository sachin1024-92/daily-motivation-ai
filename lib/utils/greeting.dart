import 'package:momentum/l10n/app_localizations.dart';

enum DayPart { morning, afternoon, evening }

/// Morning before noon, afternoon before 17:00, evening after that.
DayPart dayPartFor(DateTime now) {
  if (now.hour < 12) return DayPart.morning;
  if (now.hour < 17) return DayPart.afternoon;
  return DayPart.evening;
}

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
