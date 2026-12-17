import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get navHabits;

  /// No description provided for @navFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get navFocus;

  /// No description provided for @navChat.
  ///
  /// In en, this message translates to:
  /// **'AI Chat'**
  String get navChat;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @homeTagline.
  ///
  /// In en, this message translates to:
  /// **'Small steps, every day.'**
  String get homeTagline;

  /// No description provided for @quoteOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'Quote of the day'**
  String get quoteOfTheDay;

  /// No description provided for @shareQuote.
  ///
  /// In en, this message translates to:
  /// **'Share quote'**
  String get shareQuote;

  /// No description provided for @shareQuoteText.
  ///
  /// In en, this message translates to:
  /// **'“{quote}” — {author}\n\nvia Momentum: {url}'**
  String shareQuoteText(String quote, String author, String url);

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open sharing.'**
  String get shareFailed;

  /// No description provided for @todaysFocus.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Focus'**
  String get todaysFocus;

  /// No description provided for @homeNextHabit.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String homeNextHabit(String title);

  /// No description provided for @homeAllDone.
  ///
  /// In en, this message translates to:
  /// **'All habits done for today. Well done!'**
  String get homeAllDone;

  /// No description provided for @homeNoHabits.
  ///
  /// In en, this message translates to:
  /// **'Add your first habit to get started.'**
  String get homeNoHabits;

  /// No description provided for @homeFocusHint.
  ///
  /// In en, this message translates to:
  /// **'Then one {minutes}-minute focus session on your most important task.'**
  String homeFocusHint(int minutes);

  /// No description provided for @yourProgress.
  ///
  /// In en, this message translates to:
  /// **'Your progress'**
  String get yourProgress;

  /// No description provided for @statBestStreak.
  ///
  /// In en, this message translates to:
  /// **'Best streak'**
  String get statBestStreak;

  /// No description provided for @statHabitsToday.
  ///
  /// In en, this message translates to:
  /// **'Habits today'**
  String get statHabitsToday;

  /// No description provided for @statFocusToday.
  ///
  /// In en, this message translates to:
  /// **'Focus today'**
  String get statFocusToday;

  /// No description provided for @dayCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String dayCount(int count);

  /// No description provided for @sessionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String sessionCount(int count);

  /// No description provided for @habitsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Habits'**
  String get habitsTitle;

  /// No description provided for @newHabit.
  ///
  /// In en, this message translates to:
  /// **'New Habit'**
  String get newHabit;

  /// No description provided for @habitTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Habit title'**
  String get habitTitleHint;

  /// No description provided for @habitDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get habitDescriptionHint;

  /// No description provided for @habitsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No habits yet. Tap + to add one.'**
  String get habitsEmpty;

  /// No description provided for @habitDeleted.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" deleted'**
  String habitDeleted(String title);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @shareStreak.
  ///
  /// In en, this message translates to:
  /// **'Share streak'**
  String get shareStreak;

  /// No description provided for @shareStreakText.
  ///
  /// In en, this message translates to:
  /// **'I\'m on a {count}-day streak with \"{title}\" 🔥\n\nTracking it with Momentum: {url}'**
  String shareStreakText(int count, String title, String url);

  /// No description provided for @defaultHabit1Title.
  ///
  /// In en, this message translates to:
  /// **'Morning meditation'**
  String get defaultHabit1Title;

  /// No description provided for @defaultHabit1Description.
  ///
  /// In en, this message translates to:
  /// **'10 minutes mindfulness'**
  String get defaultHabit1Description;

  /// No description provided for @defaultHabit2Title.
  ///
  /// In en, this message translates to:
  /// **'Read 20 pages'**
  String get defaultHabit2Title;

  /// No description provided for @defaultHabit2Description.
  ///
  /// In en, this message translates to:
  /// **'Non-fiction or self-improvement'**
  String get defaultHabit2Description;

  /// No description provided for @defaultHabit3Title.
  ///
  /// In en, this message translates to:
  /// **'Exercise / walk'**
  String get defaultHabit3Title;

  /// No description provided for @defaultHabit3Description.
  ///
  /// In en, this message translates to:
  /// **'Move your body daily'**
  String get defaultHabit3Description;

  /// No description provided for @focusTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus Timer'**
  String get focusTitle;

  /// No description provided for @focusRunning.
  ///
  /// In en, this message translates to:
  /// **'Stay focused...'**
  String get focusRunning;

  /// No description provided for @focusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to begin?'**
  String get focusReady;

  /// No description provided for @focusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get focusPaused;

  /// No description provided for @focusStart.
  ///
  /// In en, this message translates to:
  /// **'Start {minutes} min'**
  String focusStart(int minutes);

  /// No description provided for @focusPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get focusPause;

  /// No description provided for @focusResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get focusResume;

  /// No description provided for @focusReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get focusReset;

  /// No description provided for @focusCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'🎉 Session Complete!'**
  String get focusCompleteTitle;

  /// No description provided for @focusCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'Great focus! Take a short break or start another session.'**
  String get focusCompleteBody;

  /// No description provided for @focusMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String focusMinutes(int minutes);

  /// No description provided for @focusTodayCount.
  ///
  /// In en, this message translates to:
  /// **'Sessions today: {count}'**
  String focusTodayCount(int count);

  /// No description provided for @focusFootnote.
  ///
  /// In en, this message translates to:
  /// **'Pomodoro Technique • focus, then a 5 min break'**
  String get focusFootnote;

  /// No description provided for @focusNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus session'**
  String get focusNotificationTitle;

  /// No description provided for @focusNotificationText.
  ///
  /// In en, this message translates to:
  /// **'Stay with one task until the timer ends.'**
  String get focusNotificationText;

  /// No description provided for @focusDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus session complete'**
  String get focusDoneTitle;

  /// No description provided for @focusDoneText.
  ///
  /// In en, this message translates to:
  /// **'Well done. Take a five-minute break.'**
  String get focusDoneText;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'Motivation Chat'**
  String get chatTitle;

  /// No description provided for @chipLive.
  ///
  /// In en, this message translates to:
  /// **'Live coach'**
  String get chipLive;

  /// No description provided for @chipOnDevice.
  ///
  /// In en, this message translates to:
  /// **'On-device AI'**
  String get chipOnDevice;

  /// No description provided for @chipOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline mode'**
  String get chipOffline;

  /// No description provided for @chatHint.
  ///
  /// In en, this message translates to:
  /// **'Ask for motivation, habit advice, or focus tips...'**
  String get chatHint;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'AI replies can be wrong. This is not medical or mental-health advice.'**
  String get chatDisclaimer;

  /// No description provided for @chatReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get chatReport;

  /// No description provided for @chatReported.
  ///
  /// In en, this message translates to:
  /// **'Reported. Thank you.'**
  String get chatReported;

  /// No description provided for @chatReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this reply'**
  String get chatReportTitle;

  /// No description provided for @chatReportBody.
  ///
  /// In en, this message translates to:
  /// **'Choose what is wrong with it. The reply is then sent to the makers of Momentum, so the coach can be improved. Your own messages are not sent.'**
  String get chatReportBody;

  /// No description provided for @chatReportOffensive.
  ///
  /// In en, this message translates to:
  /// **'Offensive or hateful'**
  String get chatReportOffensive;

  /// No description provided for @chatReportHarmful.
  ///
  /// In en, this message translates to:
  /// **'Harmful or unsafe'**
  String get chatReportHarmful;

  /// No description provided for @chatReportWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong or misleading'**
  String get chatReportWrong;

  /// No description provided for @chatReportOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get chatReportOther;

  /// No description provided for @chatReportFailed.
  ///
  /// In en, this message translates to:
  /// **'The report could not be sent. Check your connection and try again.'**
  String get chatReportFailed;

  /// No description provided for @coachOfflineHabit.
  ///
  /// In en, this message translates to:
  /// **'Amazing work on your habits! Small daily actions compound into massive results. Keep showing up — you\'re building something great.'**
  String get coachOfflineHabit;

  /// No description provided for @coachOfflineFocus.
  ///
  /// In en, this message translates to:
  /// **'Deep focus is your superpower. One focused session at a time. You\'re making progress even when it feels slow.'**
  String get coachOfflineFocus;

  /// No description provided for @coachOfflineGeneral.
  ///
  /// In en, this message translates to:
  /// **'Today is a new opportunity to move closer to your goals. You are capable, resilient, and worthy of success. Let\'s make it count!'**
  String get coachOfflineGeneral;

  /// No description provided for @coachUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the live coach just now, so here\'s an offline note instead: {note}'**
  String coachUnavailable(String note);

  /// No description provided for @coachLimitMinute.
  ///
  /// In en, this message translates to:
  /// **'The live coach needs a short breather. Try again in a minute. Meanwhile, here\'s an offline note: {note}'**
  String coachLimitMinute(String note);

  /// No description provided for @coachLimitClientDaily.
  ///
  /// In en, this message translates to:
  /// **'Today\'s live coaching limit for your connection has been reached, so here\'s an offline note instead: {note}'**
  String coachLimitClientDaily(String note);

  /// No description provided for @coachLimitGlobalDaily.
  ///
  /// In en, this message translates to:
  /// **'The live coach has reached its limit for today, so here\'s an offline note instead: {note}'**
  String coachLimitGlobalDaily(String note);

  /// No description provided for @coachLimitBusy.
  ///
  /// In en, this message translates to:
  /// **'The live coach is busy right now. Try again in a little while. Meanwhile, here\'s an offline note: {note}'**
  String coachLimitBusy(String note);

  /// No description provided for @coachFreeLimit.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used today\'s {count} free live coach replies. Momentum Pro removes the limit. Meanwhile, here\'s an offline note: {note}'**
  String coachFreeLimit(int count, String note);

  /// No description provided for @coachCrisis.
  ///
  /// In en, this message translates to:
  /// **'I\'m really sorry you\'re in this much pain. I\'m an app, not a person or a counsellor, and you deserve real support right now. If you might act on these thoughts or you are in danger, please call your local emergency number now. In India you can call Tele-MANAS on 14416 (free, any time) or the emergency number 112. If you can, tell someone you trust how you are feeling. You don\'t have to carry this alone.'**
  String get coachCrisis;

  /// No description provided for @settingsReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get settingsReminders;

  /// No description provided for @settingsDailyQuote.
  ///
  /// In en, this message translates to:
  /// **'Daily quote'**
  String get settingsDailyQuote;

  /// No description provided for @settingsDailyQuoteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A new quote to start each day'**
  String get settingsDailyQuoteSubtitle;

  /// No description provided for @settingsQuoteTime.
  ///
  /// In en, this message translates to:
  /// **'Quote time'**
  String get settingsQuoteTime;

  /// No description provided for @settingsHabitCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Habit check-in'**
  String get settingsHabitCheckIn;

  /// No description provided for @settingsHabitCheckInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Only if some habits are still unticked'**
  String get settingsHabitCheckInSubtitle;

  /// No description provided for @settingsCheckInTime.
  ///
  /// In en, this message translates to:
  /// **'Check-in time'**
  String get settingsCheckInTime;

  /// No description provided for @settingsQuoteTimePicker.
  ///
  /// In en, this message translates to:
  /// **'Daily quote time'**
  String get settingsQuoteTimePicker;

  /// No description provided for @settingsCheckInTimePicker.
  ///
  /// In en, this message translates to:
  /// **'Habit check-in time'**
  String get settingsCheckInTimePicker;

  /// No description provided for @settingsRemindersNote.
  ///
  /// In en, this message translates to:
  /// **'Reminders are set on this phone and may arrive a few minutes late to save battery.'**
  String get settingsRemindersNote;

  /// No description provided for @permissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked for {app}. To get reminders, allow them in your phone\'s Settings > Apps > {app} > Notifications.'**
  String permissionDenied(String app);

  /// No description provided for @remindersUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Reminders aren\'t available on this device.'**
  String get remindersUnavailable;

  /// No description provided for @linkFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open a browser. The page is at {url}'**
  String linkFailed(String url);

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get settingsDarkMode;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settingsPrivacy;

  /// No description provided for @settingsTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get settingsTerms;

  /// No description provided for @settingsPrivacyChoices.
  ///
  /// In en, this message translates to:
  /// **'Ad privacy choices'**
  String get settingsPrivacyChoices;

  /// No description provided for @settingsAi.
  ///
  /// In en, this message translates to:
  /// **'On-device AI coach'**
  String get settingsAi;

  /// No description provided for @aiStatusAvailable.
  ///
  /// In en, this message translates to:
  /// **'Ready. Replies are written on this phone and your messages stay on it.'**
  String get aiStatusAvailable;

  /// No description provided for @aiStatusDownloadable.
  ///
  /// In en, this message translates to:
  /// **'Tap to download the AI model (Wi-Fi recommended).'**
  String get aiStatusDownloadable;

  /// No description provided for @aiStatusDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading the AI model...'**
  String get aiStatusDownloading;

  /// No description provided for @aiStatusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not supported on this phone.'**
  String get aiStatusUnavailable;

  /// No description provided for @aiDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download the AI model. Try again later.'**
  String get aiDownloadFailed;

  /// No description provided for @settingsWidget.
  ///
  /// In en, this message translates to:
  /// **'Add home screen widget'**
  String get settingsWidget;

  /// No description provided for @settingsWidgetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s habits and quote at a glance'**
  String get settingsWidgetSubtitle;

  /// No description provided for @widgetPinUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Your launcher doesn\'t support adding it from here. Long-press the home screen and choose Widgets.'**
  String get widgetPinUnsupported;

  /// No description provided for @proActive.
  ///
  /// In en, this message translates to:
  /// **'Active. Thank you for supporting Momentum.'**
  String get proActive;

  /// No description provided for @proUpsell.
  ///
  /// In en, this message translates to:
  /// **'No ads and more live coach replies'**
  String get proUpsell;

  /// No description provided for @proHeadline.
  ///
  /// In en, this message translates to:
  /// **'Go further with Momentum Pro'**
  String get proHeadline;

  /// No description provided for @proBenefitNoAds.
  ///
  /// In en, this message translates to:
  /// **'No ads anywhere in the app'**
  String get proBenefitNoAds;

  /// No description provided for @proBenefitCoach.
  ///
  /// In en, this message translates to:
  /// **'Live AI coach without the free daily limit (fair use applies)'**
  String get proBenefitCoach;

  /// No description provided for @proBenefitSupport.
  ///
  /// In en, this message translates to:
  /// **'Support an independent app'**
  String get proBenefitSupport;

  /// No description provided for @proSubscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get proSubscribe;

  /// No description provided for @proPerMonth.
  ///
  /// In en, this message translates to:
  /// **'{price} / month'**
  String proPerMonth(String price);

  /// No description provided for @proPerYear.
  ///
  /// In en, this message translates to:
  /// **'{price} / year'**
  String proPerYear(String price);

  /// No description provided for @proPerWeek.
  ///
  /// In en, this message translates to:
  /// **'{price} / week'**
  String proPerWeek(String price);

  /// No description provided for @proRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore purchase'**
  String get proRestore;

  /// No description provided for @proRestoreNone.
  ///
  /// In en, this message translates to:
  /// **'No active subscription found for this Google account.'**
  String get proRestoreNone;

  /// No description provided for @proRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check your purchases. Try again later.'**
  String get proRestoreFailed;

  /// No description provided for @proUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Momentum Pro isn\'t available on this device yet.'**
  String get proUnavailable;

  /// No description provided for @proPurchaseFailed.
  ///
  /// In en, this message translates to:
  /// **'The purchase didn\'t go through.'**
  String get proPurchaseFailed;

  /// No description provided for @proDisclosure.
  ///
  /// In en, this message translates to:
  /// **'Payment is charged to your Google Play account. The subscription renews automatically until you cancel. Manage or cancel any time in Google Play > Payments & subscriptions.'**
  String get proDisclosure;

  /// No description provided for @proThanks.
  ///
  /// In en, this message translates to:
  /// **'You\'re on Momentum Pro. Thank you!'**
  String get proThanks;

  /// No description provided for @proManage.
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get proManage;

  /// No description provided for @reminderQuoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s motivation'**
  String get reminderQuoteTitle;

  /// No description provided for @reminderHabitTitle.
  ///
  /// In en, this message translates to:
  /// **'Habit check-in'**
  String get reminderHabitTitle;

  /// No description provided for @reminderHabitsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 habit left today} other{{count} habits left today}}'**
  String reminderHabitsLeft(int count);

  /// No description provided for @reminderKeepStreak.
  ///
  /// In en, this message translates to:
  /// **'{left} — keep your {days}-day streak going'**
  String reminderKeepStreak(String left, int days);

  /// No description provided for @reminderStartStreak.
  ///
  /// In en, this message translates to:
  /// **'{left} — tonight is a good night to start a streak'**
  String reminderStartStreak(String left);

  /// No description provided for @widgetHabits.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} habits today'**
  String widgetHabits(int done, int total);

  /// No description provided for @widgetStreak.
  ///
  /// In en, this message translates to:
  /// **'Best streak: {count, plural, =1{1 day} other{{count} days}} 🔥'**
  String widgetStreak(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
