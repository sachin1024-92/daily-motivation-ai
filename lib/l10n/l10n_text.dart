import 'dart:ui';

import 'package:momentum/l10n/app_localizations.dart';
import 'package:momentum/services/coach_service.dart';
import 'package:momentum/services/reminder_planner.dart';

/// The app's messages in [languageCode], for code that has no BuildContext
/// (notifications, first-run data).
AppLocalizations messagesFor(String languageCode) =>
    lookupAppLocalizations(Locale(languageCode));

/// Reminder notification wording in [languageCode].
ReminderText reminderTextFor(String languageCode) {
  final l10n = messagesFor(languageCode);
  return ReminderText(
    quoteTitle: l10n.reminderQuoteTitle,
    habitTitle: l10n.reminderHabitTitle,
    habitBody: (open, streakAtRisk) {
      final left = l10n.reminderHabitsLeft(open);
      return streakAtRisk > 0
          ? l10n.reminderKeepStreak(left, streakAtRisk)
          : l10n.reminderStartStreak(left);
    },
    languageCode: languageCode,
  );
}

/// The coach's built-in replies in the language of [l10n].
CoachStrings coachStringsFor(AppLocalizations l10n) => CoachStrings(
      offlineHabit: l10n.coachOfflineHabit,
      offlineFocus: l10n.coachOfflineFocus,
      offlineGeneral: l10n.coachOfflineGeneral,
      unavailable: l10n.coachUnavailable,
      limitMinute: l10n.coachLimitMinute,
      limitClientDaily: l10n.coachLimitClientDaily,
      limitGlobalDaily: l10n.coachLimitGlobalDaily,
      limitBusy: l10n.coachLimitBusy,
      freeLimit: l10n.coachFreeLimit,
      crisis: l10n.coachCrisis,
      languageCode: l10n.localeName,
    );
