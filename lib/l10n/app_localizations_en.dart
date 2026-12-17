// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navHabits => 'Habits';

  @override
  String get navFocus => 'Focus';

  @override
  String get navChat => 'AI Chat';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get cancel => 'Cancel';

  @override
  String get add => 'Add';

  @override
  String get close => 'Close';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get homeTagline => 'Small steps, every day.';

  @override
  String get quoteOfTheDay => 'Quote of the day';

  @override
  String get shareQuote => 'Share quote';

  @override
  String shareQuoteText(String quote, String author, String url) {
    return '“$quote” — $author\n\nvia Momentum: $url';
  }

  @override
  String get shareFailed => 'Couldn\'t open sharing.';

  @override
  String get todaysFocus => 'Today\'s Focus';

  @override
  String homeNextHabit(String title) {
    return 'Next: $title';
  }

  @override
  String get homeAllDone => 'All habits done for today. Well done!';

  @override
  String get homeNoHabits => 'Add your first habit to get started.';

  @override
  String homeFocusHint(int minutes) {
    return 'Then one $minutes-minute focus session on your most important task.';
  }

  @override
  String get yourProgress => 'Your progress';

  @override
  String get statBestStreak => 'Best streak';

  @override
  String get statHabitsToday => 'Habits today';

  @override
  String get statFocusToday => 'Focus today';

  @override
  String dayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String sessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String get habitsTitle => 'My Habits';

  @override
  String get newHabit => 'New Habit';

  @override
  String get habitTitleHint => 'Habit title';

  @override
  String get habitDescriptionHint => 'Description (optional)';

  @override
  String get habitsEmpty => 'No habits yet. Tap + to add one.';

  @override
  String habitDeleted(String title) {
    return '\"$title\" deleted';
  }

  @override
  String get undo => 'Undo';

  @override
  String get shareStreak => 'Share streak';

  @override
  String shareStreakText(int count, String title, String url) {
    return 'I\'m on a $count-day streak with \"$title\" 🔥\n\nTracking it with Momentum: $url';
  }

  @override
  String get defaultHabit1Title => 'Morning meditation';

  @override
  String get defaultHabit1Description => '10 minutes mindfulness';

  @override
  String get defaultHabit2Title => 'Read 20 pages';

  @override
  String get defaultHabit2Description => 'Non-fiction or self-improvement';

  @override
  String get defaultHabit3Title => 'Exercise / walk';

  @override
  String get defaultHabit3Description => 'Move your body daily';

  @override
  String get focusTitle => 'Focus Timer';

  @override
  String get focusRunning => 'Stay focused...';

  @override
  String get focusReady => 'Ready to begin?';

  @override
  String get focusPaused => 'Paused';

  @override
  String focusStart(int minutes) {
    return 'Start $minutes min';
  }

  @override
  String get focusPause => 'Pause';

  @override
  String get focusResume => 'Resume';

  @override
  String get focusReset => 'Reset';

  @override
  String get focusCompleteTitle => '🎉 Session Complete!';

  @override
  String get focusCompleteBody =>
      'Great focus! Take a short break or start another session.';

  @override
  String focusMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String focusTodayCount(int count) {
    return 'Sessions today: $count';
  }

  @override
  String get focusFootnote => 'Pomodoro Technique • focus, then a 5 min break';

  @override
  String get focusNotificationTitle => 'Focus session';

  @override
  String get focusNotificationText =>
      'Stay with one task until the timer ends.';

  @override
  String get focusDoneTitle => 'Focus session complete';

  @override
  String get focusDoneText => 'Well done. Take a five-minute break.';

  @override
  String get chatTitle => 'Motivation Chat';

  @override
  String get chipLive => 'Live coach';

  @override
  String get chipOnDevice => 'On-device AI';

  @override
  String get chipOffline => 'Offline mode';

  @override
  String get chatHint => 'Ask for motivation, habit advice, or focus tips...';

  @override
  String get chatSend => 'Send';

  @override
  String get chatDisclaimer =>
      'AI replies can be wrong. This is not medical or mental-health advice.';

  @override
  String get chatReport => 'Report';

  @override
  String get chatReported => 'Reported. Thank you.';

  @override
  String get chatReportTitle => 'Report this reply';

  @override
  String get chatReportBody =>
      'Choose what is wrong with it. The reply is then sent to the makers of Momentum, so the coach can be improved. Your own messages are not sent.';

  @override
  String get chatReportOffensive => 'Offensive or hateful';

  @override
  String get chatReportHarmful => 'Harmful or unsafe';

  @override
  String get chatReportWrong => 'Wrong or misleading';

  @override
  String get chatReportOther => 'Something else';

  @override
  String get chatReportFailed =>
      'The report could not be sent. Check your connection and try again.';

  @override
  String get coachOfflineHabit =>
      'Amazing work on your habits! Small daily actions compound into massive results. Keep showing up — you\'re building something great.';

  @override
  String get coachOfflineFocus =>
      'Deep focus is your superpower. One focused session at a time. You\'re making progress even when it feels slow.';

  @override
  String get coachOfflineGeneral =>
      'Today is a new opportunity to move closer to your goals. You are capable, resilient, and worthy of success. Let\'s make it count!';

  @override
  String coachUnavailable(String note) {
    return 'Couldn\'t reach the live coach just now, so here\'s an offline note instead: $note';
  }

  @override
  String coachLimitMinute(String note) {
    return 'The live coach needs a short breather. Try again in a minute. Meanwhile, here\'s an offline note: $note';
  }

  @override
  String coachLimitClientDaily(String note) {
    return 'Today\'s live coaching limit for your connection has been reached, so here\'s an offline note instead: $note';
  }

  @override
  String coachLimitGlobalDaily(String note) {
    return 'The live coach has reached its limit for today, so here\'s an offline note instead: $note';
  }

  @override
  String coachLimitBusy(String note) {
    return 'The live coach is busy right now. Try again in a little while. Meanwhile, here\'s an offline note: $note';
  }

  @override
  String coachFreeLimit(int count, String note) {
    return 'You\'ve used today\'s $count free live coach replies. Momentum Pro removes the limit. Meanwhile, here\'s an offline note: $note';
  }

  @override
  String get coachCrisis =>
      'I\'m really sorry you\'re in this much pain. I\'m an app, not a person or a counsellor, and you deserve real support right now. If you might act on these thoughts or you are in danger, please call your local emergency number now. In India you can call Tele-MANAS on 14416 (free, any time) or the emergency number 112. If you can, tell someone you trust how you are feeling. You don\'t have to carry this alone.';

  @override
  String get settingsReminders => 'Reminders';

  @override
  String get settingsDailyQuote => 'Daily quote';

  @override
  String get settingsDailyQuoteSubtitle => 'A new quote to start each day';

  @override
  String get settingsQuoteTime => 'Quote time';

  @override
  String get settingsHabitCheckIn => 'Habit check-in';

  @override
  String get settingsHabitCheckInSubtitle =>
      'Only if some habits are still unticked';

  @override
  String get settingsCheckInTime => 'Check-in time';

  @override
  String get settingsQuoteTimePicker => 'Daily quote time';

  @override
  String get settingsCheckInTimePicker => 'Habit check-in time';

  @override
  String get settingsRemindersNote =>
      'Reminders are set on this phone and may arrive a few minutes late to save battery.';

  @override
  String permissionDenied(String app) {
    return 'Notifications are blocked for $app. To get reminders, allow them in your phone\'s Settings > Apps > $app > Notifications.';
  }

  @override
  String get remindersUnavailable =>
      'Reminders aren\'t available on this device.';

  @override
  String linkFailed(String url) {
    return 'Couldn\'t open a browser. The page is at $url';
  }

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsDarkMode => 'Dark mode';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get settingsAbout => 'About';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsPrivacy => 'Privacy policy';

  @override
  String get settingsTerms => 'Terms of use';

  @override
  String get settingsPrivacyChoices => 'Ad privacy choices';

  @override
  String get settingsAi => 'On-device AI coach';

  @override
  String get aiStatusAvailable =>
      'Ready. Replies are written on this phone and your messages stay on it.';

  @override
  String get aiStatusDownloadable =>
      'Tap to download the AI model (Wi-Fi recommended).';

  @override
  String get aiStatusDownloading => 'Downloading the AI model...';

  @override
  String get aiStatusUnavailable => 'Not supported on this phone.';

  @override
  String get aiDownloadFailed =>
      'Couldn\'t download the AI model. Try again later.';

  @override
  String get settingsWidget => 'Add home screen widget';

  @override
  String get settingsWidgetSubtitle => 'Today\'s habits and quote at a glance';

  @override
  String get widgetPinUnsupported =>
      'Your launcher doesn\'t support adding it from here. Long-press the home screen and choose Widgets.';

  @override
  String get proActive => 'Active. Thank you for supporting Momentum.';

  @override
  String get proUpsell => 'No ads and more live coach replies';

  @override
  String get proHeadline => 'Go further with Momentum Pro';

  @override
  String get proBenefitNoAds => 'No ads anywhere in the app';

  @override
  String get proBenefitCoach =>
      'Live AI coach without the free daily limit (fair use applies)';

  @override
  String get proBenefitSupport => 'Support an independent app';

  @override
  String get proSubscribe => 'Subscribe';

  @override
  String proPerMonth(String price) {
    return '$price / month';
  }

  @override
  String proPerYear(String price) {
    return '$price / year';
  }

  @override
  String proPerWeek(String price) {
    return '$price / week';
  }

  @override
  String get proRestore => 'Restore purchase';

  @override
  String get proRestoreNone =>
      'No active subscription found for this Google account.';

  @override
  String get proRestoreFailed =>
      'Couldn\'t check your purchases. Try again later.';

  @override
  String get proUnavailable =>
      'Momentum Pro isn\'t available on this device yet.';

  @override
  String get proPurchaseFailed => 'The purchase didn\'t go through.';

  @override
  String get proDisclosure =>
      'Payment is charged to your Google Play account. The subscription renews automatically until you cancel. Manage or cancel any time in Google Play > Payments & subscriptions.';

  @override
  String get proThanks => 'You\'re on Momentum Pro. Thank you!';

  @override
  String get proManage => 'Manage subscription';

  @override
  String get reminderQuoteTitle => 'Today\'s motivation';

  @override
  String get reminderHabitTitle => 'Habit check-in';

  @override
  String reminderHabitsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count habits left today',
      one: '1 habit left today',
    );
    return '$_temp0';
  }

  @override
  String reminderKeepStreak(String left, int days) {
    return '$left — keep your $days-day streak going';
  }

  @override
  String reminderStartStreak(String left) {
    return '$left — tonight is a good night to start a streak';
  }

  @override
  String widgetHabits(int done, int total) {
    return '$done/$total habits today';
  }

  @override
  String widgetStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return 'Best streak: $_temp0 🔥';
  }
}
